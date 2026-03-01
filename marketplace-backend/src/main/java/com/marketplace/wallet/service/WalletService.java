package com.marketplace.wallet.service;

import com.marketplace.shared.exception.BusinessException;
import com.marketplace.user.domain.User;
import com.marketplace.user.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;

/**
 * Wallet service — handles lead fee deduction from the winning worker's
 * balance.
 *
 * Atomicity strategy:
 * We use a single UPDATE ... WHERE wallet_balance >= :amount query.
 * This avoids a race condition where two concurrent requests both read the same
 * balance, both think it's sufficient, and both subtract (double-deduction).
 * The WHERE clause acts as an optimistic lock — only one thread can win.
 *
 * If the UPDATE returns 0 rows → insufficient balance → throw
 * BusinessException.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class WalletService {

    private final UserRepository userRepository;

    @Value("${app.lead-fee}")
    private BigDecimal leadFee;

    /**
     * Deducts the configured lead fee from the worker's wallet.
     *
     * @param worker The worker user (must have role=WORKER)
     * @throws BusinessException if the wallet balance is insufficient
     */
    @Transactional
    public BigDecimal deductLeadFee(User worker) {
        log.info("Deducting lead fee {} from worker: {}", leadFee, worker.getEmail());

        // Atomic deduction: only succeeds if balance >= leadFee
        int rowsUpdated = userRepository.deductFromWallet(worker.getId(), leadFee);

        if (rowsUpdated == 0) {
            BigDecimal currentBalance = userRepository.findById(worker.getId())
                    .map(User::getWalletBalance)
                    .orElse(BigDecimal.ZERO);

            throw new BusinessException(
                    String.format("Insufficient wallet balance. Lead fee is %.2f but current balance is %.2f",
                            leadFee, currentBalance));
        }

        // Re-fetch to get the updated balance for the notification DTO
        BigDecimal newBalance = userRepository.findById(worker.getId())
                .map(User::getWalletBalance)
                .orElse(BigDecimal.ZERO);

        log.info("Lead fee deducted from worker {}. New balance: {}", worker.getEmail(), newBalance);
        return newBalance;
    }

    public BigDecimal getLeadFee() {
        return leadFee;
    }
}
