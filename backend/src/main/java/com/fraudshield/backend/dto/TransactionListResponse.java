package com.fraudshield.backend.dto;

import java.util.Collections;
import java.util.List;

/**
 * Response wrapper for {@code GET /api/transactions}.
 */
public class TransactionListResponse {

    private final List<TransactionDto> transactions;

    public TransactionListResponse(List<TransactionDto> transactions) {
        this.transactions = transactions == null ? Collections.emptyList() : List.copyOf(transactions);
    }

    public List<TransactionDto> getTransactions() {
        return transactions;
    }
}
