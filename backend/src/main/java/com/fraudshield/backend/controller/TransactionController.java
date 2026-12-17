package com.fraudshield.backend.controller;

import com.fraudshield.backend.dto.TransactionDetailResponse;
import com.fraudshield.backend.dto.TransactionDto;
import com.fraudshield.backend.dto.TransactionListResponse;
import com.fraudshield.backend.dto.UpdateReviewedRequest;
import com.fraudshield.backend.security.AuthenticatedUser;
import com.fraudshield.backend.service.TransactionService;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestMethod;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * Protected endpoints for listing, inspecting, and updating the authenticated user's transactions.
 */
@RestController
@RequestMapping("/api/transactions")
public class TransactionController {

    private final TransactionService transactionService;

    public TransactionController(TransactionService transactionService) {
        this.transactionService = transactionService;
    }

    @GetMapping
    public ResponseEntity<TransactionListResponse> list(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(required = false) String riskLevel,
            @RequestParam(required = false) String search
    ) {
        return ResponseEntity.ok(
                transactionService.listTransactions(currentUser.getId(), riskLevel, search)
        );
    }

    @GetMapping("/{id}")
    public ResponseEntity<TransactionDetailResponse> detail(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable String id
    ) {
        return ResponseEntity.ok(transactionService.getTransactionDetail(currentUser.getId(), id));
    }

    @RequestMapping(value = "/{id}/review", method = {RequestMethod.PATCH, RequestMethod.PUT})
    public ResponseEntity<TransactionDto> setReviewed(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable String id,
            @Valid @RequestBody UpdateReviewedRequest request
    ) {
        return ResponseEntity.ok(
                transactionService.updateReviewed(currentUser.getId(), id, request.getReviewed())
        );
    }
}
