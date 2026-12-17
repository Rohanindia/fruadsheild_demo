package com.fraudshield.backend.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.fraudshield.backend.dto.LoginRequest;
import com.fraudshield.backend.dto.LoginResponse;
import com.fraudshield.backend.dto.RegisterRequest;
import com.fraudshield.backend.dto.RegisterResponse;
import com.fraudshield.backend.entity.User;
import com.fraudshield.backend.exception.DuplicateEmailException;
import com.fraudshield.backend.exception.InvalidCredentialsException;
import com.fraudshield.backend.repository.UserRepository;
import com.fraudshield.backend.security.JwtService;
import java.time.Instant;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.password.PasswordEncoder;

@ExtendWith(MockitoExtension.class)
class AuthServiceTest {

    @Mock
    private UserRepository userRepository;

    @Mock
    private PasswordEncoder passwordEncoder;

    @Mock
    private JwtService jwtService;

    private AuthService authService;

    @BeforeEach
    void setUp() {
        authService = new AuthService(userRepository, passwordEncoder, jwtService);
    }

    @Test
    void registerHashesPasswordNormalizesEmailAndSavesUser() {
        RegisterRequest request = new RegisterRequest(
                "  Aarav Sharma ",
                "  Aarav.Sharma@Example.com ",
                " 9876543210 ",
                "StrongPassword123"
        );

        when(userRepository.existsByEmailIgnoreCase("aarav.sharma@example.com")).thenReturn(false);
        when(passwordEncoder.encode("StrongPassword123")).thenReturn("$2a$10$mockedBcryptHashValue");
        when(userRepository.save(any(User.class))).thenAnswer(invocation -> {
            User saved = invocation.getArgument(0);
            saved.setId(1001L);
            saved.setCreatedAt(Instant.parse("2026-12-12T13:30:00Z"));
            return saved;
        });

        RegisterResponse response = authService.register(request);

        ArgumentCaptor<User> captor = ArgumentCaptor.forClass(User.class);
        verify(userRepository).save(captor.capture());
        User persisted = captor.getValue();

        assertThat(persisted.getFullName()).isEqualTo("Aarav Sharma");
        assertThat(persisted.getEmail()).isEqualTo("aarav.sharma@example.com");
        assertThat(persisted.getMobile()).isEqualTo("9876543210");
        assertThat(persisted.getPasswordHash()).isEqualTo("$2a$10$mockedBcryptHashValue");
        assertThat(persisted.getPasswordHash()).isNotEqualTo("StrongPassword123");

        assertThat(response.getId()).isEqualTo("USR-1001");
        assertThat(response.getFullName()).isEqualTo("Aarav Sharma");
        assertThat(response.getEmail()).isEqualTo("aarav.sharma@example.com");
        assertThat(response.getMobile()).isEqualTo("9876543210");
        assertThat(response.getCreatedAt()).isEqualTo(Instant.parse("2026-12-12T13:30:00Z"));
    }

    @Test
    void registerThrowsDuplicateEmailExceptionWhenEmailAlreadyExists() {
        RegisterRequest request = new RegisterRequest(
                "Aarav Sharma",
                "AARAV@example.com",
                "+91 9876543210",
                "StrongPassword123"
        );

        when(userRepository.existsByEmailIgnoreCase("aarav@example.com")).thenReturn(true);

        assertThatThrownBy(() -> authService.register(request))
                .isInstanceOf(DuplicateEmailException.class)
                .hasMessage("An account with this email already exists");

        verify(passwordEncoder, never()).encode(any());
        verify(userRepository, never()).save(any());
    }

    @Test
    void loginReturnsJwtAndUserProfileWhenCredentialsMatch() {
        User existingUser = new User("Aarav Sharma", "aarav@example.com", "+91 9876543210", "$2a$10$hash");
        existingUser.setId(42L);

        when(userRepository.findByEmailIgnoreCase("aarav@example.com")).thenReturn(Optional.of(existingUser));
        when(passwordEncoder.matches("StrongPassword123", "$2a$10$hash")).thenReturn(true);
        when(jwtService.generateToken(42L, "aarav@example.com", "USER")).thenReturn("signed.jwt.token");
        when(jwtService.getExpirationSeconds()).thenReturn(3600L);

        LoginResponse response = authService.login(new LoginRequest("  AARAV@example.com ", "StrongPassword123"));

        assertThat(response.getAccessToken()).isEqualTo("signed.jwt.token");
        assertThat(response.getTokenType()).isEqualTo("Bearer");
        assertThat(response.getExpiresInSeconds()).isEqualTo(3600L);
        assertThat(response.getUser().getId()).isEqualTo("USR-42");
        assertThat(response.getUser().getFullName()).isEqualTo("Aarav Sharma");
        assertThat(response.getUser().getEmail()).isEqualTo("aarav@example.com");
    }

    @Test
    void loginRunsDummyHashCheckWhenEmailIsUnknownAndThrowsGenericError() {
        when(userRepository.findByEmailIgnoreCase("unknown@example.com")).thenReturn(Optional.empty());

        assertThatThrownBy(() -> authService.login(new LoginRequest("unknown@example.com", "AnyPassword123")))
                .isInstanceOf(InvalidCredentialsException.class)
                .hasMessage("Invalid email or password");

        // Verifies constant-time defense runs matches() against a dummy hash even on unknown emails.
        verify(passwordEncoder).matches(org.mockito.ArgumentMatchers.eq("AnyPassword123"), any(String.class));
        verify(jwtService, never()).generateToken(any(), any(), any());
    }

    @Test
    void loginThrowsSameGenericErrorWhenPasswordIsWrong() {
        User existingUser = new User("Aarav Sharma", "aarav@example.com", "+91 9876543210", "$2a$10$hash");
        existingUser.setId(42L);

        when(userRepository.findByEmailIgnoreCase("aarav@example.com")).thenReturn(Optional.of(existingUser));
        when(passwordEncoder.matches("WrongPass123", "$2a$10$hash")).thenReturn(false);

        assertThatThrownBy(() -> authService.login(new LoginRequest("aarav@example.com", "WrongPass123")))
                .isInstanceOf(InvalidCredentialsException.class)
                .hasMessage("Invalid email or password");

        verify(jwtService, never()).generateToken(any(), any(), any());
    }
}
