package com.marketplace.job.service;

import com.marketplace.job.domain.Bid;
import com.marketplace.job.dto.BidResponse;

/**
 * Stateless utility that converts a {@link Bid} entity to a {@link BidResponse} DTO.
 *
 * <p>Centralising this mapping eliminates the duplicate {@code toBidResponse()} private
 * methods that previously existed in both {@link JobService} and {@link BiddingService}.</p>
 */
public final class BidMapper {

    private BidMapper() {
        // utility class — no instantiation
    }

    /**
     * Maps a persisted {@link Bid} to its REST/WebSocket representation.
     *
     * @param bid a fully-loaded Bid entity (worker and jobRequest associations must be initialised)
     * @return the corresponding {@link BidResponse} record
     */
    public static BidResponse toResponse(Bid bid) {
        return new BidResponse(
                bid.getId(),
                bid.getJobRequest().getId(),
                bid.getWorker().getId(),
                bid.getWorker().getName(),
                bid.getWorker().getProfession() != null
                        ? bid.getWorker().getProfession().name()
                        : null,
                bid.getAmount(),
                bid.getMessage(),
                bid.getStatus(),
                bid.getCreatedAt());
    }
}
