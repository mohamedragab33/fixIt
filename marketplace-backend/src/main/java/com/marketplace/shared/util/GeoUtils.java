package com.marketplace.shared.util;

import org.locationtech.jts.geom.Coordinate;
import org.locationtech.jts.geom.GeometryFactory;
import org.locationtech.jts.geom.Point;
import org.locationtech.jts.geom.PrecisionModel;

/**
 * Factory utility for creating PostGIS-compatible JTS Point objects.
 *
 * Rules:
 * 1. ALWAYS use SRID 4326 (WGS84 — standard GPS coordinate system).
 * 2. JTS coordinate order is (X, Y) = (LONGITUDE, LATITUDE).
 * This is the opposite of the common "lat, lon" convention!
 * Passing them in the wrong order will place your point on the wrong
 * side of the world. Every call site MUST follow the (lon, lat) order.
 */
public final class GeoUtils {

    private static final int WGS84_SRID = 4326;

    // Thread-safe: GeometryFactory is stateless after construction.
    private static final GeometryFactory GEOMETRY_FACTORY = new GeometryFactory(new PrecisionModel(), WGS84_SRID);

    private GeoUtils() {
        // Utility class — no instantiation
    }

    /**
     * Creates a PostGIS-compatible {@link Point} for storing in the DB.
     *
     * @param longitude X-axis value (e.g., 31.2357 for Cairo)
     * @param latitude  Y-axis value (e.g., 30.0444 for Cairo)
     * @return JTS Point with SRID=4326
     */
    public static Point createPoint(double longitude, double latitude) {
        Coordinate coordinate = new Coordinate(longitude, latitude);
        return GEOMETRY_FACTORY.createPoint(coordinate);
    }

    /**
     * Extracts longitude from a JTS Point (X coordinate).
     */
    public static double getLongitude(Point point) {
        return point.getX();
    }

    /**
     * Extracts latitude from a JTS Point (Y coordinate).
     */
    public static double getLatitude(Point point) {
        return point.getY();
    }
}
