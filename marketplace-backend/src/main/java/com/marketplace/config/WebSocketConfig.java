package com.marketplace.config;

import com.marketplace.shared.security.WebSocketAuthChannelInterceptor;
import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Configuration;
import org.springframework.messaging.simp.config.ChannelRegistration;
import org.springframework.messaging.simp.config.MessageBrokerRegistry;
import org.springframework.web.socket.config.annotation.EnableWebSocketMessageBroker;
import org.springframework.web.socket.config.annotation.StompEndpointRegistry;
import org.springframework.web.socket.config.annotation.WebSocketMessageBrokerConfigurer;

/**
 * STOMP over WebSocket configuration.
 *
 * Broker topology:
 * - /topic/** → Broadcast (1-to-many): e.g., new job notifications sent to
 * all workers subscribed to /topic/jobs/plumber
 * - /queue/** → Private (1-to-1): e.g., bid notifications sent only to the
 * specific client who owns the job
 *
 * Client publishes to: /app/bids.place (→ BiddingWebSocketController)
 * Client subscribes to: /topic/jobs/{category} (workers)
 * /user/queue/jobs/{jobId}/bids (client — bids incoming)
 * /user/queue/wallet (worker — fee deducted)
 *
 * Authentication:
 * The JWT is extracted from the STOMP CONNECT frame header by
 * WebSocketAuthChannelInterceptor. From that point, every inbound message
 * carries the authenticated Principal, enabling /user/** private routing.
 */
@Configuration
@EnableWebSocketMessageBroker
@RequiredArgsConstructor
public class WebSocketConfig implements WebSocketMessageBrokerConfigurer {

    private final WebSocketAuthChannelInterceptor webSocketAuthChannelInterceptor;

    @Override
    public void configureMessageBroker(MessageBrokerRegistry registry) {
        // In-memory broker for /topic (broadcast) and /queue (private)
        // Phase 2+: swap with RabbitMQ/Redis for multi-node deployment
        registry.enableSimpleBroker("/topic", "/queue");

        // Prefix for @MessageMapping methods in controllers
        registry.setApplicationDestinationPrefixes("/app");

        // Prefix for convertAndSendToUser() — Spring routes /user/queue/X
        // to the specific user's private channel
        registry.setUserDestinationPrefix("/user");
    }

    @Override
    public void registerStompEndpoints(StompEndpointRegistry registry) {
        registry.addEndpoint("/ws")
                .setAllowedOriginPatterns("*") // Lock down in production
                .withSockJS(); // SockJS fallback for Web clients
    }

    /**
     * Adds the JWT auth interceptor to the inbound channel.
     * This intercepts the CONNECT frame and sets the Principal
     * before any message reaches a controller.
     */
    @Override
    public void configureClientInboundChannel(ChannelRegistration registration) {
        registration.interceptors(webSocketAuthChannelInterceptor);
    }
}
