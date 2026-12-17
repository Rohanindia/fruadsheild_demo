package com.fraudshield.backend.controller;

import static org.hamcrest.Matchers.greaterThanOrEqualTo;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fraudshield.backend.dto.LoginRequest;
import com.fraudshield.backend.dto.RegisterRequest;
import com.fraudshield.backend.dto.RiskAssessRequest;
import com.fraudshield.backend.dto.UpdateReviewedRequest;
import com.fraudshield.backend.entity.TransactionType;
import java.math.BigDecimal;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.transaction.annotation.Transactional;

/**
 * {@code admin@example.com} is configured as an admin email in test application.properties.
 */
@SpringBootTest
@AutoConfigureMockMvc
@Transactional
class AdminControllerTest {

    private static final String ADMIN_EMAIL = "admin@example.com";

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Test
    void adminRoutesRequireAuthentication() throws Exception {
        mockMvc.perform(get("/api/admin/stats"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void regularUserGets403OnAdminRoutes() throws Exception {
        String token = registerAndLogin("regular.user@example.com");
        mockMvc.perform(get("/api/admin/stats").header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.status").value(403));
    }

    @Test
    void configuredAdminEmailLogsInWithAdminRole() throws Exception {
        MvcResult result = login(ADMIN_EMAIL, true);
        JsonNode body = objectMapper.readTree(result.getResponse().getContentAsString());
        org.assertj.core.api.Assertions.assertThat(body.get("user").get("role").asText()).isEqualTo("ADMIN");
    }

    @Test
    void adminSeesStatsTransactionsAndUsersAcrossAllAccounts() throws Exception {
        String userToken = registerAndLogin("someone@example.com");
        assess(userToken, TransactionType.TRANSFER, "35000.00", 23, "35000.00");   // stub: high
        assess(userToken, TransactionType.PAYMENT, "450.00", 10, "20000.00");      // stub: low

        String adminToken = registerAndLogin(ADMIN_EMAIL);

        mockMvc.perform(get("/api/admin/stats").header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalTransactions").value(greaterThanOrEqualTo(2)))
                .andExpect(jsonPath("$.highRisk").value(greaterThanOrEqualTo(1)))
                .andExpect(jsonPath("$.unreviewedHighRisk").value(greaterThanOrEqualTo(1)))
                .andExpect(jsonPath("$.byType.transfer").value(greaterThanOrEqualTo(1)))
                .andExpect(jsonPath("$.last7Days.length()").value(7));

        MvcResult list = mockMvc.perform(get("/api/admin/transactions")
                        .param("riskLevel", "high")
                        .param("reviewed", "false")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.transactions[0].riskLevel").value("high"))
                .andExpect(jsonPath("$.transactions[0].userEmail").value("someone@example.com"))
                .andReturn();

        String txId = objectMapper.readTree(list.getResponse().getContentAsString())
                .get("transactions").get(0).get("id").asText();

        mockMvc.perform(patch("/api/admin/transactions/" + txId + "/review")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new UpdateReviewedRequest(true))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.reviewed").value(true));

        mockMvc.perform(get("/api/admin/users").header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.users.length()").value(greaterThanOrEqualTo(2)));

        mockMvc.perform(get("/api/admin/model").header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.modelName").value("demo-stub"));
    }

    private void assess(String token, TransactionType type, String amount, int hour, String balance)
            throws Exception {
        RiskAssessRequest request = new RiskAssessRequest(type, new BigDecimal(amount), hour, new BigDecimal(balance));
        mockMvc.perform(post("/api/risk/assess")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isOk());
    }

    private String registerAndLogin(String email) throws Exception {
        MvcResult result = login(email, true);
        return objectMapper.readTree(result.getResponse().getContentAsString()).get("accessToken").asText();
    }

    private MvcResult login(String email, boolean registerFirst) throws Exception {
        if (registerFirst) {
            RegisterRequest register = new RegisterRequest("Test Person", email, "+91 9876543210", "StrongPassword123");
            mockMvc.perform(post("/api/auth/register")
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(objectMapper.writeValueAsString(register)))
                    .andExpect(status().isCreated());
        }
        return mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new LoginRequest(email, "StrongPassword123"))))
                .andExpect(status().isOk())
                .andReturn();
    }
}
