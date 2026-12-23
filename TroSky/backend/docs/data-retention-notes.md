# Data retention notes

Scope: what this backend stores, for how long, and what already enforces
that — not a substitute for the legal/regulatory review
`production-readiness-checklist.md` flags as still owed (Ghana's Data
Protection Act, 2012 (Act 843), most directly). This is the technical
inventory that review would start from.

## Backup and restore

A managed Postgres provider (e.g. Supabase, RDS, Cloud SQL) is the assumed
deployment target — point-in-time recovery (PITR) via the provider is the
primary backup mechanism. For a self-hosted Postgres, `pg_dump` logical
backups are the documented fallback:

```bash
pg_dump --format=custom --file=trosky-$(date +%F).dump "$DATABASE_URL_SYNC"
# restore:
pg_restore --clean --if-exists --dbname="$DATABASE_URL_SYNC" trosky-2026-08-12.dump
```

Redis holds no data that isn't reconstructable from Postgres (see
`app.repositories.booking_repository`'s module docstring and every
subsequent phase's restatement of the same principle) — a lost Redis
instance degrades performance, never correctness, and needs no backup.

Object storage (driver/vehicle documents) should use the storage
provider's own versioning/replication (e.g. S3 versioning + cross-region
replication) rather than an application-level backup — out of scope for
this backend to implement directly.

## Retention by table (or table group)

| Data | Retention | Enforced by |
|---|---|---|
| Raw GPS pings (`trip_locations`) | `GPS_RAW_RETENTION_DAYS` (default 30) | `app.workers.tasks.tracking.purge_old_trip_locations`, a daily Celery beat task (Phase 8) |
| Live GPS state (Redis) | `GPS_STALE_THRESHOLD_SECONDS × 20` as a TTL safety net | `TrackingService._cache_location` (Phase 8) |
| Seat holds (`seat_reservations` in `held` status) | `SEAT_RESERVATION_HOLD_SECONDS` (default 600s) before the sweep releases them | `app.workers.tasks.bookings.expire_stale_bookings`, a 30-second Celery beat task (Phase 5) |
| OTP challenges | `OTP_EXPIRATION_SECONDS` (default 300s) | Checked at verification time; expired rows are not proactively purged (small table, low volume — a future retention sweep is a reasonable addition, not yet built) |
| Two-step sign-in (`user_totp`: the authenticator app's secret, encrypted with a key derived from `SECRET_KEY`; `mfa_recovery_codes`: hashes only; `mfa_challenges`: hashed one-use sign-in tokens) | Until switched off or reset by an admin, and **deleted on account deletion**. Used recovery codes stay marked used until new ones replace them; challenges expire after `MFA_CHALLENGE_TTL_SECONDS` (300 s) and are not purged (small table) | `MfaService.disable` / `reset_for`; `AccountClosure.forget_saved_details`. The secret is never copied to the audit log |
| Refresh token rows / sessions | Until explicit logout, expiry (`REFRESH_TOKEN_TTL_SECONDS`), or reuse-detected revocation | `app.services.auth_service`, `app.repositories.session_repository` (Phase 2) |
| User accounts | Soft-deleted (`deleted_at` set, `is_active=False`) on account deletion — never hard-deleted. The phone number and email stay on the row but are free for a new sign-up (unique only among accounts not deleted) | `UserRepository.soft_delete` (Phase 2); `app.workers.tasks.accounts.erase_deleted_accounts`: the name, number, email, birth date and gender are erased `ACCOUNT_ERASE_AFTER_DAYS` after the deletion when that is set (**unset by default: the period is the owner's and the legal review's decision**). The row stays, for the trips and payments that point at it. A driver's licence number and papers aren't erased yet |
| Emergency contacts, saved mobile money numbers, favourite journeys | **Deleted on account deletion** | `AccountClosure.forget_saved_details` |
| Profile photo (object storage, `avatars/`) | Until replaced, or within the hour after account deletion | `app.workers.tasks.accounts.erase_deleted_accounts`, an hourly Celery beat task |
| Favourite places (`favourite_places`: home, work and other saved points) | Until the user removes them, and **deleted on account deletion** (where someone lives and works is not kept once they leave) | `AccountClosure.forget_saved_details` |
| Ghana Card photos (object storage, `identity/`) | **Rejected: deleted at once.** Approved: kept until the account is deleted, then deleted within the hour. Whether an approved card's photos need keeping at all is a question for the legal review | `GhanaCardService.review`; `app.workers.tasks.identity.purge_ghana_card_photos`, an hourly Celery beat task, retries what storage refused and clears deleted accounts |
| Ghana Card requests (`ghana_card_verifications`: card number, decision, reason) and the verified number on `user_profiles` | Until the account is deleted: the number is cleared at once, the requests within the hour. Card numbers are never copied to the audit log | `UserService.delete_account`, the same hourly task |
| Booking/payment/ticket/rating/complaint/incident history | Retained indefinitely — this is the financial and safety audit trail the platform is built around | No purge job exists or is planned; these are the records a regulator or a dispute would need |
| Notification inbox (`notifications`) | Retained indefinitely | No purge job yet — a reasonable future addition (e.g. 12-month rolling purge of read, non-safety-category notifications) once real usage volume is known |
| Website enquiries (`website_enquiries`: name, phone, email and message from the public website's forms, with the time the person consented) | **Closed enquiries are deleted `WEBSITE_ENQUIRY_RETENTION_MONTHS` (12) months after they were last handled.** New and in-progress ones are kept. No IP address is stored | `app.workers.tasks.website.delete_old_enquiries`, a daily Celery beat task |
| Payment webhook audit log (`payment_webhook_events`) | Retained indefinitely | Deliberate — this is the replay-protection and dispute-resolution record for real money movement |

## Soft-delete vs. hard-delete

Every domain table in this codebase that represents a person or an
account (`users`, `emergency_contacts`) uses `SoftDeleteMixin`
(`deleted_at`) rather than a hard `DELETE` — consistent with the base
model's own documented convention (`app/models/base.py`): "Hard deletes
are avoided for auditable domain data." Financial and safety tables
(`payments`, `bookings`, `incidents`, `sos_alerts`, ...) have no delete
path at all, soft or hard — they're append/status-transition-only.

## What is *not* yet built

- Deleting an account for someone who can't sign in. A request from the
  website arrives as an `account_deletion` enquiry (`POST /enquiries`), which
  the team acts on by hand after checking the account is the person's. A
  self-service flow with a code sent to the account (G75) is not built yet.
- An automated data-subject-erasure flow (a user requesting full erasure
  under Act 843, beyond the existing soft-delete-on-account-deletion) —
  today this would be a manual DBA action informed by this document, not
  a self-service API endpoint.
- A retention/purge job for OTP challenges and read notifications (both
  low-risk, low-volume tables where the absence of a sweep is a
  reasonable MVP simplification, not an oversight — flagged here so it
  isn't a silent one).
- Encryption at rest is delegated entirely to the managed Postgres/S3
  provider's own at-rest encryption (both Supabase and AWS RDS/S3 encrypt
  by default) — this codebase does not implement application-level
  field encryption for any column, including PII (phone numbers, Ghana
  Card numbers). Worth an explicit decision (not a default) once the
  legal review above happens.
- A purge job for `trip_calls` (who called whom about which booking, and
  when; never the sound, which isn't recorded). Kept for complaints and
  safety reports; how long is a decision for the owner.
