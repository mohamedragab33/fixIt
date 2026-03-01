package com.marketplace.job.domain;

import com.marketplace.shared.enums.JobStatus;
import com.marketplace.shared.enums.ServiceCategory;
import com.marketplace.user.domain.User;
import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;
import org.locationtech.jts.geom.Point;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

/**
 * Maps to the existing `job_request` table.
 *
 * Key design decisions:
 * - `bids` is LAZY loaded — never eagerly fetch the bid list unless the UI asks
 * for it.
 * - `acceptedWorker` is nullable — only set when status transitions to
 * IN_PROGRESS.
 * - `expiresAt` is set at creation time: now() + 24h (enforced by
 * app.job-expiry-hours config).
 * - `proposedPrice` is the client's opening offer — workers bid against this.
 */
@Entity
@Table(name = "job_request", indexes = {
        @Index(name = "idx_job_status_category", columnList = "status, category"),
        @Index(name = "idx_job_client_id", columnList = "client_id")
})
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class JobRequest {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(updatable = false, nullable = false)
    private UUID id;

    /**
     * The CLIENT who posted this job.
     * LAZY fetch — we don't need user details in every job query.
     */
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "client_id", nullable = false)
    private User client;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 30)
    private ServiceCategory category;

    @Column(nullable = false, length = 1000)
    private String description;

    /**
     * The job site location — GEOGRAPHY(Point, 4326) in PostgreSQL.
     * Used by ST_DWithin to find nearby available workers at job creation.
     */
    @Column(name = "location", columnDefinition = "geometry(Point, 4326)", nullable = false)
    private Point location;

    /**
     * Human-readable address sent by the Flutter map picker
     * (e.g., "123 El-Tahrir Square, Cairo").
     */
    @Column(name = "address_label", length = 250)
    private String addressLabel;

    /**
     * The client's opening price offer.
     * Workers can bid at, above, or below this amount.
     */
    @Column(name = "proposed_price", nullable = false, precision = 10, scale = 2)
    private BigDecimal proposedPrice;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    @Builder.Default
    private JobStatus status = JobStatus.OPEN;

    /**
     * Set when the client accepts a bid — transitions job to IN_PROGRESS.
     * Null until that point.
     */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "accepted_worker_id")
    private User acceptedWorker;

    /**
     * All bids placed on this job.
     * CascadeType.ALL — deleting a job removes its bids too.
     * orphanRemoval = true — if a bid is removed from this list, it's deleted.
     */
    @OneToMany(mappedBy = "jobRequest", cascade = CascadeType.ALL, fetch = FetchType.LAZY, orphanRemoval = true)
    @Builder.Default
    private List<Bid> bids = new ArrayList<>();

    @CreationTimestamp
    @Column(name = "created_at", updatable = false)
    private Instant createdAt;

    /**
     * Set at creation: createdAt + app.job-expiry-hours.
     * The @Scheduled cron job in JobService checks this field.
     */
    @Column(name = "expires_at")
    private Instant expiresAt;
}
