package com.marketplace.worker.api;

import com.marketplace.worker.dto.AvailabilityRequest;
import com.marketplace.worker.dto.UpdateLocationRequest;
import com.marketplace.worker.service.WorkerService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.web.bind.annotation.*;

/**
 * Worker REST controller.
 *
 * PATCH /api/workers/location — update GPS location (called ~every 30s while
 * online)
 * PATCH /api/workers/availability — go online or offline
 *
 * All methods require ROLE_WORKER (enforced via @PreAuthorize in
 * WorkerService).
 */
@RestController
@RequestMapping("/api/workers")
@RequiredArgsConstructor
public class WorkerController {

    private final WorkerService workerService;

    /**
     * PATCH /api/workers/location
     * Flutter app calls this periodically while the worker is active.
     *
     * Request body:
     * {
     * "longitude": 31.2357,
     * "latitude": 30.0444
     * }
     */
    @PatchMapping("/location")
    public ResponseEntity<Void> updateLocation(
            @Valid @RequestBody UpdateLocationRequest request,
            @AuthenticationPrincipal UserDetails principal) {
        workerService.updateLocation(principal.getUsername(), request.longitude(), request.latitude());
        return ResponseEntity.noContent().build();
    }

    /**
     * PATCH /api/workers/availability
     * Worker goes online (true) or offline (false).
     *
     * Request body:
     * { "available": true }
     */
    @PatchMapping("/availability")
    public ResponseEntity<Void> updateAvailability(
            @Valid @RequestBody AvailabilityRequest request,
            @AuthenticationPrincipal UserDetails principal) {
        workerService.updateAvailability(principal.getUsername(), request.available());
        return ResponseEntity.noContent().build();
    }
}
