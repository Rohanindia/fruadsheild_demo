package com.fraudshield.backend.service;

import com.fraudshield.backend.dto.LoginRequest;
import com.fraudshield.backend.dto.LoginResponse;
import com.fraudshield.backend.dto.LoginUserDto;
import com.fraudshield.backend.dto.RegisterRequest;
import com.fraudshield.backend.dto.RegisterResponse;
import com.fraudshield.backend.dto.UpdateProfileRequest;
import com.fraudshield.backend.dto.UserProfileResponse;
import com.fraudshield.backend.entity.User;
import com.fraudshield.backend.exception.DuplicateEmailException;
import com.fraudshield.backend.exception.InvalidCredentialsException;
import com.fraudshield.backend.exception.ResourceNotFoundException;
import com.fraudshield.backend.repository.UserRepository;
import com.fraudshield.backend.security.JwtService;
import java.util.Arrays;
import java.util.Locale;
import java.util.Optional;
import java.util.Set;
import java.util.stream.Collectors;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Business logic for user registration, login, and authenticated profile lookup.
 */
@Service
public class AuthService {

    private static final String INVALID_CREDENTIALS_MESSAGE = "Invalid email or password";
    // Valid BCrypt hash used when an email is unknown so login response timing stays consistent.
    private static final String DUMMY_PASSWORD_HASH =
            "$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy";

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final Set<String> adminEmails;

    public AuthService(
            UserRepository userRepository,
            PasswordEncoder passwordEncoder,
            JwtService jwtService
    ) {
        this(userRepository, passwordEncoder, jwtService, "");
    }

    /**
     * @param adminEmailsCsv comma-separated emails (from {@code FRAUDSHIELD_ADMIN_EMAILS}) that are
     *                       registered with the {@code ADMIN} role; all other accounts get {@code USER}
     */
    @Autowired
    public AuthService(
            UserRepository userRepository,
            PasswordEncoder passwordEncoder,
            JwtService jwtService,
            @Value("${fraudshield.admin.emails:}") String adminEmailsCsv
    ) {
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.adminEmails = Arrays.stream(adminEmailsCsv == null ? new String[0] : adminEmailsCsv.split(","))
                .map(this::normalizeEmail)
                .filter(email -> !email.isEmpty())
                .collect(Collectors.toUnmodifiableSet());
    }

    /**
     * Registers a new user after checking for duplicate email and hashing the password.
     *
     * @param request validated registration payload
     * @return public user summary without password or hash
     */
    @Transactional
    public RegisterResponse register(RegisterRequest request) {
        String normalizedEmail = normalizeEmail(request.getEmail());
        if (userRepository.existsByEmailIgnoreCase(normalizedEmail)) {
            throw new DuplicateEmailException("An account with this email already exists");
        }

        String hashedPassword = passwordEncoder.encode(request.getPassword());
        User user = new User(
                request.getFullName().trim(),
                normalizedEmail,
                request.getMobile().trim(),
                hashedPassword
        );
        user.setRole(adminEmails.contains(normalizedEmail) ? User.ROLE_ADMIN : User.ROLE_USER);

        User saved = userRepository.save(user);
        return new RegisterResponse(
                formatUserId(saved.getId()),
                saved.getFullName(),
                saved.getEmail(),
                saved.getMobile(),
                saved.getCreatedAt()
        );
    }

    /**
     * Authenticates a user by email and password and issues a signed HS256 JWT.
     * Performs a dummy BCrypt check on unknown emails to reduce timing differences.
     */
    @Transactional(readOnly = true)
    public LoginResponse login(LoginRequest request) {
        String normalizedEmail = normalizeEmail(request.getEmail());
        Optional<User> maybeUser = userRepository.findByEmailIgnoreCase(normalizedEmail);

        if (maybeUser.isEmpty()) {
            passwordEncoder.matches(request.getPassword(), DUMMY_PASSWORD_HASH);
            throw new InvalidCredentialsException(INVALID_CREDENTIALS_MESSAGE);
        }

        User user = maybeUser.get();
        if (!passwordEncoder.matches(request.getPassword(), user.getPasswordHash())) {
            throw new InvalidCredentialsException(INVALID_CREDENTIALS_MESSAGE);
        }

        String role = roleOf(user);
        String accessToken = jwtService.generateToken(user.getId(), user.getEmail(), role);
        LoginUserDto userDto = new LoginUserDto(
                formatUserId(user.getId()),
                user.getFullName(),
                user.getEmail(),
                user.getMobile(),
                role
        );

        return new LoginResponse(
                accessToken,
                "Bearer",
                jwtService.getExpirationSeconds(),
                userDto
        );
    }

    /**
     * Loads the profile of the currently authenticated user.
     */
    @Transactional(readOnly = true)
    public UserProfileResponse getCurrentUserProfile(Long userId) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User account was not found"));

        return new UserProfileResponse(
                formatUserId(user.getId()),
                user.getFullName(),
                user.getEmail(),
                user.getMobile(),
                roleOf(user)
        );
    }

    /**
     * Updates the authenticated user's name and mobile number.
     */
    @Transactional
    public UserProfileResponse updateProfile(Long userId, UpdateProfileRequest request) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User account was not found"));
        user.setFullName(request.getFullName().trim());
        user.setMobile(request.getMobile().trim());
        User saved = userRepository.save(user);
        return new UserProfileResponse(
                formatUserId(saved.getId()),
                saved.getFullName(),
                saved.getEmail(),
                saved.getMobile(),
                roleOf(saved)
        );
    }

    private String roleOf(User user) {
        return User.ROLE_ADMIN.equals(user.getRole()) ? User.ROLE_ADMIN : User.ROLE_USER;
    }

    private String normalizeEmail(String email) {
        return email.trim().toLowerCase(Locale.ROOT);
    }

    private String formatUserId(Long numericId) {
        return "USR-" + numericId;
    }
}
