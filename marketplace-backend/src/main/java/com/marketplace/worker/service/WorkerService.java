package com.marketplace.worker.service;

import com.marketplace.shared.exception.ResourceNotFoundException;
import com.marketplace.shared.util.GeoUtils;
import com.marketplace.user.domain.User;
import com.marketplace.user.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Worker service — manages worker profile, location, and availability.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class WorkerService {

    private final UserRepository userRepository;

    /**
     * Updates the worker's current GPS location.
     * Called periodically by the Flutter app while the worker is online.
     */
    @Transactional
    @PreAuthorize("hasRole('WORKER')")
    public void updateLocation(String workerEmail, double longitude, double latitude) {
        User worker = userRepository.findByEmail(workerEmail)
                .orElseThrow(() -> new ResourceNotFoundException("User", workerEmail));

        worker.setLocation(GeoUtils.createPoint(longitude, latitude));
        userRepository.save(worker);

        log.debug("Worker [{}] location updated to ({}, {})", workerEmail, longitude, latitude);
    }

    /**
     * Toggles a worker's online (available) status.
     * When available=false → excluded from ST_DWithin geo-queries → no new job
     * broadcasts.
     * When available=true → included again.
     */
    @Transactional
    @PreAuthorize("hasRole('WORKER')")
    public void updateAvailability(String workerEmail, boolean available) {
        User worker = userRepository.findByEmail(workerEmail)
                .orElseThrow(() -> new ResourceNotFoundException("User", workerEmail));

        worker.setAvailable(available);
        userRepository.save(worker);

        log.info("Worker [{}] is now {}", workerEmail, available ? "ONLINE" : "OFFLINE");
    }
}
