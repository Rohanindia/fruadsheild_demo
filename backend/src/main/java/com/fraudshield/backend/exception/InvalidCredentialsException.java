package com.fraudshield.backend.exception;

/**
 * Thrown when login fails due to an unknown email or wrong password.
 * Both cases share one generic message to prevent user enumeration.
 */
public class InvalidCredentialsException extends RuntimeException {

    public InvalidCredentialsException(String message) {
        super(message);
    }
}
