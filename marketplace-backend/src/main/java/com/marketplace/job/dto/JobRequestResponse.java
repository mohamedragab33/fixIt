package com.marketplace.job.dto;

import com.marketplace.shared.enums.JobStatus;
import com.marketplace.shared.enums.ServiceCategory;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * Read model for a job request.
 * Sent to:
 * 1. The client via REST after job creation.
 * 2. All nearby workers via WebSocket topic /topic/jobs/{category} broadcast.
 *
 * Note: We expose longitude/latitude for the Flutter map to pin the job
 * location.
 * In production, you may want to round coordinates to a ~100m precision for
 * privacy.
 */
public record JobRequestResponse(
        UUID id,
        UUID clientId,
        String clientName,
        ServiceCategory category,
        String description,
        double longitude,
        double latitude,
        String addressLabel,
        BigDecimal proposedPrice,
        JobStatus status,
        int bidCount,
        Instant createdAt,
        Instant expiresAt,
        List<BidResponse> bids // populated only on GET detail — null on broadcast
) {
}
