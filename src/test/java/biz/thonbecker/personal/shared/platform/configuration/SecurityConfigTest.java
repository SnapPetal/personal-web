package biz.thonbecker.personal.shared.platform.configuration;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.options;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import jakarta.servlet.Filter;
import java.util.List;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpHeaders;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.junit.jupiter.web.SpringJUnitWebConfig;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.context.WebApplicationContext;
import org.springframework.web.servlet.config.annotation.EnableWebMvc;

@SpringJUnitWebConfig(classes = SecurityConfigTest.TestAppConfig.class)
@TestPropertySource(
        properties = {
            "personal.admin.access.issuer=https://test.cloudflareaccess.com",
            "personal.admin.access.audience=test-audience",
            "personal.admin.access.email=admin@example.com"
        })
class SecurityConfigTest {

    @Autowired
    private WebApplicationContext context;

    @Autowired
    @Qualifier("springSecurityFilterChain")
    private Filter springSecurityFilterChain;

    private MockMvc mockMvc;

    @BeforeEach
    void setUp() {
        mockMvc = MockMvcBuilders.webAppContextSetup(context)
                .addFilters(springSecurityFilterChain)
                .build();
    }

    @Test
    void deniesUnmappedAndSensitiveEndpointsByDefault() throws Exception {
        mockMvc.perform(get("/api/users")).andExpect(status().isUnauthorized());
        mockMvc.perform(get("/userSessionEntities")).andExpect(status().isUnauthorized());
        mockMvc.perform(get("/actuator/modulith")).andExpect(status().isUnauthorized());
        mockMvc.perform(get("/booking/admin/api/snapshot")).andExpect(status().isUnauthorized());
        mockMvc.perform(post("/skatetricks/attempts/1/verify")).andExpect(status().isForbidden());
        mockMvc.perform(get("/skatetricks"))
                .andExpect(status().isFound())
                .andExpect(header().string(HttpHeaders.LOCATION, "/auth/login?redirect=%2Fskatetricks"));
        mockMvc.perform(get("/skatetricks-websocket/info")).andExpect(status().isUnauthorized());
        mockMvc.perform(get("/quiz-websocket/info")).andExpect(status().isUnauthorized());
    }

    @Test
    void permitsExplicitPublicHealthInfoAndApiRoutes() throws Exception {
        mockMvc.perform(get("/actuator/health")).andExpect(status().isOk());
        mockMvc.perform(get("/actuator/info")).andExpect(status().isOk());
        mockMvc.perform(get("/api/experience/count")).andExpect(status().isOk());
        mockMvc.perform(get("/opensearch.xml"))
                .andExpect(status().isOk())
                .andExpect(content().contentType(OpenSearchConfig.OPENSEARCH_DESCRIPTION_XML))
                .andExpect(content().string(org.hamcrest.Matchers.containsString("<ShortName>Thon Search</ShortName>")))
                .andExpect(content()
                        .string(org.hamcrest.Matchers.containsString(
                                "https://search.thonbecker.biz/search?q={searchTerms}")))
                .andExpect(content()
                        .string(org.hamcrest.Matchers.containsString(
                                "https://search.thonbecker.biz/autocompleter?q={searchTerms}")));
    }

    @Test
    void restrictsCorsToConfiguredOrigins() throws Exception {
        mockMvc.perform(options("/api/experience/count")
                        .header(HttpHeaders.ORIGIN, "https://thonbecker.biz")
                        .header(HttpHeaders.ACCESS_CONTROL_REQUEST_METHOD, "GET"))
                .andExpect(status().isOk())
                .andExpect(header().string(HttpHeaders.ACCESS_CONTROL_ALLOW_ORIGIN, "https://thonbecker.biz"));

        final var untrusted = mockMvc.perform(options("/api/experience/count")
                        .header(HttpHeaders.ORIGIN, "https://evil.example")
                        .header(HttpHeaders.ACCESS_CONTROL_REQUEST_METHOD, "GET"))
                .andExpect(status().isForbidden())
                .andReturn();
        assertThat(untrusted.getResponse().getHeader(HttpHeaders.ACCESS_CONTROL_ALLOW_ORIGIN))
                .isNull();
    }

    @Configuration
    @EnableWebMvc
    @EnableWebSecurity
    @Import({SecurityConfig.class, OpenSearchConfig.class})
    static class TestAppConfig {

        @Bean
        CorsOriginProperties corsOriginProperties() {
            final var properties = new CorsOriginProperties();
            properties.setAllowedOrigins(List.of(
                    "https://thonbecker.biz",
                    "https://www.thonbecker.biz",
                    "https://booking.thonbecker.biz",
                    "https://app.thonbecker.biz"));
            return properties;
        }

        @Bean
        StubEndpoints stubEndpoints() {
            return new StubEndpoints();
        }
    }

    @RestController
    static class StubEndpoints {

        @GetMapping("/actuator/health")
        String health() {
            return "ok";
        }

        @GetMapping("/actuator/info")
        String info() {
            return "info";
        }

        @GetMapping("/actuator/modulith")
        String modulith() {
            return "modulith";
        }

        @GetMapping("/api/experience/count")
        String experience() {
            return "10";
        }

        @GetMapping("/booking/admin/api/snapshot")
        String snapshot() {
            return "admin";
        }

        @PostMapping("/skatetricks/attempts/1/verify")
        String verify() {
            return "verified";
        }
    }
}
