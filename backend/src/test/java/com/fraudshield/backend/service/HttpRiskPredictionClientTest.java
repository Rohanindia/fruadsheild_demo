package com.fraudshield.backend.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.fraudshield.backend.dto.RiskAssessRequest;
import com.fraudshield.backend.entity.RiskLevel;
import com.fraudshield.backend.entity.TransactionType;
import com.fraudshield.backend.exception.PredictionServiceUnavailableException;
import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.atomic.AtomicReference;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

/**
 * Exercises {@link HttpRiskPredictionClient} against a tiny in-process HTTP server that
 * plays the role of the Python ML service.
 */
class HttpRiskPredictionClientTest {

    private HttpServer server;
    private final AtomicReference<String> lastRequestBody = new AtomicReference<>();
    private volatile int status = 200;
    private volatile String responseBody = "{}";
    private volatile long delayMs = 0;

    @BeforeEach
    void startServer() throws IOException {
        server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext("/predict", exchange -> {
            lastRequestBody.set(new String(exchange.getRequestBody().readAllBytes(), StandardCharsets.UTF_8));
            sleep(delayMs);
            byte[] bytes = responseBody.getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().add("Content-Type", "application/json");
            exchange.sendResponseHeaders(status, bytes.length);
            try (OutputStream os = exchange.getResponseBody()) {
                os.write(bytes);
            }
        });
        server.start();
    }

    @AfterEach
    void stopServer() {
        server.stop(0);
    }

    private HttpRiskPredictionClient client(int readTimeoutMs) {
        return new HttpRiskPredictionClient(
                "http://127.0.0.1:" + server.getAddress().getPort(), 1000, readTimeoutMs);
    }

    private static RiskAssessRequest request() {
        return new RiskAssessRequest(TransactionType.CASH_OUT, new BigDecimal("181.00"), 1, new BigDecimal("181.00"));
    }

    @Test
    void mapsSuccessfulPrediction() {
        responseBody = """
                {"level":"high","probability":0.999876,"explanation":"Scored as high risk.",
                 "indicators":["The amount equals the sender's entire balance before the transaction."],
                 "modelName":"paysim_hgb_v1","latencyMs":3.2}
                """;

        RiskPredictionResult result = client(2000).predict(request());

        assertThat(result.getLevel()).isEqualTo(RiskLevel.HIGH);
        assertThat(result.getRiskScore()).isEqualTo(0.999876);
        assertThat(result.getModelName()).isEqualTo("paysim_hgb_v1");
        assertThat(result.getIndicators()).hasSize(1);
        assertThat(lastRequestBody.get())
                .contains("\"type\":\"cashOut\"")
                .contains("\"hourOfDay\":1")
                .containsPattern("\"amount\":181(\\.0+)?[,}]")
                .containsPattern("\"senderBalanceBefore\":181(\\.0+)?[,}]");
    }

    @Test
    void serverErrorBecomesServiceUnavailable() {
        status = 500;
        responseBody = "{\"detail\":\"boom\"}";
        assertThatThrownBy(() -> client(2000).predict(request()))
                .isInstanceOf(PredictionServiceUnavailableException.class);
    }

    @Test
    void timeoutBecomesServiceUnavailable() {
        delayMs = 1500;
        responseBody = "{\"level\":\"low\",\"modelName\":\"m\"}";
        assertThatThrownBy(() -> client(300).predict(request()))
                .isInstanceOf(PredictionServiceUnavailableException.class);
    }

    @Test
    void unknownLevelBecomesServiceUnavailable() {
        responseBody = "{\"level\":\"critical\",\"modelName\":\"m\"}";
        assertThatThrownBy(() -> client(2000).predict(request()))
                .isInstanceOf(PredictionServiceUnavailableException.class);
    }

    @Test
    void unreachableServiceBecomesServiceUnavailable() throws IOException {
        int port;
        try (java.net.ServerSocket probe = new java.net.ServerSocket(0)) {
            port = probe.getLocalPort();   // closed again before the call, so nothing listens here
        }
        HttpRiskPredictionClient c = new HttpRiskPredictionClient("http://127.0.0.1:" + port, 300, 300);
        assertThatThrownBy(() -> c.predict(request()))
                .isInstanceOf(PredictionServiceUnavailableException.class);
    }

    private static void sleep(long ms) {
        if (ms <= 0) {
            return;
        }
        try {
            Thread.sleep(ms);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
    }
}
