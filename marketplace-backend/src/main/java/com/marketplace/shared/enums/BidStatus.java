package com.marketplace.shared.enums;

/**
 * Lifecycle states of a bid.
 *
 * Transition graph:
 * PENDING ──► ACCEPTED (client calls accept)
 * PENDING ──► REJECTED (another bid was accepted on the same job)
 */
public enum BidStatus {
    PENDING,
    ACCEPTED,
    REJECTED
}
