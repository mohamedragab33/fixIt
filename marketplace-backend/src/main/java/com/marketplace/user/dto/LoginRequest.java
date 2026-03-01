package com.marketplace.user.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;

/**
 * Login request payload.
 */
public record LoginRequest(

        @NotBlank(message = "Email is required") @Email String email,

        @NotBlank(message = "Password is required") String password) {
}
