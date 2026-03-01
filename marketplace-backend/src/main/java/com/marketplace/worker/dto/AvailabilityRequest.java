package com.marketplace.worker.dto;

import jakarta.validation.constraints.NotNull;

/**
 * Sent by a WORKER to toggle their online/offline status.
 * PATCH /api/workers/availability
 *
 * When available=false, the worker will no longer appear in ST_DWithin
 * geo-queries
 * and will stop receiving new job broadcasts.
 */
public record AvailabilityRequest(

        @NotNull(message = "Available field is required") Boolean available) {
}
