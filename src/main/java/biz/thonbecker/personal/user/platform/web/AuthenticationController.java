package biz.thonbecker.personal.user.platform.web;

import biz.thonbecker.personal.user.platform.MagicLinkAuthenticationService;
import biz.thonbecker.personal.user.platform.UserSessionResolver;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.Objects;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpHeaders;
import org.springframework.http.ResponseCookie;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.CookieValue;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;

@Controller
@RequestMapping("/auth")
class AuthenticationController {

    private static final String SESSION_COOKIE = UserSessionResolver.SESSION_COOKIE_NAME;
    private static final String PUBLIC_HOME = "https://thonbecker.biz";

    private final MagicLinkAuthenticationService authenticationService;
    private final String authBaseUrl;

    AuthenticationController(
            final MagicLinkAuthenticationService authenticationService,
            @Value("${personal.auth.base-url:https://app.thonbecker.biz}") final String authBaseUrl) {
        this.authenticationService = authenticationService;
        this.authBaseUrl = authBaseUrl.replaceAll("/+$", "");
    }

    @GetMapping("/login")
    String login(@RequestParam(required = false) final String redirect, final Model model) {
        if (isUnknownRedirect(redirect)) {
            return "redirect:" + PUBLIC_HOME;
        }
        model.addAttribute("redirect", safeRedirect(redirect));
        model.addAttribute("loginDestinations", LoginDestinationRegistry.destinations());
        return "auth/login";
    }

    @PostMapping("/request")
    String requestLoginLink(
            @RequestParam("email") final String email,
            @RequestParam(required = false) final String redirect,
            final HttpServletRequest httpRequest) {
        final var safeRedirectPath = safeRedirect(redirect);
        if (Objects.isNull(safeRedirectPath)) {
            return isUnknownRedirect(redirect) ? "redirect:" + PUBLIC_HOME : "redirect:/auth/login";
        }
        try {
            authenticationService.requestLoginLink(email, authBaseUrl, httpRequest.getRemoteAddr(), safeRedirectPath);
            return "redirect:/auth/login?sent&redirect=" + safeRedirectPath;
        } catch (final IllegalArgumentException exception) {
            return "redirect:/auth/login?error&redirect=" + safeRedirectPath;
        }
    }

    @GetMapping("/confirm")
    ResponseEntity<Void> confirm(
            @RequestParam final String token,
            @RequestParam(required = false) final String redirect,
            final HttpServletRequest request,
            final HttpServletResponse response) {
        return authenticationService
                .authenticate(token)
                .map(session -> {
                    final var cookie = ResponseCookie.from(SESSION_COOKIE, session.token())
                            .httpOnly(true)
                            .secure(isSecureRequest(request))
                            .sameSite("Lax")
                            .path("/")
                            .maxAge(Duration.ofHours(24))
                            .build();
                    response.addHeader(HttpHeaders.SET_COOKIE, cookie.toString());
                    final var safeRedirectPath = safeRedirect(redirect);
                    return ResponseEntity.status(302)
                            .header(
                                    "Location",
                                    Objects.isNull(safeRedirectPath)
                                            ? (isUnknownRedirect(redirect) ? PUBLIC_HOME : "/auth/login")
                                            : safeRedirectPath)
                            .<Void>build();
                })
                .orElseGet(() -> ResponseEntity.status(302)
                        .header("Location", "/auth/login?invalid")
                        .build());
    }

    private String safeRedirect(final String redirect) {
        return LoginDestinationRegistry.findPath(redirect).orElse(null);
    }

    private boolean isUnknownRedirect(final String redirect) {
        return Objects.nonNull(redirect) && !redirect.isBlank() && Objects.isNull(safeRedirect(redirect));
    }

    private static boolean isSecureRequest(final HttpServletRequest request) {
        return request.isSecure() || "https".equalsIgnoreCase(request.getHeader("X-Forwarded-Proto"));
    }

    @PostMapping("/logout")
    ResponseEntity<Void> logout(
            @CookieValue(name = SESSION_COOKIE, required = false) final String sessionToken,
            @RequestParam(defaultValue = "/landscape") final String redirect,
            final HttpServletRequest request,
            final HttpServletResponse response) {
        authenticationService.logout(sessionToken);
        final var cookie = ResponseCookie.from(SESSION_COOKIE, "")
                .httpOnly(true)
                .secure(isSecureRequest(request))
                .sameSite("Lax")
                .path("/")
                .maxAge(Duration.ZERO)
                .build();
        response.addHeader(HttpHeaders.SET_COOKIE, cookie.toString());
        final var safeRedirectPath = safeRedirect(redirect);
        final var loginLocation = Objects.isNull(safeRedirectPath)
                ? (isUnknownRedirect(redirect) ? PUBLIC_HOME : "/auth/login")
                : "/auth/login?redirect=" + URLEncoder.encode(safeRedirectPath, StandardCharsets.UTF_8);
        return ResponseEntity.status(302).header("Location", loginLocation).build();
    }

    @GetMapping("/me")
    ResponseEntity<String> me(@CookieValue(name = SESSION_COOKIE, required = false) final String sessionToken) {
        return authenticationService
                .resolveUserId(sessionToken)
                .map(ResponseEntity::ok)
                .orElseGet(() -> ResponseEntity.status(401).build());
    }
}
