package com.fraudshield.backend.controller;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.startsWith;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fraudshield.backend.dto.LoginRequest;
import com.fraudshield.backend.dto.RegisterRequest;
import com.fraudshield.backend.entity.User;
import com.fraudshield.backend.repository.UserRepository;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.transaction.annotation.Transactional;

@SpringBootTest
@AutoConfigureMockMvc
@Transactional
class AuthAndHealthControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private PasswordEncoder passwordEncoder;

    @Test
    void healthEndpointReturnsUpWithoutAuthentication() throws Exception {
        mockMvc.perform(get("/api/health"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("UP"));
    }

    @Test
    void protectedEndpointRequiresAuthentication() throws Exception {
        mockMvc.perform(get("/api/transactions"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void registerCreatesUserReturns201WithoutPasswordAndStoresBcryptHash() throws Exception {
        RegisterRequest request = new RegisterRequest(
                "Aarav Sharma",
                "aarav.sharma@example.com",
                "+91 9876543210",
                "StrongPassword123"
        );

        mockMvc.perform(post("/api/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(startsWith("USR-")))
                .andExpect(jsonPath("$.fullName").value("Aarav Sharma"))
                .andExpect(jsonPath("$.email").value("aarav.sharma@example.com"))
                .andExpect(jsonPath("$.mobile").value("+91 9876543210"))
                .andExpect(jsonPath("$.createdAt").isNotEmpty())
                .andExpect(jsonPath("$.password").doesNotExist())
                .andExpect(jsonPath("$.passwordHash").doesNotExist());

        User saved = userRepository.findByEmailIgnoreCase("aarav.sharma@example.com").orElseThrow();
        assertThat(saved.getPasswordHash()).isNotEqualTo("StrongPassword123");
        assertThat(saved.getPasswordHash()).startsWith("$2");
        assertThat(passwordEncoder.matches("StrongPassword123", saved.getPasswordHash())).isTrue();
    }

    @Test
    void registerReturns409WhenEmailAlreadyExists() throws Exception {
        RegisterRequest first = new RegisterRequest(
                "Aarav Sharma",
                "duplicate@example.com",
                "9876543210",
                "StrongPassword123"
        );

        mockMvc.perform(post("/api/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(first)))
                .andExpect(status().isCreated());

        RegisterRequest second = new RegisterRequest(
                "Another Name",
                "DUPLICATE@example.com",
                "9123456780",
                "DifferentPass123"
        );

        mockMvc.perform(post("/api/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(second)))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.status").value(409))
                .andExpect(jsonPath("$.error").value("Conflict"))
                .andExpect(jsonPath("$.message").value("An account with this email already exists"))
                .andExpect(jsonPath("$.path").value("/api/auth/register"));
    }

    @Test
    void registerReturns400WithFieldErrorsWhenInputInvalid() throws Exception {
        RegisterRequest invalid = new RegisterRequest(
                "",
                "not-an-email",
                "12345",
                "short"
        );

        mockMvc.perform(post("/api/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(invalid)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.status").value(400))
                .andExpect(jsonPath("$.error").value("Bad Request"))
                .andExpect(jsonPath("$.message").value("Validation failed"))
                .andExpect(jsonPath("$.path").value("/api/auth/register"))
                .andExpect(jsonPath("$.fieldErrors.fullName").isNotEmpty())
                .andExpect(jsonPath("$.fieldErrors.email").isNotEmpty())
                .andExpect(jsonPath("$.fieldErrors.mobile").isNotEmpty())
                .andExpect(jsonPath("$.fieldErrors.password").isNotEmpty());
    }

    @Test
    void registerReturns400WhenJsonIsMalformed() throws Exception {
        mockMvc.perform(post("/api/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{ invalid json"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.status").value(400))
                .andExpect(jsonPath("$.message").value("Request body is missing or invalid JSON"));
    }

    @Test
    void loginReturns200WithJwtAndUserWithoutPasswordOrHash() throws Exception {
        registerTestUser("login.success@example.com", "StrongPassword123");

        LoginRequest loginRequest = new LoginRequest("LOGIN.success@example.com", "StrongPassword123");
        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(loginRequest)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.accessToken").isNotEmpty())
                .andExpect(jsonPath("$.tokenType").value("Bearer"))
                .andExpect(jsonPath("$.expiresInSeconds").value(3600))
                .andExpect(jsonPath("$.user.id").value(startsWith("USR-")))
                .andExpect(jsonPath("$.user.fullName").value("Aarav Sharma"))
                .andExpect(jsonPath("$.user.email").value("login.success@example.com"))
                .andExpect(jsonPath("$.user.mobile").value("+91 9876543210"))
                .andExpect(jsonPath("$.user.password").doesNotExist())
                .andExpect(jsonPath("$.user.passwordHash").doesNotExist());
    }

    @Test
    void loginReturnsIdentical401ErrorBodyForWrongPasswordAndUnknownEmail() throws Exception {
        registerTestUser("known.user@example.com", "StrongPassword123");

        MvcResult wrongPasswordResult = mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new LoginRequest("known.user@example.com", "WrongPassword999")
                        )))
                .andExpect(status().isUnauthorized())
                .andReturn();

        MvcResult unknownEmailResult = mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new LoginRequest("missing.user@example.com", "WrongPassword999")
                        )))
                .andExpect(status().isUnauthorized())
                .andReturn();

        JsonNode wrongPassJson = objectMapper.readTree(wrongPasswordResult.getResponse().getContentAsString());
        JsonNode unknownEmailJson = objectMapper.readTree(unknownEmailResult.getResponse().getContentAsString());

        assertThat(wrongPassJson.get("status").asInt()).isEqualTo(401);
        assertThat(wrongPassJson.get("error").asText()).isEqualTo("Unauthorized");
        assertThat(wrongPassJson.get("message").asText()).isEqualTo("Invalid email or password");
        assertThat(wrongPassJson.get("path").asText()).isEqualTo("/api/auth/login");

        assertThat(unknownEmailJson.get("status")).isEqualTo(wrongPassJson.get("status"));
        assertThat(unknownEmailJson.get("error")).isEqualTo(wrongPassJson.get("error"));
        assertThat(unknownEmailJson.get("message")).isEqualTo(wrongPassJson.get("message"));
        assertThat(unknownEmailJson.get("path")).isEqualTo(wrongPassJson.get("path"));
        assertThat(unknownEmailJson.get("fieldErrors")).isEqualTo(wrongPassJson.get("fieldErrors"));
    }

    @Test
    void usersMeRequiresValidTokenAndReturnsProfileWithValidJwt() throws Exception {
        mockMvc.perform(get("/api/users/me"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.status").value(401))
                .andExpect(jsonPath("$.error").value("Unauthorized"))
                .andExpect(jsonPath("$.path").value("/api/users/me"))
                .andExpect(jsonPath("$.message").isNotEmpty());

        mockMvc.perform(get("/api/users/me")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer invalid.jwt.token"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.status").value(401))
                .andExpect(jsonPath("$.error").value("Unauthorized"))
                .andExpect(jsonPath("$.path").value("/api/users/me"));

        String token = registerAndLogin("me.user@example.com", "StrongPassword123");

        mockMvc.perform(get("/api/users/me")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(startsWith("USR-")))
                .andExpect(jsonPath("$.fullName").value("Aarav Sharma"))
                .andExpect(jsonPath("$.email").value("me.user@example.com"))
                .andExpect(jsonPath("$.mobile").value("+91 9876543210"))
                .andExpect(jsonPath("$.passwordHash").doesNotExist());
    }

    @Test
    void logoutRequiresTokenAndReturns204WhenAuthenticated() throws Exception {
        mockMvc.perform(post("/api/auth/logout"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.status").value(401))
                .andExpect(jsonPath("$.path").value("/api/auth/logout"));

        String token = registerAndLogin("logout.user@example.com", "StrongPassword123");

        mockMvc.perform(post("/api/auth/logout")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isNoContent())
                .andExpect(content().string(""));
    }

    private void registerTestUser(String email, String password) throws Exception {
        RegisterRequest register = new RegisterRequest("Aarav Sharma", email, "+91 9876543210", password);
        mockMvc.perform(post("/api/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(register)))
                .andExpect(status().isCreated());
    }

    private String registerAndLogin(String email, String password) throws Exception {
        registerTestUser(email, password);
        MvcResult loginResult = mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new LoginRequest(email, password))))
                .andExpect(status().isOk())
                .andReturn();
        return objectMapper.readTree(loginResult.getResponse().getContentAsString())
                .get("accessToken")
                .asText();
    }
}
