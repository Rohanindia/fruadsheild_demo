package com.fraudshield.backend.controller;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.fraudshield.backend.dto.LoginRequest;
import com.fraudshield.backend.dto.RegisterRequest;
import com.fraudshield.backend.dto.RiskAssessRequest;
import com.fraudshield.backend.entity.TransactionType;
import com.fraudshield.backend.repository.TransactionRepository;
import com.fraudshield.backend.service.RiskPredictionClient;
import java.math.BigDecimal;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.transaction.annotation.Transactional;

@SpringBootTest
@AutoConfigureMockMvc
@Transactional
class RiskPredictionFailureControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private TransactionRepository transactionRepository;

    @MockitoBean
    private RiskPredictionClient riskPredictionClient;

    @Test
    void assessReturns503AndDoesNotPersistWhenPredictionClientFails() throws Exception {
        RegisterRequest register = new RegisterRequest(
                "Aarav Sharma",
                "ml.down@example.com",
                "+91 9876543210",
                "StrongPassword123"
        );
        mockMvc.perform(post("/api/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(register)))
                .andExpect(status().isCreated());

        MvcResult loginResult = mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new LoginRequest("ml.down@example.com", "StrongPassword123")
                        )))
                .andExpect(status().isOk())
                .andReturn();

        String token = objectMapper.readTree(loginResult.getResponse().getContentAsString())
                .get("accessToken")
                .asText();

        long countBefore = transactionRepository.count();
        when(riskPredictionClient.predict(any(RiskAssessRequest.class)))
                .thenThrow(new RuntimeException("Simulated ML service timeout"));

        RiskAssessRequest request = new RiskAssessRequest(
                TransactionType.TRANSFER,
                new BigDecimal("25000.00"),
                23,
                new BigDecimal("40000.00")
        );

        mockMvc.perform(post("/api/risk/assess")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isServiceUnavailable())
                .andExpect(jsonPath("$.status").value(503))
                .andExpect(jsonPath("$.error").value("Service Unavailable"))
                .andExpect(jsonPath("$.message").value("Risk prediction service is currently unavailable"))
                .andExpect(jsonPath("$.path").value("/api/risk/assess"));

        assertThat(transactionRepository.count()).isEqualTo(countBefore);
    }
}
