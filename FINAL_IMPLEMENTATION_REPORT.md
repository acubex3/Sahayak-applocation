# Sahayak Implementation Report — Section 19

## Release status

**This is not a completed release.** The current local feature branch is
`admin/live-backend-only` at `4743d9e`, with extensive uncommitted changes.
Production still points to `prod` at `80c5e54`; the local changes have not been
promoted or deployed. AWS CLI authentication and SSM access to the production
EC2 instance were verified, but no production mutation or deployment has been
performed. The existing public API health check and app-config endpoint
previously returned HTTP 200. The published APK metadata still reports version
1.0.6, build 7. No APK was built or published for the current local changes.

The worktree includes implementation for the requested Live Jobs, service
management, admin configuration, and Raju improvements, but the full Admin
Dashboard backend integration and all requirements are not complete. This
report replaces earlier release claims in this file; do not treat them as
evidence that the current feature branch was deployed.

## Changes implemented in the current worktree

- **Live Jobs:** Added the `Others` category, job duration choices, an expiry
  countdown, city-only public location display, and worker-only access to the
  poster's contact and full address after acceptance. Customers and Sahayaks
  can post, accept, cancel, and manage Live Jobs; earnings and billing remain
  Sahayak-only.
- **Authentication and profile:** The existing password login accepts either
  email or an Indian mobile number without changing its request JSON shape.
  Nominee details now have a separate Sahayak profile page backed by the
  existing profile API.
- **Sahayak access:** Added a separate three-booking-acceptance free trial for
  partners without an active grant. This does not replace the existing
  three-distinct-completed-clients commission waiver. The trial is created on
  first acceptance, including for existing partners, so rollout behavior
  should be reviewed before production migration.
- **Responsive sign-in:** Replaced the guest sign-in bottom sheet with a
  responsive full-page route to avoid overlapping the bottom navigation.
- **Responsive forms:** Legal links now navigate to the existing legal page.
  Working-hours block dates, booking review, rescheduling, and search filters
  use full-screen layouts instead of bottom sheets.
- **Admin notifications:** Added persisted broadcast history with recipient
  counts and `SENDING`/`SENT`/`FAILED` states, including partial-delivery
  outcomes. The portal reads and displays backend history.
- **Admin data accuracy:** Removed sample customer-growth figures and sample
  report exports. Reports now export actual dashboard totals only. Customer
  directories and detail summaries now combine auth account data with real
  booking/payment/ticket aggregates; staff notes are persisted in the existing
  admin activity audit table. Customer deactivation remains disabled until
  existing customer sessions can be revoked safely. Finance/refund,
  technical-error, CRM, and policy screens no longer claim mock data or actions
  as live; unsupported APIs are reported as unavailable.
- **Service management:** Added partner service/rate withdrawal and admin
  category creation/deactivation. Deactivation is soft so historical records
  remain intact.
- **Admin settings:** Added persisted support contacts, Android version limits,
  active cities, audit recording, and admin UI load/save behavior.
- **Raju:** Added avatar motion states (breathing/bobbing, blink, tilt, wave,
  speaking/listening/thinking/sleeping), wake-on-activity behavior, and focused
  regression tests. Household questions now use the AI endpoint with recent
  Raju-only chat context; local fallbacks cover additional existing service
  categories and appliance safety, and explicitly report when AI is
  unavailable. Existing navigation, authenticated account lookups, and booking
  review/confirmation routes remain in place. The three-step Sahayak signup
  flow now allows back navigation on later steps and returns to registration
  when leaving its first step.
- **Ads:** The Android app's AdMob SDK, metadata, initialization, and mobile
  ad placements were removed. Legacy backend/admin ad configuration remains
  for compatibility.

## Incomplete requirements and release risks

- Admin Dashboard integration is partial. Customer listing, read-only detail
  summaries, and audited staff notes are backed by real services, but customer
  deactivation is intentionally unavailable until existing access tokens can
  be revoked. Finance/refunds/commission, technical-error telemetry, CRM, and
  policy publishing still need real backend persistence/data sources.
  Notification broadcast history is persisted, but delivery-provider
  confirmation is unavailable. Reports are limited to current dashboard
  aggregates; time-series and financial reports remain unimplemented.
- Raju does not yet implement every Section 8 action or a bespoke articulated
  avatar. Live model responses and all supported user actions have not been
  verified end-to-end.
- New Admin V4/V5, Catalogue V12/V13, Booking V15, and Live Jobs V5 migrations
  are local and have not been applied to production.
- Production's `prod` branch is behind this feature branch. Promotion,
  migration readiness, service configuration, and production API compatibility
  must be verified before publishing the new client.
- The remote repository does not currently have `dev` or `QA` branches. The
  documented feature → `dev` → `QA` → `prod` promotion path cannot be followed
  until the authorized promotion flow is established; do not deploy the dirty
  feature branch directly.
- The prior signed APK and S3 metadata are still version 1.0.6 build 7 and
  predate these changes. They must not be presented as the requested updated
  release.
- Real Android device launch/OTP testing, live Gemini behavior, and payment
  provider verification remain external checks.

## Database/API changes in this worktree

- Admin V4 adds persistent general settings.
- Catalogue V12 permits withdrawn partner-rate proposals; V13 persists admin
  category metadata.
- Booking V15 adds persisted usage for the separate free booking-acceptance
  trial.
- Live Jobs V5 adds the `Others` category and a client-contact snapshot used
  for accepted-worker access. Live Jobs access also allows both customer and
  Sahayak roles to create and accept jobs.
- Admin category/settings endpoints and catalogue internal category operations
  were extended for the dashboard. Auth login now resolves either email or a
  normalized mobile identifier while retaining the existing request property.
- Admin customer endpoints now expose non-erased customer profiles and verified
  mobile status from auth-service, plus real booking/payment/ticket aggregates
  from booking-service. Customer notes are stored as scoped admin-activity
  audit records; this addition requires no new database migration.

These migrations and endpoints are **not confirmed deployed**.

## Verification completed

| Check | Result |
|---|---|
| Backend tests after customer integration | Passed: 78 tests across common, auth, booking, and admin modules |
| Full backend Maven reactor | Previously passed: 101 tests, before the latest customer integration |
| Flutter app tests | Passed: 54 (latest full suite) |
| Flutter app analysis | Passed: targeted Raju, signup, and UI test analysis; no issues |
| Live Jobs Flutter test | Passed: 1 |
| Live Jobs Flutter analysis | Passed: no issues |
| Raju/UI refinement tests | Included in app suite; passed |
| Admin TypeScript/Vite production build | Passed after customer integration |
| `git diff --check` | Passed after customer integration (only existing line-ending warnings) |
| Existing production `/actuator/health` | HTTP 200 |
| Existing production `/api/v1/app/config` | HTTP 200 |
| Published APK metadata | Still version 1.0.6, build 7 |
| New release APK/signature | Not built: compatible backend changes remain undeployed |
| Current feature branch deployment | Not performed |

## Required next steps before claiming completion

1. Finish backend-backed implementations for every admin dashboard module,
   including customer, financial/refund, technical telemetry, CRM, and policy
   APIs. Keep unsupported live operations unavailable rather than simulating
   success.
2. Complete the remaining Section 8 Raju actions with authenticated data,
   explicit confirmation for mutations, and tests; do not fabricate unavailable
   wallet, coupon, referral, or support data.
3. Run full tests/builds after those changes and review all new migrations.
4. Promote through the documented branch process, apply migrations only after
   readiness checks, and verify service health and API compatibility in AWS.
5. Build a fresh signed ad-free APK only after backend compatibility is
   confirmed; verify package, version, signature, and launch behavior.
6. Publish the verified APK and version metadata, then replace this report's
   release-status section with the actual deployment and validation evidence.
