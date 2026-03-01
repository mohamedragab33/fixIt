package com.marketplace.job.dto;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotNull;

import java.math.BigDecimal;
import java.util.UUID;

/**
 * Sent by a WORKER via WebSocket to /app/bids.place.
 * The worker's identity comes from the JWT stored in the STOMP session
 * (set by WebSocketAuthChannelInterceptor), NOT from this payload —
 * this prevents workers from spoofing bids as other workers.
 */
public record PlaceBidRequest(

        @NotNull(message = "Job ID is required") UUID jobId,

        @NotNull(message = "Bid amount is required") @DecimalMin(value = "0.01", message = "Bid amount must be greater than 0") BigDecimal amount,

        String message // optional worker note, e.g. "I can arrive in 20 minutes"
) {
}
