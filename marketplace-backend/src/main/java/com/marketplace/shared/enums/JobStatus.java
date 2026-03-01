package com.marketplace.shared.enums;

/**
 * Lifecycle states of a job request.
 *
 * Transition graph:
 * OPEN ──► IN_PROGRESS (client accepts a bid)
 * OPEN ──► EXPIRED (@Scheduled cron after 24h with no acceptance)
 * OPEN ──► CANCELLED (client cancels manually)
 * IN_PROGRESS ──► COMPLETED (work finished — Phase 2+)
 */
public enum JobStatus {
    OPEN,
    IN_PROGRESS,
    COMPLETED,
    CANCELLED,
    EXPIRED
}
