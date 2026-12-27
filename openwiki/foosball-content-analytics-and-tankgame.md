---
type: domain
title: Foosball, Content, Analytics & TankGame (Godot)
description: Multi-tenant Foosball HTMX patterns, Content TTS/verse caching, decoupled PostHog analytics listener, and Godot 4.7 TankGame WebSocket integration.
tags: [foosball, content, analytics, posthog, tankgame, godot, gdscript, websocket]
---

# Foosball, Content, Analytics & TankGame

## `foosball`

- Tracks table-soccer games, tournaments, and ELO ratings with multi-tenant isolation (migrations `035`–`038`: tenant-local players and same-tenant game constraints).
- Reference implementation for UI ownership (`docs/frontend-ui-architecture.md`): native `<select>` for tenant switching, HTMX fragment swaps for player/game updates, Alpine limited to local form/modal state.
- Publishes `GameRecordedEvent` and `PlayerCreatedEvent` (`foosball.api`).

## `content`

- Self-contained module serving Bible verse (default translation **BSB**), Dad jokes (AWS Polly TTS + S3), and experience counter.
- Uses Caffeine 24-hour caching (`CacheConfig`) for verse and joke responses.
- Static homepage (`thonbecker.biz`) calls `https://app.thonbecker.biz` endpoints for live fragments and audio playback.

## `analytics` (`docs/analytics.md`)

- Strictly decoupled from feature modules: feature modules publish domain events via `ApplicationEventPublisher` and never import PostHog or analytics types.
- `PostHogEventListener` maps feature-owned events (Booking, Foosball, Landscape, SkateTricks, Trivia, User) asynchronously. Delivery is best-effort and disabled when PostHog is unconfigured.

## `tankgame` & `godot/tankgame/`

- Godot **4.7** (`4.7.2` in CI) HTML5 web client communicating with Spring Boot over a raw WebSocket endpoint (`/tankgame-ws`; static site connects to `wss://app.thonbecker.biz/tankgame-ws`).
- CI runs `scripts/lint-godot.sh`, `scripts/validate-godot.sh`, and exports Web builds for both `godot/tankgame/` and `godot/debtcrush/` to `static-site` and `src/main/resources/static/` inside the Spring JAR.

## `debtcrush` & `godot/debtcrush/`

- Godot **4.7** match-3 debt payoff puzzle game (6 levels, Snowball / Budget Bomb / Avalanche power-ups, Late Fee Ice / APR Padlock / Collection Crate blockers) using pre-rendered 3D Blender sprites (`art/debtcrush/tiles.blend` → `godot/debtcrush/assets/tiles/*.png`).
- Served publicly at `https://app.thonbecker.biz/debtcrush`; saves locally to `user://debtcrush_save.json` and syncs cloud progress to PostgreSQL (`debtcrush` schema, migration `040`) via `/api/debtcrush/progress` using the shared magic-link session cookie (`PERSONAL_SESSION`) and CSRF token (`XSRF-TOKEN`).

## Source Files

- `src/main/java/biz/thonbecker/personal/foosball/`
- `src/main/java/biz/thonbecker/personal/content/`
- `src/main/java/biz/thonbecker/personal/analytics/`
- `src/main/java/biz/thonbecker/personal/tankgame/`
- `src/main/java/biz/thonbecker/personal/debtcrush/`
- `godot/tankgame/`
- `godot/debtcrush/`
- `art/debtcrush/tiles.blend`
- `scripts/lint-godot.sh`
- `scripts/validate-godot.sh`
- `scripts/export-godot-debtcrush.sh`

