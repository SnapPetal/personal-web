package biz.thonbecker.personal.user.platform;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import biz.thonbecker.personal.user.domain.User;
import biz.thonbecker.personal.user.domain.UserRole;
import biz.thonbecker.personal.user.platform.persistence.UserLoginTokenEntity;
import biz.thonbecker.personal.user.platform.persistence.UserLoginTokenRepository;
import biz.thonbecker.personal.user.platform.persistence.UserService;
import biz.thonbecker.personal.user.platform.persistence.UserSessionEntity;
import biz.thonbecker.personal.user.platform.persistence.UserSessionRepository;
import java.time.Instant;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.context.ApplicationEventPublisher;

class MagicLinkAuthenticationServiceTest {

    private UserLoginTokenRepository tokenRepository;
    private UserSessionRepository sessionRepository;
    private UserService userService;
    private ApplicationEventPublisher eventPublisher;
    private MagicLinkAuthenticationService service;

    @BeforeEach
    void setUp() {
        tokenRepository = mock(UserLoginTokenRepository.class);
        sessionRepository = mock(UserSessionRepository.class);
        userService = mock(UserService.class);
        eventPublisher = mock(ApplicationEventPublisher.class);
        service = new MagicLinkAuthenticationService(tokenRepository, sessionRepository, userService, eventPublisher);
    }

    @Test
    void doesNotIssueLoginTokenForDisabledUser() {
        final var disabledUser = new User(
                "user-1", "blocked@example.com", "blocked@example.com", UserRole.USER, false, Instant.now(), null);
        when(tokenRepository.countRecentRequests(anyString(), anyString(), any()))
                .thenReturn(0L);
        when(userService.findUserByEmail("blocked@example.com")).thenReturn(Optional.of(disabledUser));

        service.requestLoginLink("blocked@example.com", "https://app.thonbecker.biz", "127.0.0.1", "/skatetricks");

        verify(tokenRepository, never()).save(any());
    }

    @Test
    void rejectsAuthenticationAndSessionResolutionForDisabledUser() {
        final var disabledUser = new User(
                "user-1", "blocked@example.com", "blocked@example.com", UserRole.USER, false, Instant.now(), null);
        final var loginToken = new UserLoginTokenEntity();
        loginToken.setUserId("user-1");
        loginToken.setEmail("blocked@example.com");
        when(tokenRepository.findByTokenHashAndUsedAtIsNullAndExpiresAtAfter(anyString(), any()))
                .thenReturn(Optional.of(loginToken));
        when(userService.findUserById("user-1")).thenReturn(Optional.of(disabledUser));

        assertThat(service.authenticate("raw-token")).isEmpty();
        verify(sessionRepository, never()).save(any());

        final var session = new UserSessionEntity();
        session.setUserId("user-1");
        when(sessionRepository.findBySessionHashAndRevokedAtIsNullAndExpiresAtAfter(anyString(), any()))
                .thenReturn(Optional.of(session));

        assertThat(service.resolveUserId("session-token")).isEmpty();
    }
}
