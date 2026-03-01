package com.marketplace.user.api;

import com.marketplace.user.dto.AuthResponse;
import com.marketplace.user.dto.LoginRequest;
import com.marketplace.user.dto.RegisterRequest;
import com.marketplace.user.service.AuthService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

/**
 * Authentication REST controller.
 *
 * All endpoints under /api/auth/** are public (see SecurityConfig).
 *
 * Responses use HTTP 201 Created for registration (new resource created)
 * and HTTP 200 OK for login (existing resource accessed).
 */
@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
public class AuthController {

    private final AuthService authService;

    /**
     * POST /api/auth/register
     * Registers a new CLIENT or WORKER account.
     *
     * Request body example (WORKER):
     * {
     * "name": "Ahmed Hassan",
     * "email": "ahmed@example.com",
     * "password": "securepassword",
     * "role": "WORKER",
     * "profession": "PLUMBER"
     * }
     */
    @PostMapping("/register")
    public ResponseEntity<AuthResponse> register(@Valid @RequestBody RegisterRequest request) {
        AuthResponse response = authService.register(request);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    /**
     * POST /api/auth/login
     * Authenticates and returns a JWT.
     *
     * Request body example:
     * {
     * "email": "ahmed@example.com",
     * "password": "securepassword"
     * }
     */
    @PostMapping("/login")
    public ResponseEntity<AuthResponse> login(@Valid @RequestBody LoginRequest request) {
        AuthResponse response = authService.login(request);
        return ResponseEntity.ok(response);
    }
}
