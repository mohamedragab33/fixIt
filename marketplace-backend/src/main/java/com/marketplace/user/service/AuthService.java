package com.marketplace.user.service;

import com.marketplace.shared.enums.UserRole;
import com.marketplace.shared.exception.BusinessException;
import com.marketplace.shared.security.JwtService;
import com.marketplace.user.domain.User;
import com.marketplace.user.dto.AuthResponse;
import com.marketplace.user.dto.LoginRequest;
import com.marketplace.user.dto.RegisterRequest;
import com.marketplace.user.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Authentication service — handles registration and login.
 *
 * Design choices:
 * - @Transactional on register() so if token generation somehow fails,
 * the user record is not persisted (atomicity).
 * - AuthenticationManager.authenticate() does the password verification
 * via BCrypt — we never compare passwords manually.
 * - WorkerProfile creation is deferred to a separate ProfileService (Phase 2).
 * For now, the Worker's profession is stored directly on the User entity.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class AuthService {

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final AuthenticationManager authenticationManager;
    private final UserDetailsService userDetailsService;

    @Transactional
    public AuthResponse register(RegisterRequest request) {
        if (userRepository.existsByEmail(request.email())) {
            throw new BusinessException("An account with email '" + request.email() + "' already exists");
        }

        // Validate worker must have a profession
        if (request.role() == UserRole.WORKER && request.profession() == null) {
            throw new BusinessException("Workers must specify a profession/category");
        }

        User user = User.builder()
                .name(request.name())
                .email(request.email())
                .passwordHash(passwordEncoder.encode(request.password()))
                .role(request.role())
                .profession(request.profession())
                .build();

        User savedUser = userRepository.save(user);
        log.info("New user registered: {} [{}]", savedUser.getEmail(), savedUser.getRole());

        String token = generateTokenForUser(savedUser);
        return toAuthResponse(savedUser, token);
    }

    @Transactional(readOnly = true)
    public AuthResponse login(LoginRequest request) {
        // authenticate() throws BadCredentialsException if login fails
        authenticationManager.authenticate(
                new UsernamePasswordAuthenticationToken(request.email(), request.password()));

        User user = userRepository.findByEmail(request.email())
                .orElseThrow(() -> new BusinessException("User not found"));

        String token = generateTokenForUser(user);
        log.info("User logged in: {}", user.getEmail());
        return toAuthResponse(user, token);
    }

    private String generateTokenForUser(User user) {
        UserDetails userDetails = userDetailsService.loadUserByUsername(user.getEmail());
        return jwtService.generateToken(userDetails, user.getId(), user.getRole().name());
    }

    private AuthResponse toAuthResponse(User user, String token) {
        return new AuthResponse(token, user.getId(), user.getName(), user.getEmail(), user.getRole());
    }
}
