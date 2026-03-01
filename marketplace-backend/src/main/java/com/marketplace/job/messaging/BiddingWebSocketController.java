package com.marketplace.job.messaging;

import com.marketplace.job.dto.BidResponse;
import com.marketplace.job.dto.PlaceBidRequest;
import com.marketplace.job.service.BiddingService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.messaging.handler.annotation.MessageMapping;
import org.springframework.messaging.handler.annotation.Payload;
import org.springframework.messaging.simp.annotation.SendToUser;
import org.springframework.stereotype.Controller;

import java.security.Principal;

/**
 * STOMP WebSocket message controller for the bidding system.
 *
 * Message flow:
 *
 * Worker → sends to: /app/bids.place
 * (STOMP frame: SEND destination:/app/bids.place body:{...})
 *
 * Server → routes bid to client via:
 * /user/{clientEmail}/queue/jobs/{jobId}/bids
 * (Flutter client subscribes to /user/queue/jobs/{jobId}/bids)
 *
 * Authentication:
 * The Principal parameter is injected by Spring from the STOMP session.
 * It was set by WebSocketAuthChannelInterceptor during the CONNECT handshake.
 * principal.getName() = the worker's email.
 *
 * @SendToUser on placeBid sends the BidResponse back TO THE WORKER
 *             on /user/queue/reply — useful for the worker to confirm their bid
 *             was saved.
 *             The client-bound notification is sent separately inside
 *             BiddingService.
 */
@Slf4j
@Controller
@RequiredArgsConstructor
public class BiddingWebSocketController {

    private final BiddingService biddingService;

    /**
     * Worker places a bid via WebSocket.
     *
     * @param request   bid payload (jobId, amount, optional message)
     * @param principal STOMP session principal — getName() returns worker's email
     * @return BidResponse echoed back to the WORKER (confirmation)
     */
    @MessageMapping("/bids.place")
    @SendToUser("/queue/reply") // Sends confirmation back to THIS worker only
    public BidResponse placeBid(
            @Payload @Valid PlaceBidRequest request,
            Principal principal) {
        log.debug("WebSocket bid from worker [{}]: jobId={}, amount={}",
                principal.getName(), request.jobId(), request.amount());

        // BiddingService also sends the bid to the CLIENT via convertAndSendToUser
        return biddingService.placeBid(request, principal.getName());
    }
}
