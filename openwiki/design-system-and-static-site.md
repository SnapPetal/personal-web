---
type: architecture
title: Design System, Frontend Templates & Static Site
description: Ownership rules between design-system WebJar, Thymeleaf templates, static-site CloudFront assets, HTMX, Alpine.js, color scheme, and CSRF.
tags: [frontend, design-system, static-site, css, js, thymeleaf, htmx, alpine, header, theme]
---

# Design System, Frontend Templates & Static Site

## Two Surfaces: `design-system/` WebJar vs `static-site/`

- **`design-system/`** (`design-system/pom.xml`) builds a WebJar packaged into the Spring Boot app (`app.thonbecker.biz`, `booking.thonbecker.biz`). Key assets:
  - CSS: `design-system/src/main/resources/design-system.css` and `core/` (`tokens.css`, `base.css`, `components.css`, `readability.css`, `site-header.css`).
  - JS: `design-system/src/main/resources/js/` (`site-header.js`, `csrf-utils.js`, `htmx-extensions.js`, `table-sorter.js`).
- **`static-site/`** is published directly to CloudFront (`thonbecker.biz`) by `.github/workflows/deploy.yml` (`publish-static` job).
- **Critical assembly behavior in `.github/workflows/deploy.yml`:**
  - `design-system/src/main/resources/core/site-header.css` IS copied directly to `site/site-header.css` at deploy time.
  - JS files under `design-system/src/main/resources/js/` are **NOT** auto-copied to `site/` unless explicitly added to the `Assemble static site` step in `.github/workflows/deploy.yml`. Static-site-only scripts live in `static-site/` (`theme.js`, `joke-player.js`, `posthog.js`).
  - Shared icons/brand assets (`favicon.*`, `images/brand/*.svg`, `images/profile.png`, `site.webmanifest`, `opensearch.xml`) are copied from `src/main/resources/static/` into `site/` during deploy.

## Thymeleaf, HTMX, Alpine.js & Bootstrap 5

- **All static asset references in Thymeleaf templates MUST use `th:src="@{/js/...}"` or `th:href="@{/css/...}"`** (never plain `src`/`href`) so Spring Boot content-hash versioning busts caches.
- **Single interaction owner** (`docs/frontend-ui-architecture.md`):
  - Native HTML for simple links/selects/forms.
  - HTMX for server-rendered HTML fragment swaps (foosball, plant search).
  - Alpine.js (`Alpine.data()` inside `alpine:init`, loaded `defer` via WebJar) for local client state; use `[x-cloak]` and `x-if` for mutually exclusive states.
  - Bootstrap 5 CSS for layout; Bootstrap JS only for modals/tooltips.
- **Color scheme:** Pages follow OS/browser `prefers-color-scheme` via `<meta name="color-scheme" content="light dark">` and a render-blocking inline `<head>` script setting `data-bs-theme` (reapplied after HTMX swaps). There is **no theme toggle** and no stored theme preference. Dark-mode header titles stay white.
- **CSRF:** Cookie-based (`CookieCsrfTokenRepository` + eager `CsrfTokenRequestAttributeHandler`); `csrf-utils.js` reads meta tags with `XSRF-TOKEN` cookie fallback.

## Source Files

- `design-system/src/main/resources/core/site-header.css`
- `design-system/src/main/resources/js/site-header.js`
- `static-site/index.html`
- `static-site/theme.js`
- `docs/frontend-ui-architecture.md`
- `.github/workflows/deploy.yml`

