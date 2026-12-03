package biz.thonbecker.personal.user.platform.web;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import biz.thonbecker.personal.user.platform.MagicLinkAuthenticationService;
import java.time.Instant;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

class AuthenticationControllerSecurityTest {

    private MagicLinkAuthenticationService authenticationService;
    private MockMvc mockMvc;

    @BeforeEach
    void setUp() {
        authenticationService = mock(MagicLinkAuthenticationService.class);
        final var controller = new AuthenticationController(authenticationService, "https://app.thonbecker.biz/");
        mockMvc = MockMvcBuilders.standaloneSetup(controller).build();
    }

    @Test
    void ignoresSpoofedHostHeaderWhenBuildingMagicLinkBaseUrl() throws Exception {
        mockMvc.perform(post("/auth/request")
                        .param("email", "user@example.com")
                        .param("redirect", "/landscape")
                        .header("Host", "evil.example")
                        .header("X-Forwarded-Host", "evil.example"))
                .andExpect(status().is3xxRedirection());

        verify(authenticationService)
                .requestLoginLink("user@example.com", "https://app.thonbecker.biz", "127.0.0.1", "/landscape");
    }

    @Test
    void setsHttpOnlySecureSameSiteLaxSessionCookieOnConfirm() throws Exception {
        when(authenticationService.authenticate("valid-token"))
                .thenReturn(Optional.of(new MagicLinkAuthenticationService.Session(
                        "session-value", "user-1", Instant.now().plusSeconds(3600))));

        final var result = mockMvc.perform(get("/auth/confirm")
                        .param("token", "valid-token")
                        .param("redirect", "/budget")
                        .header("X-Forwarded-Proto", "https"))
                .andExpect(status().is3xxRedirection())
                .andExpect(header().string("Location", "/budget"))
                .andReturn();

        final var setCookie = result.getResponse().getHeader(HttpHeaders.SET_COOKIE);
        assertThat(setCookie)
                .contains("HttpOnly")
                .contains("Secure")
                .contains("SameSite=Lax")
                .contains("Path=/");
    }
}
