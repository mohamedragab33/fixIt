package com.marketplace.job.api;

import com.marketplace.job.dto.BidResponse;
import com.marketplace.job.dto.CreateJobRequest;
import com.marketplace.job.dto.JobRequestResponse;
import com.marketplace.job.dto.PlaceBidRequest;
import com.marketplace.job.service.BiddingService;
import com.marketplace.job.service.JobService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.UUID;

/**
 * REST controller for job request lifecycle.
 *
 * Identity is ALWAYS taken from the JWT principal, never from the request body.
 * This prevents privilege escalation (e.g., a worker claiming to be a client).
 */
@RestController
@RequestMapping("/api/jobs")
@RequiredArgsConstructor
public class JobController {

    private final JobService jobService;
    private final BiddingService biddingService;

    // ── Job CRUD ─────────────────────────────────────────

    @PostMapping
    public ResponseEntity<JobRequestResponse> createJob(
            @Valid @RequestBody CreateJobRequest request,
            @AuthenticationPrincipal UserDetails principal) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(jobService.createJob(request, principal.getUsername()));
    }

    @GetMapping
    public ResponseEntity<List<JobRequestResponse>> getJobs(@RequestParam(required = false) String category) {
        if (category == null || category.isBlank()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "Query parameter 'category' is required. Example: /api/jobs?category=PLUMBER");
        }
        return ResponseEntity.ok(jobService.getOpenJobsByCategory(category));
    }

    @GetMapping("/{jobId}")
    public ResponseEntity<JobRequestResponse> getJob(@PathVariable UUID jobId) {
        return ResponseEntity.ok(jobService.getJobById(jobId));
    }

    @GetMapping("/my")
    public ResponseEntity<List<JobRequestResponse>> getMyJobs(
            @AuthenticationPrincipal UserDetails principal) {
        return ResponseEntity.ok(jobService.getMyJobs(principal.getUsername()));
    }

    @PostMapping("/{jobId}/cancel")
    public ResponseEntity<Void> cancelJob(
            @PathVariable UUID jobId,
            @AuthenticationPrincipal UserDetails principal) {
        jobService.cancelJob(jobId, principal.getUsername());
        return ResponseEntity.noContent().build();
    }

    // ── Bidding ──────────────────────────────────────────

    /**
     * POST /api/jobs/{jobId}/bids
     * Worker places a bid via REST (mirrors the WebSocket /app/bids.place path).
     * Useful for REST clients and testing. Same business logic, same service call.
     */
    @PostMapping("/{jobId}/bids")
    public ResponseEntity<BidResponse> placeBid(
            @PathVariable UUID jobId,
            @Valid @RequestBody PlaceBidRequest request,
            @AuthenticationPrincipal UserDetails principal) {
        // jobId always comes from path — body jobId is overridden to prevent mismatch
        PlaceBidRequest safe = new PlaceBidRequest(jobId, request.amount(), request.message());
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(biddingService.placeBid(safe, principal.getUsername()));
    }

    /**
     * POST /api/jobs/{jobId}/bids/{bidId}/accept
     * Client accepts a specific bid.
     * → lead fee deducted from worker wallet
     * → job status → IN_PROGRESS
     * → all other bids → REJECTED
     * → WebSocket notifications sent to winner + losers
     */
    @PostMapping("/{jobId}/bids/{bidId}/accept")
    public ResponseEntity<Void> acceptBid(
            @PathVariable UUID jobId,
            @PathVariable UUID bidId,
            @AuthenticationPrincipal UserDetails principal) {
        biddingService.acceptBid(jobId, bidId, principal.getUsername());
        return ResponseEntity.noContent().build();
    }
}
