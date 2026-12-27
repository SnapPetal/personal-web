---
type: operations
title: CI, Deployment & Domain Routing
description: GitHub Actions PR and production deploy pipelines, OIDC AWS role, S3/CloudFront static publish, Lightsail JAR release, and domain routing.
tags: [deploy, deployment, ci, github, workflows, cloudfront, lightsail, s3, domains]
---

# CI, Deployment & Domain Routing

## GitHub Actions Workflows

- **`.github/workflows/pr.yml`:** Runs on pull requests:
  1. `lint-godot` — Python 3.12 + `requirements-godot.txt` + `scripts/lint-godot.sh`.
  2. `export-godot` — `barichello/godot-ci:4.7.2` container running `scripts/validate-godot.sh` and Web exports (`tankgame-web` and `debtcrush-web` artifacts).
  3. `build` — Temurin **25**, downloads `tankgame-web` into `src/main/resources/static/tankgame` and `debtcrush-web` into `src/main/resources/static/debtcrush`, installs `design-system` WebJar (`mvn -B -f design-system/pom.xml install -DskipTests`), and runs `mvn -B verify` (includes tests + `spotless:check`).
- **`.github/workflows/deploy.yml`:** Runs on pushes to `main` using GitHub OIDC (`environment: production`, role `arn:aws:iam::664759038511:role/GitHubActionsPersonalWebProdDeploy`, managed in `SnapPetal/home-web` under `.infrastructure/lib/github-deploy-access/`):
  - `publish-static`: assembles `static-site/` + `design-system/src/main/resources/core/site-header.css` + brand/favicon/manifest/opensearch assets + `tankgame-web` + `debtcrush-web`, syncs with `--delete` to `s3://personal-site-thonbecker` (immutable 1y cache on `fonts/*.woff2`, 300s on rest), and invalidates CloudFront `EIGIJWMOZIYVW` (`/*`).
  - `release`: packages JAR via `mvn -B package` (does **not** skip tests) and uploads `personal-web.jar` + bare SHA-256 `personal-web.sha256` to `s3://personal-site-releases-thonbecker`. The Lightsail instance `personal-web` pulls and restarts via systemd timer.

## Domain Split & Runtime Version Check

- `thonbecker.biz` / `www.thonbecker.biz` — CloudFront static site (`personal-site-thonbecker`).
- `booking.thonbecker.biz` — public booking frontend.
- `app.thonbecker.biz` — Spring Boot origin, WebSockets, and Cloudflare Access-protected `/booking/admin/**`.
- `e.thonbecker.biz` — PostHog managed proxy (not deployed here).
- Verify deployed commit via `https://app.thonbecker.biz/actuator/info` (`git.commit.id.full` / `abbrev`, not `build.version`).

## Source Files

- `.github/workflows/pr.yml`
- `.github/workflows/deploy.yml`
- `docs/deploy.md`

