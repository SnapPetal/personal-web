---
type: domain
title: Booking, Google Calendar Sync & Email Notifications
description: Event-driven booking lifecycle, Google Calendar reconciliation invariants, Secrets Manager credentials, and AWS SES email delivery.
tags: [booking, calendar, notification, events, google-calendar, ses, shedlock]
---

# Booking, Google Calendar Sync & Email Notifications

## Event-Driven Contract

- **`booking`** publishes `BookingCreatedEvent` and `BookingCancelledEvent` (`booking.api`). Both are immutable records containing all data needed by consumers.
- **`calendar`** listens for booking events (`GoogleBookingListener`) and publishes `BookingCancellationRequestedEvent` (`calendar.api`) when a mapped Google Calendar event is deleted; `BookingCancellationListener` (`booking.platform`) handles cancellation.
- **`notification`** has zero public service API and depends only on exported `:: api` packages.
- Booking listeners use `@TransactionalEventListener` backed by Spring Modulith's `event_publication` table for guaranteed replay on failure.

## Calendar Sync Invariants (`calendar` module)

- Production uses **Google Calendar** (CalDAV is disabled); Google Calendar is disabled in `dev` and `test` profiles.
- Credentials come from AWS Secrets Manager in `us-east-1`: `personal-web/google-calendar-oauth-client` and `personal-web/google-calendar-authorization`.
- `GoogleBookingScheduler` reconciles future bookings every 5 minutes via `GoogleBookingSynchronizer`:
  - Locks booking rows during reconciliation so delayed events cannot reverse state.
  - Uses deterministic Google event IDs and stores a digest of the calendar ID.
  - Only mappings belonging to the current Google calendar may trigger booking cancellation when deleted.
  - Google API errors fail the operation and report to the server error tracker (`ServerExceptionReportedEvent`).

## Notification Delivery (`notification` module)

- Sends booking confirmation (with RFC `.ics` attachment via iCal4j in `America/Chicago` timezone) and cancellation emails via **AWS SES** (`SendRawEmail`).
- Disabled in `dev`/`test` via `notification.email.enabled=false`.
- Non-critical activity logging (`EventLoggingListener` for `foosball`, `trivia`, `user`) uses `@EventListener` + `@Async`.

## Source Files

- `src/main/java/biz/thonbecker/personal/booking/`
- `src/main/java/biz/thonbecker/personal/calendar/`
- `src/main/java/biz/thonbecker/personal/notification/`

