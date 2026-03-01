package com.marketplace.shared.exception;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.ResponseStatus;

/**
 * Thrown when an operation violates a business rule.
 * Examples:
 * - Worker tries to place a second bid on the same job.
 * - Client tries to accept a bid on a non-OPEN job.
 * - Worker has insufficient wallet balance (when deducting lead fee).
 */
@ResponseStatus(HttpStatus.CONFLICT)
public class BusinessException extends RuntimeException {

    public BusinessException(String message) {
        super(message);
    }
}
