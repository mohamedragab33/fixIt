package com.marketplace.job.service;

import com.marketplace.job.domain.JobRequest;
import com.marketplace.job.dto.BidResponse;
import com.marketplace.job.dto.CreateJobRequest;
import com.marketplace.job.dto.JobRequestResponse;
import com.marketplace.job.repository.BidRepository;
import com.marketplace.job.repository.JobRequestRepository;
import com.marketplace.shared.enums.JobStatus;
import com.marketplace.shared.enums.ServiceCategory;
import com.marketplace.shared.exception.BusinessException;
import com.marketplace.shared.exception.ResourceNotFoundException;
import com.marketplace.shared.util.GeoUtils;
import com.marketplace.user.domain.User;
import com.marketplace.user.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.locationtech.jts.geom.Point;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.UUID;

/**
 * Core service for creating and managing job requests.
 *
 * Key responsibilities:
 * 1. Create a job and persist it.
 * 2. Find nearby available workers using PostGIS ST_DWithin.
 * 3. Broadcast the job to those workers via WebSocket (/topic/jobs/{category}).
 * 4. Expire stale OPEN jobs every 5 minutes via @Scheduled.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class JobService {

        private final JobRequestRepository jobRequestRepository;
        private final BidRepository bidRepository;
        private final UserRepository userRepository;
        private final SimpMessagingTemplate messagingTemplate; // Spring's WebSocket send utility

        @Value("${app.job-expiry-hours}")
        private int jobExpiryHours;

        @Value("${app.worker-search-radius-meters}")
        private double workerSearchRadiusMeters;

        // ──────────────────────────────────────────────────
        // Create Job
        // ──────────────────────────────────────────────────

        /**
         * Creates a new job request and notifies nearby workers in real-time.
         *
         * Transaction boundary: job is persisted first, then WebSocket messages are
         * sent.
         * If the WS send fails, the job is still saved — the worker just misses the
         * real-time ping (they can poll or reconnect).
         *
         * @param request     validated DTO from the Flutter client
         * @param clientEmail extracted from the JWT principal (cannot be spoofed)
         */
        @Transactional
        @PreAuthorize("hasRole('CLIENT')")
        public JobRequestResponse createJob(CreateJobRequest request, String clientEmail) {
                User client = userRepository.findByEmail(clientEmail)
                                .orElseThrow(() -> new ResourceNotFoundException("User", clientEmail));

                Point location = GeoUtils.createPoint(request.longitude(), request.latitude());

                JobRequest job = JobRequest.builder()
                                .client(client)
                                .category(request.category())
                                .description(request.description())
                                .location(location)
                                .addressLabel(request.addressLabel())
                                .proposedPrice(request.proposedPrice())
                                .status(JobStatus.OPEN)
                                .expiresAt(Instant.now().plus(jobExpiryHours, ChronoUnit.HOURS))
                                .build();

                JobRequest saved = jobRequestRepository.save(job);
                log.info("Job [{}] created by client [{}] in category [{}]",
                                saved.getId(), clientEmail, request.category());

                // ── Notify nearby workers via WebSocket broadcast ──
                // We search AFTER save so the job ID is available if needed.
                List<User> nearbyWorkers = userRepository.findNearbyAvailableWorkers(
                                request.latitude(),
                                request.longitude(),
                                workerSearchRadiusMeters,
                                request.category().name());

                log.info("Broadcasting job [{}] to {} nearby [{}] workers",
                                saved.getId(), nearbyWorkers.size(), request.category());

                // Build the response without bids (none yet at creation time)
                JobRequestResponse broadcast = toSummaryResponse(saved);

                // Topic: /topic/jobs/plumber, /topic/jobs/electrician, etc.
                // All online workers in this category subscribed to this topic receive the
                // message.
                messagingTemplate.convertAndSend(
                                "/topic/jobs/" + request.category().name().toLowerCase(),
                                broadcast);

                return broadcast;
        }

        // ──────────────────────────────────────────────────
        // Read
        // ──────────────────────────────────────────────────

        @Transactional(readOnly = true)
        public JobRequestResponse getJobById(UUID jobId) {
                JobRequest job = jobRequestRepository.findById(jobId)
                                .orElseThrow(() -> new ResourceNotFoundException("JobRequest", jobId));
                return toDetailResponse(job);
        }

        @Transactional(readOnly = true)
        @PreAuthorize("hasRole('CLIENT')")
        public List<JobRequestResponse> getMyJobs(String clientEmail) {
                User client = userRepository.findByEmail(clientEmail)
                                .orElseThrow(() -> new ResourceNotFoundException("User", clientEmail));
                return jobRequestRepository.findByClientIdOrderByCreatedAtDesc(client.getId())
                                .stream()
                                .map(this::toSummaryResponse)
                                .toList();
        }

        @Transactional(readOnly = true)
        @PreAuthorize("hasRole('WORKER')")
        public List<JobRequestResponse> getOpenJobsByCategory(String category) {
                ServiceCategory catEnum = ServiceCategory.valueOf(category.toUpperCase());
                return jobRequestRepository.findByStatusAndCategoryOrderByCreatedAtDesc(JobStatus.OPEN, catEnum)
                                .stream()
                                .map(this::toSummaryResponse)
                                .toList();
        }

        // ──────────────────────────────────────────────────
        // Cancel
        // ──────────────────────────────────────────────────

        @Transactional
        @PreAuthorize("hasRole('CLIENT')")
        public void cancelJob(UUID jobId, String clientEmail) {
                JobRequest job = jobRequestRepository.findById(jobId)
                                .orElseThrow(() -> new ResourceNotFoundException("JobRequest", jobId));

                if (!job.getClient().getEmail().equals(clientEmail)) {
                        throw new BusinessException("You can only cancel your own jobs");
                }
                if (job.getStatus() != JobStatus.OPEN) {
                        throw new BusinessException(
                                        "Only OPEN jobs can be cancelled. Current status: " + job.getStatus());
                }

                job.setStatus(JobStatus.CANCELLED);
                jobRequestRepository.save(job);
                log.info("Job [{}] cancelled by client [{}]", jobId, clientEmail);
        }

        // ──────────────────────────────────────────────────
        // Scheduled Job Expiry
        // ──────────────────────────────────────────────────

        /**
         * Runs every 5 minutes.
         * Flips OPEN jobs whose expiresAt < now() to EXPIRED.
         *
         * Why every 5 minutes (not every minute)?
         * Each run issues a DB UPDATE. For MVP scale, every 5 minutes is fine.
         * With 24h expiry windows, a 5-min drift is negligible.
         */
        @Scheduled(cron = "0 */5 * * * *")
        @Transactional
        public void expireOverdueJobs() {
                int count = jobRequestRepository.expireOverdueJobs(Instant.now());
                if (count > 0) {
                        log.info("Cron: expired {} overdue job request(s)", count);
                }
        }

        // ──────────────────────────────────────────────────
        // Mappers
        // ──────────────────────────────────────────────────

        /**
         * Summary response — used for broadcasts and list views.
         * Does NOT load the bids collection (avoids N+1).
         */
        private JobRequestResponse toSummaryResponse(JobRequest job) {
                double lon = job.getLocation() != null ? GeoUtils.getLongitude(job.getLocation()) : 0;
                double lat = job.getLocation() != null ? GeoUtils.getLatitude(job.getLocation()) : 0;

                return new JobRequestResponse(
                                job.getId(),
                                job.getClient().getId(),
                                job.getClient().getName(),
                                job.getCategory(),
                                job.getDescription(),
                                lon,
                                lat,
                                job.getAddressLabel(),
                                job.getProposedPrice(),
                                job.getStatus(),
                                0, // bidCount not loaded in summary
                                job.getCreatedAt(),
                                job.getExpiresAt(),
                                null // bids not loaded in summary
                );
        }

        /**
         * Detail response — loads bids. Used only on GET /api/jobs/{id}.
         */
        private JobRequestResponse toDetailResponse(JobRequest job) {
                double lon = job.getLocation() != null ? GeoUtils.getLongitude(job.getLocation()) : 0;
                double lat = job.getLocation() != null ? GeoUtils.getLatitude(job.getLocation()) : 0;

                List<BidResponse> bids = bidRepository
                                .findByJobRequestIdOrderByCreatedAtAsc(job.getId())
                                .stream()
                                .map(BidMapper::toResponse)
                                .toList();

                return new JobRequestResponse(
                                job.getId(),
                                job.getClient().getId(),
                                job.getClient().getName(),
                                job.getCategory(),
                                job.getDescription(),
                                lon,
                                lat,
                                job.getAddressLabel(),
                                job.getProposedPrice(),
                                job.getStatus(),
                                bids.size(),
                                job.getCreatedAt(),
                                job.getExpiresAt(),
                                bids);
        }
}
