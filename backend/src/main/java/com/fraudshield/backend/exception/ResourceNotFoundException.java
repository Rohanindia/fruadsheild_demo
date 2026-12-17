package com.fraudshield.backend.exception;

/**
 * Thrown when a requested entity (such as an authenticated user record) is not found.
 */
public class ResourceNotFoundException extends RuntimeException {

    public ResourceNotFoundException(String message) {
        super(message);
    }
}
