package com.marketplace.job.dto;

import com.marketplace.shared.enums.BidStatus;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

/**
 * Read model for a bid.
 * Sent to the client in real-time via WebSocket: /user/queue/jobs/{jobId}/bids
 * Also returned in the job detail REST response.
 */
public record BidResponse(
        UUID bidId,
        UUID jobId,
        UUID workerId,
        String workerName,
        String workerProfession,
        BigDecimal amount,
        String message,
        BidStatus status,
        Instant createdAt) {
}
