package com.marketplace.job.repository;

import com.marketplace.job.domain.Bid;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.UUID;

@Repository
public interface BidRepository extends JpaRepository<Bid, UUID> {

    List<Bid> findByJobRequestIdOrderByCreatedAtAsc(UUID jobRequestId);

    /**
     * Guards against duplicate bids.
     * Called before saving a new bid to give a clear error before the DB constraint
     * fires.
     */
    boolean existsByJobRequestIdAndWorkerId(UUID jobRequestId, UUID workerId);

    /**
     * Rejects all PENDING bids on a job EXCEPT the one that was accepted.
     * Called atomically during bid acceptance to notify losing workers.
     *
     * @param jobRequestId  The job whose other bids get rejected
     * @param acceptedBidId The winning bid — excluded from rejection
     */
    @Modifying
    @Query("UPDATE Bid b SET b.status = 'REJECTED' " +
            "WHERE b.jobRequest.id = :jobRequestId " +
            "AND b.id <> :acceptedBidId " +
            "AND b.status = 'PENDING'")
    int rejectOtherBids(
            @Param("jobRequestId") UUID jobRequestId,
            @Param("acceptedBidId") UUID acceptedBidId);

    /**
     * Fetches all pending bids for a job — used to notify rejected workers via WebSocket.
     * Uses JOIN FETCH to load the worker association eagerly, avoiding N+1 queries
     * when iterating over bids to send per-worker notifications.
     */
    @Query("SELECT b FROM Bid b JOIN FETCH b.worker WHERE b.jobRequest.id = :jobRequestId AND b.status = 'PENDING'")
    List<Bid> findPendingBidsByJobId(@Param("jobRequestId") UUID jobRequestId);
}
