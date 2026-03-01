package com.marketplace.job.domain;

import com.marketplace.shared.enums.BidStatus;
import com.marketplace.user.domain.User;
import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

/**
 * Maps to the existing `bid` table.
 *
 * Database-level constraint:
 * UNIQUE(job_request_id, worker_id) — enforced in init.sql.
 * This prevents a worker from placing two bids on the same job.
 * The service layer also checks this, but the DB is the ultimate guard.
 *
 * The `amount` column holds the worker's offered price.
 * This may equal, exceed, or undercut the client's proposedPrice.
 */
@Entity
@Table(name = "bid", uniqueConstraints = {
        // Mirrors the UNIQUE constraint in init.sql — Hibernate validates this on
        // startup.
        @UniqueConstraint(name = "uq_bid_job_worker", columnNames = { "job_request_id", "worker_id" })
}, indexes = {
        @Index(name = "idx_bid_job_request_id", columnList = "job_request_id"),
        @Index(name = "idx_bid_worker_id", columnList = "worker_id"),
        @Index(name = "idx_bid_status", columnList = "status")
})
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Bid {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(updatable = false, nullable = false)
    private UUID id;

    /**
     * The job this bid is for.
     * LAZY — avoid fetching the full job when we only need bid details.
     */
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "job_request_id", nullable = false)
    private JobRequest jobRequest;

    /**
     * The worker who placed this bid.
     */
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "worker_id", nullable = false)
    private User worker;

    /**
     * The price the worker is willing to do the job for.
     * Maps to `amount` column — matching init.sql column name.
     */
    @Column(name = "amount", nullable = false, precision = 10, scale = 2)
    private BigDecimal amount;

    /**
     * Optional text note from the worker.
     * E.g., "I can arrive in 30 minutes with all tools."
     */
    @Column(name = "message", length = 500)
    private String message;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    @Builder.Default
    private BidStatus status = BidStatus.PENDING;

    @CreationTimestamp
    @Column(name = "created_at", updatable = false)
    private Instant createdAt;
}
