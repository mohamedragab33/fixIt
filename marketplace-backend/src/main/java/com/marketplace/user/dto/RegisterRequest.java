package com.marketplace.user.dto;

import com.marketplace.shared.enums.ServiceCategory;
import com.marketplace.shared.enums.UserRole;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/**
 * Registration request payload.
 * Java 16+ record: immutable, auto-generated equals/hashCode/toString.
 *
 * Validation annotations are processed by Spring's @Valid on the controller.
 *
 * profession is optional — required only when role = WORKER.
 * The service layer validates this business rule.
 */
public record RegisterRequest(

        @NotBlank(message = "Name is required") @Size(max = 100) String name,

        @NotBlank(message = "Email is required") @Email(message = "Email format is invalid") String email,

        @NotBlank(message = "Password is required") @Size(min = 8, message = "Password must be at least 8 characters") String password,

        @NotNull(message = "Role is required") UserRole role,

        // Required for WORKER, null for CLIENT
        ServiceCategory profession) {
}
