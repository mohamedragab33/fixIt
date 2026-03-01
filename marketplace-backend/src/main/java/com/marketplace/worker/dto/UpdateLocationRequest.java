package com.marketplace.worker.dto;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotNull;

/**
 * Sent by a WORKER to update their current GPS position.
 * Called periodically by the Flutter app (e.g., every 30 seconds while online).
 * PATCH /api/workers/location
 */
public record UpdateLocationRequest(

        @NotNull(message = "Longitude is required") @DecimalMin(value = "-180.0") @DecimalMax(value = "180.0") Double longitude,

        @NotNull(message = "Latitude is required") @DecimalMin(value = "-90.0") @DecimalMax(value = "90.0") Double latitude) {
}
