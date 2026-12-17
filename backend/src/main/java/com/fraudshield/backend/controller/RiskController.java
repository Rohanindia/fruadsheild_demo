package com.fraudshield.backend.controller;

import com.fraudshield.backend.dto.RiskAssessRequest;
import com.fraudshield.backend.dto.RiskAssessResponse;
import com.fraudshield.backend.security.AuthenticatedUser;
import com.fraudshield.backend.service.TransactionService;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * REST endpoint for assessing transaction risk and persisting the evaluated record.
 */
@RestController
@RequestMapping("/api/risk")
public class RiskController {

    private final TransactionService transactionService;

    public RiskController(TransactionService transactionService) {
        this.transactionService = transactionService;
    }

    @PostMapping("/assess")
    public ResponseEntity<RiskAssessResponse> assess(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody RiskAssessRequest request
    ) {
        return ResponseEntity.ok(transactionService.assessAndSave(currentUser.getId(), request));
    }
}
