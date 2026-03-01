package com.marketplace.job.service;

import com.marketplace.job.domain.Bid;
import com.marketplace.job.domain.JobRequest;
import com.marketplace.job.dto.BidResponse;
import com.marketplace.job.dto.PlaceBidRequest;
import com.marketplace.job.dto.WalletUpdateDto;
import com.marketplace.job.repository.BidRepository;
import com.marketplace.job.repository.JobRequestRepository;
import com.marketplace.shared.enums.BidStatus;
import com.marketplace.shared.enums.JobStatus;
import com.marketplace.shared.enums.UserRole;
import com.marketplace.shared.exception.BusinessException;
import com.marketplace.shared.exception.ResourceNotFoundException;
import com.marketplace.user.domain.User;
import com.marketplace.user.repository.UserRepository;
import com.marketplace.wallet.service.WalletService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

/**
 * Bidding service — the heart of the real-time marketplace flow.
 *
 * Core flows:
 *
 * PLACE BID (Worker):
 * Worker → WebSocket /app/bids.place → save Bid → notify Client via
 * /user/queue/jobs/{id}/bids
 *
 * ACCEPT BID (Client):
 * Client → REST POST /api/jobs/{jobId}/bids/{bidId}/accept
 * → deduct lead fee from worker wallet
 * → mark winning bid ACCEPTED
 * → mark all other bids REJECTED
 * → update job status to IN_PROGRESS
 * → notify winning worker via /user/queue/notifications
 * → notify worker of wallet deduction via /user/queue/wallet
 * → notify losing workers via /user/queue/notifications
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class BiddingService {

        private final BidRepository bidRepository;
        private final JobRequestRepository jobRequestRepository;
        private final UserRepository userRepository;
        private final WalletService walletService;
        private final SimpMessagingTemplate messagingTemplate;

        // ──────────────────────────────────────────────────
        // Place Bid (called from WebSocket controller)
        // ──────────────────────────────────────────────────

        /**
         * Worker places a bid on an OPEN job.
         *
         * @param request     bid details (jobId, amount, message)
         * @param workerEmail email from STOMP session principal — cannot be spoofed
         */
        @Transactional
        public BidResponse placeBid(PlaceBidRequest request, String workerEmail) {
                User worker = userRepository.findByEmail(workerEmail)
                                .orElseThrow(() -> new ResourceNotFoundException("User", workerEmail));

                if (worker.getRole() != UserRole.WORKER) {
                        throw new BusinessException("Only workers can place bids");
                }

                JobRequest job = jobRequestRepository.findById(request.jobId())
                                .orElseThrow(() -> new ResourceNotFoundException("JobRequest", request.jobId()));

                if (job.getStatus() != JobStatus.OPEN) {
                        throw new BusinessException(
                                        "Bids can only be placed on OPEN jobs. Current status: " + job.getStatus());
                }

                // Service-layer guard — the DB UNIQUE constraint is the final safety net
                if (bidRepository.existsByJobRequestIdAndWorkerId(job.getId(), worker.getId())) {
                        throw new BusinessException(
                                        "You have already placed a bid on this job. Bids cannot be updated.");
                }

                Bid bid = Bid.builder()
                                .jobRequest(job)
                                .worker(worker)
                                .amount(request.amount())
                                .message(request.message())
                                .status(BidStatus.PENDING)
                                .build();

                Bid saved = bidRepository.save(bid);
                log.info("Worker [{}] placed bid [{}] of {} on job [{}]",
                                workerEmail, saved.getId(), request.amount(), job.getId());

                BidResponse response = BidMapper.toResponse(saved);

                // ── Private WebSocket notification to the CLIENT ──
                // The client's email is extracted from the job's client association.
                // Spring routes this to /user/{clientEmail}/queue/jobs/{jobId}/bids
                String clientEmail = job.getClient().getEmail();
                messagingTemplate.convertAndSendToUser(
                                clientEmail,
                                "/queue/jobs/" + job.getId() + "/bids",
                                response);

                return response;
        }

        // ──────────────────────────────────────────────────
        // Accept Bid (called from REST controller)
        // ──────────────────────────────────────────────────

        /**
         * Client accepts a specific bid, triggering:
         * 1. Lead fee deduction from the winning worker's wallet (atomic).
         * 2. Job transitions to IN_PROGRESS.
         * 3. Winning bid marked ACCEPTED.
         * 4. All other bids marked REJECTED.
         * 5. Winners and losers notified via WebSocket.
         *
         * The entire operation is wrapped in a single transaction.
         * If lead fee deduction fails (insufficient balance), the whole thing rolls
         * back.
         *
         * @param jobId       the job being assigned
         * @param bidId       the winning bid
         * @param clientEmail from JWT principal — ensures only the owner can accept
         */
        @Transactional
        @PreAuthorize("hasRole('CLIENT')")
        public void acceptBid(UUID jobId, UUID bidId, String clientEmail) {
                // 1. Load and validate job
                JobRequest job = jobRequestRepository.findById(jobId)
                                .orElseThrow(() -> new ResourceNotFoundException("JobRequest", jobId));

                if (!job.getClient().getEmail().equals(clientEmail)) {
                        throw new BusinessException("You can only accept bids on your own jobs");
                }
                if (job.getStatus() != JobStatus.OPEN) {
                        throw new BusinessException(
                                        "Can only accept bids on OPEN jobs. Current status: " + job.getStatus());
                }

                // 2. Load and validate the winning bid
                Bid winningBid = bidRepository.findById(bidId)
                                .orElseThrow(() -> new ResourceNotFoundException("Bid", bidId));

                if (!winningBid.getJobRequest().getId().equals(jobId)) {
                        throw new BusinessException("This bid does not belong to the specified job");
                }
                if (winningBid.getStatus() != BidStatus.PENDING) {
                        throw new BusinessException("Only PENDING bids can be accepted");
                }

                // 3. Deduct lead fee — throws BusinessException if balance insufficient
                // This is inside the @Transactional boundary → rolls back on failure
                BigDecimal newBalance = walletService.deductLeadFee(winningBid.getWorker());

                // 4. Mark winning bid ACCEPTED
                winningBid.setStatus(BidStatus.ACCEPTED);
                bidRepository.save(winningBid);

                // 5. Fetch losing bids BEFORE bulk-rejecting so we can notify each worker.
                // The winner is already ACCEPTED at this point, so the query returns only the
                // remaining PENDING bids (i.e., the losers). Worker association is JOIN FETCHed
                // to avoid N+1 queries when we iterate below.
                List<Bid> losingBids = bidRepository.findPendingBidsByJobId(jobId);

                // 6. Reject all other PENDING bids in one bulk UPDATE
                int rejectedCount = bidRepository.rejectOtherBids(jobId, bidId);
                log.info("Rejected {} other bids on job [{}]", rejectedCount, jobId);

                // 7. Transition job to IN_PROGRESS
                job.setStatus(JobStatus.IN_PROGRESS);
                job.setAcceptedWorker(winningBid.getWorker());
                jobRequestRepository.save(job);

                log.info("Client [{}] accepted bid [{}] on job [{}]. Worker: [{}]",
                                clientEmail, bidId, jobId, winningBid.getWorker().getEmail());

                // 8. Notify winning worker
                messagingTemplate.convertAndSendToUser(
                                winningBid.getWorker().getEmail(),
                                "/queue/notifications",
                                new NotificationDto("BID_ACCEPTED", jobId,
                                                "Your bid has been accepted! Please proceed to the job site."));

                // 9. Notify wallet deduction
                messagingTemplate.convertAndSendToUser(
                                winningBid.getWorker().getEmail(),
                                "/queue/wallet",
                                new WalletUpdateDto(
                                                winningBid.getWorker().getId(),
                                                newBalance,
                                                walletService.getLeadFee(),
                                                "Lead fee for job acceptance"));

                // 10. Notify each losing worker individually
                losingBids.forEach(losingBid ->
                                messagingTemplate.convertAndSendToUser(
                                                losingBid.getWorker().getEmail(),
                                                "/queue/notifications",
                                                new NotificationDto("BID_REJECTED", jobId,
                                                                "Unfortunately your bid was not selected for this job.")));
        }

        // Small inner record for notifications — no separate file needed at this scale
        private record NotificationDto(String type, UUID jobId, String message) {
        }
}
