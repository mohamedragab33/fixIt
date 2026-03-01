package com.marketplace.shared.security;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.messaging.Message;
import org.springframework.messaging.MessageChannel;
import org.springframework.messaging.MessageDeliveryException;
import org.springframework.messaging.simp.stomp.StompCommand;
import org.springframework.messaging.simp.stomp.StompHeaderAccessor;
import org.springframework.messaging.support.ChannelInterceptor;
import org.springframework.messaging.support.MessageHeaderAccessor;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.stereotype.Component;

/**
 * WebSocket JWT Authentication Interceptor.
 *
 * How it works:
 * 1. The Flutter STOMP client sends a CONNECT frame with:
 * STOMP headers: Authorization: Bearer <jwt_token>
 * 2. This interceptor intercepts ONLY the CONNECT command.
 * 3. Extracts and validates the JWT.
 * 4. Sets a UsernamePasswordAuthenticationToken as the STOMP session's
 * Principal.
 * 5. From this point, every @MessageMapping method receives the Principal
 * via its method signature, and convertAndSendToUser() can route
 * private messages to this specific user by their email.
 *
 * Non-CONNECT frames (SUBSCRIBE, SEND, etc.) pass through without
 * re-validation.
 * The Principal set during CONNECT persists for the session lifetime.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class WebSocketAuthChannelInterceptor implements ChannelInterceptor {

    private final JwtService jwtService;
    private final UserDetailsService userDetailsService;

    private static final String BEARER_PREFIX = "Bearer ";

    @Override
    public Message<?> preSend(Message<?> message, MessageChannel channel) {
        StompHeaderAccessor accessor = MessageHeaderAccessor.getAccessor(message, StompHeaderAccessor.class);

        if (accessor == null) {
            return message;
        }

        // Only validate on the initial CONNECT handshake
        if (StompCommand.CONNECT.equals(accessor.getCommand())) {
            String authHeader = accessor.getFirstNativeHeader("Authorization");

            if (authHeader == null || !authHeader.startsWith(BEARER_PREFIX)) {
                log.warn("WebSocket CONNECT received without Authorization header");
                throw new MessageDeliveryException("WebSocket requires a Bearer token in the Authorization header");
            }

            String token = authHeader.substring(BEARER_PREFIX.length());

            try {
                String username = jwtService.extractUsername(token);
                UserDetails userDetails = userDetailsService.loadUserByUsername(username);

                if (!jwtService.isTokenValid(token, userDetails)) {
                    throw new MessageDeliveryException("WebSocket JWT token is expired or invalid");
                }

                // Build a Spring Security authentication object
                UsernamePasswordAuthenticationToken authentication = new UsernamePasswordAuthenticationToken(
                        userDetails,
                        null,
                        userDetails.getAuthorities());

                // Set as the STOMP session principal.
                // principal.getName() = email (used by convertAndSendToUser)
                accessor.setUser(authentication);
                log.debug("WebSocket CONNECT authenticated: {}", username);

            } catch (MessageDeliveryException e) {
                throw e; // Re-throw — already formatted
            } catch (Exception e) {
                log.warn("WebSocket JWT validation failed: {}", e.getMessage());
                throw new MessageDeliveryException("WebSocket authentication failed: " + e.getMessage());
            }
        }

        return message;
    }
}
