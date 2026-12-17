package com.fraudshield.backend.controller;

import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.startsWith;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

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

@SpringBootTest
@AutoConfigureMockMvc
@Transactional
class RiskAndTransactionControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Test
    void assessRequiresAuthentication() throws Exception {
        RiskAssessRequest request = new RiskAssessRequest(
                TransactionType.TRANSFER,
                new BigDecimal("35000.00"),
                23,
                new BigDecimal("40000.00")
        );

        mockMvc.perform(post("/api/risk/assess")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.status").value(401))
                .andExpect(jsonPath("$.path").value("/api/risk/assess"));
    }

    @Test
    void assessReturns400WithFieldErrorsWhenInputInvalid() throws Exception {
        String token = registerAndLogin("invalid.assess@example.com");

        RiskAssessRequest invalid = new RiskAssessRequest(
                null,
                new BigDecimal("0.00"),
                25,
                new BigDecimal("-10.00")
        );

        mockMvc.perform(post("/api/risk/assess")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(invalid)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.status").value(400))
                .andExpect(jsonPath("$.message").value("Validation failed"))
                .andExpect(jsonPath("$.fieldErrors.type").isNotEmpty())
                .andExpect(jsonPath("$.fieldErrors.amount").isNotEmpty())
                .andExpect(jsonPath("$.fieldErrors.hourOfDay").isNotEmpty())
                .andExpect(jsonPath("$.fieldErrors.senderBalanceBefore").isNotEmpty());
    }

    @Test
    void assessSavesTransactionAndAppearsNewestFirstInUserList() throws Exception {
        String token = registerAndLogin("list.owner@example.com");

        MvcResult firstAssess = mockMvc.perform(post("/api/risk/assess")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new RiskAssessRequest(
                                TransactionType.PAYMENT,
                                new BigDecimal("450.00"),
                                14,
                                new BigDecimal("5000.00")
                        ))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.level").value("low"))
                .andExpect(jsonPath("$.modelName").value("demo-stub"))
                .andExpect(jsonPath("$.evaluatedAt").isNotEmpty())
                .andExpect(jsonPath("$.transaction.id").value(startsWith("TXN-")))
                .andExpect(jsonPath("$.transaction.riskLevel").value("low"))
                .andExpect(jsonPath("$.transaction.reviewed").value(false))
                .andReturn();

        String firstId = objectMapper.readTree(firstAssess.getResponse().getContentAsString())
                .get("transaction").get("id").asText();

        MvcResult secondAssess = mockMvc.perform(post("/api/risk/assess")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new RiskAssessRequest(
                                TransactionType.TRANSFER,
                                new BigDecimal("35000.00"),
                                23,
                                new BigDecimal("40000.00")
                        ))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.level").value("high"))
                .andExpect(jsonPath("$.modelName").value("demo-stub"))
                .andReturn();

        String secondId = objectMapper.readTree(secondAssess.getResponse().getContentAsString())
                .get("transaction").get("id").asText();

        mockMvc.perform(get("/api/transactions")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.transactions", hasSize(2)))
                .andExpect(jsonPath("$.transactions[0].id").value(secondId))
                .andExpect(jsonPath("$.transactions[1].id").value(firstId));

        mockMvc.perform(get("/api/transactions")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                        .param("riskLevel", "high")
                        .param("search", "transfer"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.transactions", hasSize(1)))
                .andExpect(jsonPath("$.transactions[0].id").value(secondId));
    }

    @Test
    void secondUserGets404ForFirstUsersTransactionToPreventIdor() throws Exception {
        String userOneToken = registerAndLogin("owner.one@example.com");
        String userTwoToken = registerAndLogin("other.two@example.com");

        MvcResult created = mockMvc.perform(post("/api/risk/assess")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + userOneToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new RiskAssessRequest(
                                TransactionType.CASH_OUT,
                                new BigDecimal("28000.00"),
                                22,
                                new BigDecimal("30000.00")
                        ))))
                .andExpect(status().isOk())
                .andReturn();

        String txId = objectMapper.readTree(created.getResponse().getContentAsString())
                .get("transaction").get("id").asText();

        mockMvc.perform(get("/api/transactions")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + userTwoToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.transactions", hasSize(0)));

        mockMvc.perform(get("/api/transactions/" + txId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + userTwoToken))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.status").value(404))
                .andExpect(jsonPath("$.error").value("Not Found"))
                .andExpect(jsonPath("$.message").value("Transaction not found"));

        mockMvc.perform(patch("/api/transactions/" + txId + "/review")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + userTwoToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new UpdateReviewedRequest(true))))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.status").value(404))
                .andExpect(jsonPath("$.message").value("Transaction not found"));
    }

    @Test
    void ownerCanInspectDetailAndToggleReviewedStatusViaPatchAndPut() throws Exception {
        String token = registerAndLogin("review.owner@example.com");

        MvcResult created = mockMvc.perform(post("/api/risk/assess")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new RiskAssessRequest(
                                TransactionType.CASH_OUT,
                                new BigDecimal("6500.00"),
                                15,
                                new BigDecimal("30000.00")
                        ))))
                .andExpect(status().isOk())
                .andReturn();

        String txId = objectMapper.readTree(created.getResponse().getContentAsString())
                .get("transaction").get("id").asText();

        mockMvc.perform(get("/api/transactions/" + txId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(txId))
                .andExpect(jsonPath("$.riskLevel").value("medium"))
                .andExpect(jsonPath("$.modelName").value("demo-stub"))
                .andExpect(jsonPath("$.explanation").isNotEmpty())
                .andExpect(jsonPath("$.indicators").isArray());

        mockMvc.perform(patch("/api/transactions/" + txId + "/review")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new UpdateReviewedRequest(true))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(txId))
                .andExpect(jsonPath("$.reviewed").value(true));

        mockMvc.perform(put("/api/transactions/" + txId + "/review")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new UpdateReviewedRequest(false))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(txId))
                .andExpect(jsonPath("$.reviewed").value(false));
    }

    private String registerAndLogin(String email) throws Exception {
        RegisterRequest register = new RegisterRequest("Aarav Sharma", email, "+91 9876543210", "StrongPassword123");
        mockMvc.perform(post("/api/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(register)))
                .andExpect(status().isCreated());

        MvcResult loginResult = mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new LoginRequest(email, "StrongPassword123"))))
                .andExpect(status().isOk())
                .andReturn();

        return objectMapper.readTree(loginResult.getResponse().getContentAsString())
                .get("accessToken")
                .asText();
    }
}
