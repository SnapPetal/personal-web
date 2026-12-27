---
type: security
title: Security, Authentication & Shared Infrastructure
description: Magic-link user sessions, Cloudflare Access JWT admin authorization, protected routes, CORS, rate limiting, and shared Spring configuration.
tags: [security, auth, shared, user, cloudflare, cors, websocket, session]
---

# Security, Authentication & Shared Infrastructure

## Authentication & Access Control

- **Cognito is removed** and must not be reintroduced.
- **User identity (`user` module):** Shared magic-link session authentication (`identity` schema, migration `032`/`033`). Used by Landscape (`/landscape/plans/**`) and Trivia.
- **Booking administration (`/booking/admin/**`):** Restricted to the **Cloudflare Access** admin identity via JWT validation on Spring's resource server (`PERSONAL_CF_ACCESS_ISSUER`, `PERSONAL_CF_ACCESS_AUDIENCE`, `PERSONAL_CF_ACCESS_ADMIN_EMAIL`). Surfaced through the separate `cloudflare-os-personal` control plane; no password or magic link is used for booking admin.
- All other routes are public by default unless explicitly protected in `SecurityConfig`.

## Privacy & Session Memory Rules

- Spring AI JDBC session memory (`AI_SESSION`, `AI_SESSION_INDEX`, `AI_SESSION_EVENT`) expires after 14 days via ShedLock-protected `SessionMemoryCleanupService`.
- Text conversations MUST pass an explicit, authenticated user-scoped session ID (`SessionAdvisors.session("user:" + userId + ":...")`) derived from Spring Security—never trust a browser UUID as an authorization token, and never share sessions across users.
- Uploaded images and Budget Helper document attachments must **never** be persisted into Spring AI session memory.

## `shared` Module (`src/main/java/biz/thonbecker/personal/shared/`)

- Infrastructure configuration only (no business logic).
- `shared/api/`: `AllowedCorsOrigins`, `FixedWindowRateLimiter`, `ServerExceptionReportedEvent`.
- `shared/platform/configuration/`: `SecurityConfig`, `CacheConfig` (Caffeine 24h TTL), `AwsConfig`, `WebSocketConfig`, `StompBrokerSecurityInterceptor`, `AsyncConfig`, `RetryConfig`, `JpaConfig`, `ShedlockConfig`, `OpenSearchConfig`, `WebClientConfig`, `BuildInfoAdvice`, `SessionMemoryCleanupService`.

## Source Files

- `src/main/java/biz/thonbecker/personal/shared/platform/configuration/SecurityConfig.java`
- `src/main/java/biz/thonbecker/personal/shared/platform/configuration/StompBrokerSecurityInterceptor.java`
- `src/main/java/biz/thonbecker/personal/shared/platform/configuration/SessionMemoryCleanupService.java`
- `docs/manual-magic-link-test-plan.md`

