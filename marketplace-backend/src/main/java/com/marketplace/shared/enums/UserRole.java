package com.marketplace.shared.enums;

/**
 * Defines the two roles in the system.
 * - CLIENT: Posts job requests and selects workers.
 * - WORKER: Views nearby jobs and places bids.
 *
 * Stored as VARCHAR in the DB to avoid PostgreSQL enum migration pain.
 */
public enum UserRole {
    CLIENT,
    WORKER
}
