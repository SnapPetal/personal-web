---
type: data
title: Database Schema, Liquibase & Testing Infrastructure
description: Liquibase-owned PostgreSQL schema rules, immutability invariants, event publication registry, and Testcontainers integration test conventions.
tags: [database, liquibase, postgres, schema, migration, testcontainers, jpa]
---

# Database Schema, Liquibase & Testing Infrastructure

## Liquibase Invariants

- PostgreSQL schema is managed **exclusively by Liquibase** (`src/main/resources/db/changelog/db.changelog-master.xml` and numbered files in `src/main/resources/db/changelog/changes/`).
- Hibernate DDL is set to `none` (`spring.jpa.hibernate.ddl-auto=none`), and Spring AI JDBC session schema auto-init is disabled (`initialize-schema: never`).
- **CRITICAL:** Never modify or delete an existing merged changeset file—Liquibase validates checksums on startup and will fail deployment. Always add a new sequentially numbered changeset file (latest is `040-debtcrush-schema.xml`) and register it in `db.changelog-master.xml`.

## Key System Tables

- `event_publication` (migrations `019`, `026`) — Spring Modulith JPA event publication registry for guaranteed delivery (`@TransactionalEventListener`).
- `shedlock` (migration `006`) — distributed scheduler locking.
- `AI_SESSION`, `AI_SESSION_INDEX`, `AI_SESSION_EVENT` (migration `039`) — Spring AI 14-day session memory.
- `identity` schema (migrations `032`, `033`) — user magic-link authentication tables.
- `debtcrush` schema (migration `040`) — Debt Crush player progress (`player_progress`) and per-level best results (`level_results`).

## Local Dev & Test Infrastructure

- Local `dev` profile (`application-dev.yml`) auto-starts PostgreSQL via Spring Boot Docker Compose (`docker-compose.yml`, DB `dbmaster`, user `dbmasteruser`).
- Module integration tests use `@IntegrationTest` (`TestcontainersConfig` with `postgres:18.1` + `@ServiceConnection`, `application-test.yml` with Docker Compose disabled and dummy AWS credentials).

## Source Files

- `src/main/resources/db/changelog/db.changelog-master.xml`
- `src/main/resources/db/changelog/changes/`
- `docker-compose.yml`

