---
type: architecture
title: Personal-Web Architecture Overview & Conventions
description: Spring Modulith modular monolith boundaries, cross-module event rules, Java 25 conventions, and verification commands for SnapPetal/personal-web.
tags: [architecture, modulith, java, conventions, spotless, overview]
---

# Personal-Web Architecture Overview & Conventions

## Spring Modulith Boundaries

- `personal-web` is a **Spring Modulith** modular monolith (`Java 25`, Spring Boot) where all modules under `src/main/java/biz/thonbecker/personal/` are **closed** (`@ApplicationModule`, no `Type.OPEN`).
- Internal package layout per module:
  - `api/` — `@NamedInterface("api")` exported domain events and value objects.
  - `domain/` — pure Java domain types (no JPA/persistence annotations).
  - `platform/` — services, JPA entities, repositories, controllers, and listeners.
- **No direct cross-module service calls.** Modules communicate exclusively via immutable domain events published through `ApplicationEventPublisher` and consumed via `allowedDependencies = {"<module> :: api"}`.
- Boundary compliance is enforced by `ModuleStructureTest` (`mvn test -Dtest=ModuleStructureTest`).
- Active modules: `analytics`, `booking`, `budget`, `calendar`, `content`, `debtcrush`, `foosball`, `landscape`, `notification`, `shared`, `skatetricks`, `tankgame`, `trivia`, `user`.

## Java & Repository Conventions

- Use `var` for local variables when the type is clear from context; declare non-reassigned locals and parameters `final`.
- Use `Objects.isNull()` and `Objects.nonNull()` instead of `== null` / `!= null`.
- Do not embed new helper, support, or utility classes inside other source files; create top-level classes in their own files.
- Always run `mvn spotless:apply` before committing. Spotless (`pom.xml`) enforces:
  - **Java**: Palantir Java Format
  - **JavaScript** (`src/main/resources/static/js/*.js`, `design-system/src/main/resources/js/*.js`): Prettier
  - **Markdown** (`**/*.md`): Flexmark
  - **POM**: SortPom (`scope,groupId,artifactId`)

## Testing & Verification

- Module integration tests use `@IntegrationTest` (`@ApplicationModuleTest(extraIncludes = "shared")` + `TestcontainersConfig` with `postgres:18.1` + `@ActiveProfiles("test")`).
- CI (`pr.yml`) runs GDScript lint, Godot 4.7.2 web export, `mvn -B -f design-system/pom.xml install -DskipTests`, and `mvn -B verify`.

## Source Files

- `pom.xml`
- `AGENTS.md`
- `docs/modulith.md`
- `src/main/java/biz/thonbecker/personal/`

