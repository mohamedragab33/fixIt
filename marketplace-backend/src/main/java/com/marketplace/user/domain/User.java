package com.marketplace.user.domain;

import com.marketplace.shared.enums.ServiceCategory;
import com.marketplace.shared.enums.UserRole;
import jakarta.persistence.*;
import lombok.*;
import org.locationtech.jts.geom.Point;

import java.math.BigDecimal;
import java.util.UUID;

/**
 * Maps to the existing `app_user` table created by init.sql.
 *
 * PostGIS mapping:
 * The `location` column is GEOGRAPHY(Point, 4326) in PostgreSQL.
 * Hibernate Spatial (via hibernate-spatial dependency) maps this
 * automatically to org.locationtech.jts.geom.Point.
 * SRID 4326 = WGS84 standard GPS coordinates (lat/lon).
 *
 * IMPORTANT: JTS Point uses coordinate order (x=longitude, y=latitude).
 * Always use GeoUtils.createPoint(longitude, latitude) to build Points.
 */
@Entity
@Table(name = "app_user") // ← matches your init.sql table name
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class User {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(updatable = false, nullable = false)
    private UUID id;

    /**
     * Full display name of the user (e.g., "Ahmed Hassan").
     * Maps to `name` column — not `full_name`, matching init.sql.
     */
    @Column(name = "name", nullable = false, length = 100)
    private String name;

    @Column(nullable = false, unique = true, length = 255)
    private String email;

    /**
     * BCrypt-hashed password. Never store or expose plain text.
     * Maps to `password_hash` column from init.sql.
     */
    @Column(name = "password_hash", nullable = false)
    private String passwordHash;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private UserRole role;

    /**
     * Only meaningful for WORKER role — the technician's trade.
     * For CLIENT users this will be null.
     */
    @Enumerated(EnumType.STRING)
    @Column(length = 30)
    private ServiceCategory profession;

    /**
     * Worker's last known GPS location.
     * Column type: GEOGRAPHY(Point, 4326) — Hibernate Spatial handles the mapping.
     *
     * Why NOT @Column(columnDefinition = ...)?
     * With Hibernate Spatial on the classpath, Hibernate auto-detects
     * the JTS Point type and maps it correctly. The columnDefinition
     * is only needed if you're generating DDL (ddl-auto=create),
     * but we use ddl-auto=validate with a pre-existing schema.
     */
    @Column(name = "location", columnDefinition = "geometry(Point, 4326)")
    private Point location;

    /**
     * Wallet balance — used to deduct the lead fee when a bid is accepted.
     * Precision(10,2): supports up to 99,999,999.99
     */
    @Column(name = "wallet_balance", nullable = false, precision = 10, scale = 2)
    @Builder.Default
    private BigDecimal walletBalance = BigDecimal.ZERO;

    @Column(name = "is_available")
    @Builder.Default
    private boolean available = false;

    // -------------------------------------------------------
    // Spring Security helper — not a DB column
    // -------------------------------------------------------

    /**
     * Returns the value used as the Spring Security principal name.
     * We use email as the unique identifier for authentication.
     */
    @Transient
    public String getUsername() {
        return this.email;
    }
}
