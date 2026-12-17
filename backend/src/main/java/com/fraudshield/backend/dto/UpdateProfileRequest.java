package com.fraudshield.backend.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/**
 * Request body for {@code PUT /api/users/me}. Email and password cannot be changed here.
 */
public class UpdateProfileRequest {

    @NotBlank(message = "Full name is required")
    @Size(min = 2, max = 120, message = "Full name must be between 2 and 120 characters")
    private String fullName;

    @NotBlank(message = "Mobile number is required")
    @Pattern(
            regexp = "^(\\+?[0-9]{1,3}[\\s-]?)?[0-9]{10}$",
            message = "Enter a valid 10-digit mobile number"
    )
    private String mobile;

    public UpdateProfileRequest() {
    }

    public UpdateProfileRequest(String fullName, String mobile) {
        this.fullName = fullName;
        this.mobile = mobile;
    }

    public String getFullName() {
        return fullName;
    }

    public void setFullName(String fullName) {
        this.fullName = fullName;
    }

    public String getMobile() {
        return mobile;
    }

    public void setMobile(String mobile) {
        this.mobile = mobile;
    }
}
