package com.marketplace.user.dto;

import com.marketplace.shared.enums.UserRole;

import java.util.UUID;

/**
 * Authentication response — returned on successful login or registration.
 * Contains the JWT and the essential user context the Flutter app needs
 * to initialize the UI (role-based routing, display name, etc.).
 */
public record AuthResponse(
        String accessToken,
        UUID userId,
        String name,
        String email,
        UserRole role) {
}
