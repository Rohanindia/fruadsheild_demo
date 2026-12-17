package com.fraudshield.backend.exception;

/**
 * Thrown when the downstream risk prediction client (Python ML service or stub) fails or is unreachable.
 * Mapped to HTTP 503 Service Unavailable.
 */
public class PredictionServiceUnavailableException extends RuntimeException {

    public PredictionServiceUnavailableException(String message, Throwable cause) {
        super(message, cause);
    }
}
