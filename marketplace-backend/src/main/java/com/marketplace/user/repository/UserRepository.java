package com.marketplace.user.repository;

import com.marketplace.user.domain.User;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface UserRepository extends JpaRepository<User, UUID> {

        Optional<User> findByEmail(String email);

        boolean existsByEmail(String email);

        /**
         * PostGIS geo-query: finds available WORKER users within a given radius.
         *
         * IMPORTANT: We use CAST(x AS geography) instead of x::geography
         * because the Spring Data @Param named parameter parser treats "::" as
         * the start of a named param (e.g., ::geography → :geography → error).
         * Using the SQL standard CAST() function avoids this issue entirely.
         *
         * CAST to geography gives accurate meter-based distance even though the
         * column is stored as geometry(Point, 4326).
         *
         * @param latitude     Job site latitude (Y axis)
         * @param longitude    Job site longitude (X axis)
         * @param radiusMeters Search radius in meters (e.g., 5000.0 for 5 km)
         * @param category     ServiceCategory enum name as String (e.g., "PLUMBER")
         */
        @Query(value = """
                        SELECT u.* FROM app_user u
                        WHERE u.role = 'WORKER'
                          AND u.is_available = true
                          AND u.profession   = :category
                          AND u.location IS NOT NULL
                          AND ST_DWithin(
                                CAST(u.location AS geography),
                                CAST(ST_SetSRID(ST_MakePoint(:longitude, :latitude), 4326) AS geography),
                                :radiusMeters
                              )
                        ORDER BY ST_Distance(
                            CAST(u.location AS geography),
                            CAST(ST_SetSRID(ST_MakePoint(:longitude, :latitude), 4326) AS geography)
                        ) ASC
                        """, nativeQuery = true)
        List<User> findNearbyAvailableWorkers(
                        @Param("latitude") double latitude,
                        @Param("longitude") double longitude,
                        @Param("radiusMeters") double radiusMeters,
                        @Param("category") String category);

        /**
         * Atomic wallet deduction.
         * Only updates if current balance >= amount — acts as an optimistic lock
         * to prevent double-deductions under concurrent requests.
         * Returns 1 on success, 0 on insufficient balance.
         */
        @Modifying
        @Query("UPDATE User u SET u.walletBalance = u.walletBalance - :amount " +
                        "WHERE u.id = :userId AND u.walletBalance >= :amount")
        int deductFromWallet(@Param("userId") UUID userId, @Param("amount") BigDecimal amount);
}
