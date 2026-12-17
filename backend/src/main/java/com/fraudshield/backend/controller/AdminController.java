package com.fraudshield.backend.controller;

import com.fraudshield.backend.dto.UpdateReviewedRequest;
import com.fraudshield.backend.dto.admin.AdminDtos.AdminStatsResponse;
import com.fraudshield.backend.dto.admin.AdminDtos.AdminTransactionDto;
import com.fraudshield.backend.dto.admin.AdminDtos.AdminTransactionListResponse;
import com.fraudshield.backend.dto.admin.AdminDtos.AdminUserListResponse;
import com.fraudshield.backend.service.AdminService;
import jakarta.validation.Valid;
import java.util.Map;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestMethod;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * Administrator endpoints. Every route under {@code /api/admin} requires the ADMIN role
 * (enforced in {@code SecurityConfig}); other users receive 403.
 */
@RestController
@RequestMapping("/api/admin")
public class AdminController {

    private final AdminService adminService;

    public AdminController(AdminService adminService) {
        this.adminService = adminService;
    }

    @GetMapping("/stats")
    public ResponseEntity<AdminStatsResponse> stats() {
        return ResponseEntity.ok(adminService.stats());
    }

    @GetMapping("/transactions")
    public ResponseEntity<AdminTransactionListResponse> transactions(
            @RequestParam(required = false) String riskLevel,
            @RequestParam(required = false) Boolean reviewed,
            @RequestParam(required = false) String search
    ) {
        return ResponseEntity.ok(adminService.transactions(riskLevel, reviewed, search));
    }

    @RequestMapping(value = "/transactions/{id}/review", method = {RequestMethod.PATCH, RequestMethod.PUT})
    public ResponseEntity<AdminTransactionDto> setReviewed(
            @PathVariable String id,
            @Valid @RequestBody UpdateReviewedRequest request
    ) {
        return ResponseEntity.ok(adminService.setReviewed(id, request.getReviewed()));
    }

    @GetMapping("/users")
    public ResponseEntity<AdminUserListResponse> users() {
        return ResponseEntity.ok(adminService.users());
    }

    @GetMapping("/model")
    public ResponseEntity<Map<String, Object>> model() {
        return ResponseEntity.ok(adminService.modelInfo());
    }
}
