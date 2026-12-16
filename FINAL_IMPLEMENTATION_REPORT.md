# Sahayak Implementation Report — Section 19

## Release status

**The committed implementation was deployed to production.** Code commit
`67652a1` is on `prod`; the auth, booking, catalogue, admin, Live Jobs, and
gateway containers were rebuilt from that commit's backend source and
restarted. The admin portal bundle was uploaded to the production S3 website
bucket `sahayak-admin-web-268489081807`.

The admin portal was subsequently updated in commit `1f08b75` to remove an
overly restrictive route allowlist that hid workspace pages behind a generic
"backend integration" message. The refreshed bundle is live in the same S3
website bucket; Categories and Customers were verified to render and load
production data. This routing fix does not add missing APIs: finance/refunds
and other unsupported modules remain incomplete, as listed below.

Production Flyway versions are admin 5, auth 6, booking 15, catalogue 13,
notifications 2, and Live Jobs 5. The pre-deployment duplicate checks for
pending payments and free-trial grants both returned zero. Private database
backups were created at
`/var/backups/sahayak/20261216T175907Z-67652a1`. The gateway health endpoint
returned `UP`, `/api/v1/app/config` returned HTTP 200 after service startup,
and the S3 admin website serves the new bundle. Raju is enabled and its API
key is configured as a production secret; a live Gemini response was not
verified.

This deployment does **not** mean every requirement is complete. The Admin
Dashboard still has unsupported modules/actions, Raju still lacks some
Section 8 actions, and live payment/device checks remain outstanding. A new
signed ad-free APK was built from app release commit `d8a4cbc` as version
1.0.7, build 8, targeting the deployed HTTPS API. It is available at
`sahayak/build/app/outputs/flutter-apk/app-release.apk` (SHA-256:
`8CE8363FA6A0081722031E844FBED5DA97040B9B223F0FC51A4BD9B118664C5A`).
It has not been published to the Play Store.

## Changes implemented in production commit `67652a1`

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
- Admin V4/V5, Catalogue V12/V13, Booking V15, and Live Jobs V5 were applied
  during this deployment. The remote repository still lacks `dev` and `QA`;
  this release was promoted directly to `prod` at the user's explicit
  direction. Future releases should restore the normal promotion flow.
- The previously published APK remains version 1.0.6 build 7. The new
  1.0.7+8 APK is signed and verified locally but has not been published to the
  Play Store.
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

These migrations and endpoints were applied and verified in production during
the deployment of `67652a1`.

## Verification completed

| Check | Result |
|---|---|
| Full backend Maven reactor | Passed: 108 tests |
| Flutter app tests | Passed: 54 (latest full suite) |
| Flutter app analysis | Passed: full app analysis; no issues |
| Live Jobs Flutter test | Passed: 1 |
| Live Jobs Flutter analysis | Passed: no issues |
| Raju/UI refinement tests | Included in app suite; passed |
| Admin TypeScript/Vite production build | Passed |
| `git diff --check` | Passed (only existing line-ending warnings) |
| Production `/actuator/health` | HTTP 200; response `UP` |
| Production `/api/v1/app/config` | HTTP 200 after container startup |
| Production database migrations | Verified at admin 5, auth 6, booking 15, catalogue 13, notifications 2, Live Jobs 5 |
| Admin S3 website | New index and hashed assets uploaded; website served the updated index |
| Admin route fix | Commit `1f08b75` deployed; Categories and Customers load production data |
| Production source | `prod` at code commit `67652a1` |
| Raju deployment configuration | Enabled and API key present; live Gemini response not verified |
| Previously published APK metadata | Version 1.0.6, build 7 |
| New release APK/signature | Version 1.0.7, build 8; signed and verified |
| APK SHA-256 | `8CE8363FA6A0081722031E844FBED5DA97040B9B223F0FC51A4BD9B118664C5A` |

## Required next steps before claiming completion

1. Finish backend-backed implementations for every admin dashboard module,
   including customer, financial/refund, technical telemetry, CRM, and policy
   APIs. Keep unsupported live operations unavailable rather than simulating
   success.
2. Complete the remaining Section 8 Raju actions with authenticated data,
   explicit confirmation for mutations, and tests; do not fabricate unavailable
   wallet, coupon, referral, or support data.
3. Run full tests/builds after any remaining implementation and review future
   migrations before applying them.
4. Verify live payment provider behavior, a real Gemini response, and Android
   device launch/OTP behavior.
5. Complete live OTP/payment/device checks, then publish the verified 1.0.7+8
   APK and its version metadata. Do not present the old APK as current.
