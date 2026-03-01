package com.marketplace.job.dto;

import com.marketplace.shared.enums.ServiceCategory;
import jakarta.validation.constraints.*;

import java.math.BigDecimal;

/**
 * Request body from the Flutter client to create a new job.
 * The Flutter map picker provides longitude/latitude from the device GPS.
 */
public record CreateJobRequest(

        @NotNull(message = "Category is required") ServiceCategory category,

        @NotBlank(message = "Description is required") @Size(min = 10, max = 1000, message = "Description must be between 10 and 1000 characters") String description,

        @NotNull(message = "Longitude is required") @DecimalMin(value = "-180.0", message = "Longitude must be >= -180") @DecimalMax(value = "180.0", message = "Longitude must be <= 180") Double longitude,

        @NotNull(message = "Latitude is required") @DecimalMin(value = "-90.0", message = "Latitude must be >= -90") @DecimalMax(value = "90.0", message = "Latitude must be <= 90") Double latitude,

        @Size(max = 250) String addressLabel,

        @NotNull(message = "Proposed price is required") @DecimalMin(value = "0.01", message = "Proposed price must be greater than 0") BigDecimal proposedPrice) {
}
