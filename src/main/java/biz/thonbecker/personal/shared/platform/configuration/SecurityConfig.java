package biz.thonbecker.personal.shared.platform.configuration;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Objects;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidatorResult;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtValidators;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationConverter;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.security.web.csrf.CookieCsrfTokenRepository;
import org.springframework.security.web.csrf.CsrfToken;
import org.springframework.security.web.csrf.CsrfTokenRequestAttributeHandler;
import org.springframework.security.web.util.matcher.OrRequestMatcher;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;
import org.springframework.web.filter.OncePerRequestFilter;

@Configuration
public class SecurityConfig {

    private final CorsOriginProperties corsOriginProperties;

    public SecurityConfig(final CorsOriginProperties corsOriginProperties) {
        this.corsOriginProperties = corsOriginProperties;
    }

    @Bean
    public SecurityFilterChain securityFilterChain(
            final HttpSecurity http, final List<OncePerRequestFilter> authenticationFilters) throws Exception {
        authenticationFilters.forEach(
                filter -> http.addFilterBefore(filter, UsernamePasswordAuthenticationFilter.class));
        http.authorizeHttpRequests(auth -> auth.requestMatchers(
                                "/landscape",
                                "/landscape/**",
                                "/trivia",
                                "/trivia/**",
                                "/budget",
                                "/budget/**",
                                "/skatetricks",
                                "/skatetricks/**",
                                "/skatetricks-websocket/**",
                                "/quiz-websocket/**",
                                "/api/debtcrush/**")
                        .authenticated()
                        .requestMatchers("/booking/admin/**")
                        .hasRole("ADMIN")
                        .requestMatchers("/actuator/health", "/actuator/health/readiness", "/actuator/info")
                        .permitAll()
                        .requestMatchers("/actuator/**")
                        .hasRole("ADMIN")
                        // Public pages, APIs, WebSockets, auth endpoints, and static assets
                        .requestMatchers(
                                "/",
                                "/auth/login",
                                "/auth/request",
                                "/auth/confirm",
                                "/auth/logout",
                                "/auth/me",
                                "/foosball",
                                "/foosball/**",
                                "/api/foosball/**",
                                "/api/tournaments/**",
                                "/api/bible/**",
                                "/api/joke",
                                "/api/experience/count",
                                "/tankgame",
                                "/tankgame/**",
                                "/tankgame-ws",
                                "/debtcrush",
                                "/debtcrush/**",
                                "/booking",
                                "/booking/started",
                                "/booking/types/**",
                                "/booking/api/availability",
                                "/booking/chat",
                                "/booking/book",
                                "/booking/confirmation/**",
                                "/css/**",
                                "/js/**",
                                "/fonts/**",
                                "/images/**",
                                "/webjars/**",
                                "/favicon.ico",
                                "/favicon.svg",
                                "/favicon-*.png",
                                "/apple-touch-icon.png",
                                "/android-chrome-*.png",
                                "/site.webmanifest",
                                "/opensearch.xml",
                                "/robots.txt",
                                "/sitemap.xml",
                                "/error")
                        .permitAll()
                        .anyRequest()
                        .denyAll())
                .oauth2ResourceServer(
                        oauth2 -> oauth2.jwt(jwt -> jwt.jwtAuthenticationConverter(jwtAuthenticationConverter())))
                .exceptionHandling(exceptionHandling -> exceptionHandling.defaultAuthenticationEntryPointFor(
                        (request, response, exception) -> {
                            final var uri = request.getRequestURI();
                            final var redirect = uri.startsWith("/trivia")
                                    ? "/trivia"
                                    : uri.startsWith("/budget")
                                            ? "/budget"
                                            : uri.startsWith("/skatetricks") ? "/skatetricks" : "/landscape";
                            response.sendRedirect(
                                    "/auth/login?redirect=" + URLEncoder.encode(redirect, StandardCharsets.UTF_8));
                        },
                        new OrRequestMatcher(
                                request -> request.getRequestURI().equals("/trivia"),
                                request -> request.getRequestURI().startsWith("/trivia/"),
                                request -> request.getRequestURI().equals("/budget"),
                                request -> request.getRequestURI().startsWith("/budget/"),
                                request -> request.getRequestURI().equals("/landscape"),
                                request -> request.getRequestURI().startsWith("/landscape/"),
                                request -> request.getRequestURI().equals("/skatetricks"),
                                request -> request.getRequestURI().startsWith("/skatetricks/"))))
                .cors(cors -> cors.configurationSource(corsConfigurationSource()))
                .csrf(csrf -> csrf.csrfTokenRepository(CookieCsrfTokenRepository.withHttpOnlyFalse())
                        .csrfTokenRequestHandler(new CsrfTokenRequestAttributeHandler())
                        .ignoringRequestMatchers(
                                "/skatetricks-websocket/**", "/quiz-websocket/**", "/booking/admin/api/**"))
                .addFilterAfter(new CsrfCookieFilter(), org.springframework.security.web.csrf.CsrfFilter.class);
        return http.build();
    }

    @Bean
    public JwtDecoder jwtDecoder(
            @Value("${personal.admin.access.issuer:https://invalid.cloudflareaccess.local}") final String issuer,
            @Value("${personal.admin.access.audience:}") final String audience) {
        final var decoder = NimbusJwtDecoder.withJwkSetUri(issuer.replaceAll("/$", "") + "/cdn-cgi/access/certs")
                .build();
        final OAuth2TokenValidator<Jwt> audienceValidator =
                token -> token.getAudience().contains(audience)
                        ? OAuth2TokenValidatorResult.success()
                        : OAuth2TokenValidatorResult.failure(new org.springframework.security.oauth2.core.OAuth2Error(
                                "invalid_token", "Invalid audience", null));
        decoder.setJwtValidator(
                new DelegatingOAuth2TokenValidator<>(JwtValidators.createDefaultWithIssuer(issuer), audienceValidator));
        return decoder;
    }

    private JwtAuthenticationConverter jwtAuthenticationConverter() {
        final var converter = new JwtAuthenticationConverter();
        converter.setJwtGrantedAuthoritiesConverter(jwt -> {
            final var email = jwt.getClaimAsString("email");
            final var adminEmail = environmentAdminEmail();
            return Objects.nonNull(email) && email.equalsIgnoreCase(adminEmail)
                    ? List.of(new SimpleGrantedAuthority("ROLE_ADMIN"))
                    : List.of();
        });
        return converter;
    }

    @Value("${personal.admin.access.email:}")
    private String adminEmail;

    private String environmentAdminEmail() {
        return adminEmail;
    }

    /**
     * Forces the CSRF token to be loaded on every request, ensuring the XSRF-TOKEN
     * cookie is always set. Required because Spring Security 6+ defers token loading,
     * so pages that read the token from cookies (booking, foosball) won't have it
     * unless something triggers the lazy load.
     */
    static class CsrfCookieFilter extends OncePerRequestFilter {
        @Override
        protected void doFilterInternal(
                final HttpServletRequest request, final HttpServletResponse response, final FilterChain filterChain)
                throws ServletException, IOException {
            final var csrfToken = (CsrfToken) request.getAttribute(CsrfToken.class.getName());
            if (Objects.nonNull(csrfToken)) {
                // Force the token to be loaded so the cookie is written
                csrfToken.getToken();
            }
            filterChain.doFilter(request, response);
        }
    }

    @Bean
    public CorsConfigurationSource corsConfigurationSource() {
        final var configuration = new CorsConfiguration();
        configuration.setAllowedOrigins(List.copyOf(corsOriginProperties.getAllowedOrigins()));
        configuration.setAllowedMethods(List.of("GET", "POST", "PUT", "DELETE", "PATCH", "OPTIONS"));
        configuration.setAllowedHeaders(List.of("*"));
        configuration.setAllowCredentials(true);
        configuration.setMaxAge(3600L);

        final var source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", configuration);
        return source;
    }
}
