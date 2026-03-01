package com.marketplace.job.dto;

import java.math.BigDecimal;
import java.util.UUID;

/**
 * Sent to a WORKER via /user/queue/wallet after their bid is accepted
 * and the lead fee has been deducted.
 */
public record WalletUpdateDto(
        UUID workerId,
        BigDecimal newBalance,
        BigDecimal amountDeducted,
        String reason // e.g., "Lead fee for job acceptance"
) {
}
