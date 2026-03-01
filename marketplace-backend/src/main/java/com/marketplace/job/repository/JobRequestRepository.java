package com.marketplace.job.repository;

import com.marketplace.job.domain.JobRequest;
import com.marketplace.shared.enums.JobStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

@Repository
public interface JobRequestRepository extends JpaRepository<JobRequest, UUID> {

    List<JobRequest> findByClientIdOrderByCreatedAtDesc(UUID clientId);

    List<JobRequest> findByStatusOrderByCreatedAtDesc(JobStatus status);

    @Query("SELECT j FROM JobRequest j WHERE j.status = :status AND j.category = :category ORDER BY j.createdAt DESC")
    List<JobRequest> findByStatusAndCategoryOrderByCreatedAtDesc(@Param("status") JobStatus status,
            @Param("category") com.marketplace.shared.enums.ServiceCategory category);

    /**
     * Bulk-expires all OPEN jobs whose expiresAt has passed.
     * Called every 5 minutes by the @Scheduled cron in JobService.
     *
     * Returns the number of rows updated so we can log it.
     */
    @Modifying
    @Query("UPDATE JobRequest j SET j.status = 'EXPIRED' " +
            "WHERE j.status = 'OPEN' AND j.expiresAt IS NOT NULL AND j.expiresAt < :now")
    int expireOverdueJobs(@Param("now") Instant now);
}
