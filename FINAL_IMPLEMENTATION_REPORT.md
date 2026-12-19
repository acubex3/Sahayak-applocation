# Sahayak Implementation Report — Section 19

## Release status

**The production backend is live.** The baseline release `67652a1` remains
deployed; incremental backend commit `65eb610` is also pushed to `prod` and
deployed. Booking, Live Jobs, and the API gateway were rebuilt from that
commit and restarted. Live Jobs migration V6 is applied. The production admin
portal bundle is hosted in S3 and CloudFront.

The admin portal was subsequently updated in commit `1f08b75` to remove an
overly restrictive route allowlist that hid workspace pages behind a generic
"backend integration" message. The refreshed bundle is live in the same S3
website bucket; Categories and Customers were verified to render and load
production data. The latest Admin bundle, built with the HTTPS API URL, is
also uploaded to the same S3 bucket and its CloudFront cache invalidation is
complete. This routing fix does not add missing APIs: finance/refunds and
other unsupported modules remain incomplete, as listed below.

Production Flyway versions are admin 5, auth 6, booking 15, catalogue 13,
notifications 2, and Live Jobs 6. The pre-deployment duplicate checks for
pending payments and free-trial grants both returned zero. Private database
backups include
`/var/backups/sahayak/20261216T175907Z-67652a1` and the verified pre-V6 dump
`/var/backups/sahayak/20261219T2310-65eb610-livejobs.dump`. After the latest
rollout, gateway health, `/api/v1/app/config`, `/api/v1/categories`, and the
Live Work category endpoint returned HTTP 200; the category endpoint returned
23 categories with “Other” last. Admin-origin CORS preflight also returned
HTTP 200. Raju is enabled and its API key is configured as a production
secret; a live Gemini response was not verified.

This deployment does **not** mean every requirement is complete. The Admin
Dashboard still has unsupported modules/actions and Raju still lacks some
Section 8 actions. The Admin frontend from the current worktree was uploaded
for the HTTPS custom-domain setup; its source remains uncommitted. Backend
commit `65eb610` is deployed, but the remaining backend/mobile changes in the
worktree are not all part of that release. A reported APK
connectivity issue exposed that `APP_ENV` defaulted to development, so a plain
release build could target `localhost`. Release builds now default to
production, while debug builds remain on development. The latest signed APK
is version 1.0.9, build 10, targeting `arm64-v8a` only (25,788,667 bytes). It
is available at `sahayak/build/app/outputs/flutter-apk/app-release.apk`
(SHA-256:
`04029E46800EE8ACB1FCC73652022D5CE88BA1C928904FDA84B8BEB8B48F90FF`).
The APK signature, package/version metadata, ABI, and production API endpoint
were verified locally. It has not been published to the Play Store.

Live Work migration V6 is additive and has been applied to production with
commit `65eb610`; the Android APK is separately built and has not been
published to the Play Store.

### Current worktree update

- **Live Work terminology and categories:** Backend commit `65eb610` now
  serves the additional predefined categories, validates and stores the
  optional “Other” custom category, returns it for display, and maps legacy
  notification wording. The additive V6 migration is applied. The updated
  mobile posting UI is in the local APK, not yet published to the Play Store.
- **Mobile reliability and UX:** Updated posting success navigation, loading
  states, safe-area handling, search close behavior, address summaries,
  ratings, registration/OTP loading, support status refresh, and camera/gallery
  permission handling. Raju response timeout/fallback/context behavior was
  also improved.
- **Production Razorpay configuration:** The live key pair was entered through
  Admin Settings, but the browser accessibility snapshot exposed the secret
  in tool output. Payments were immediately disabled as a precaution. The
  public runtime endpoint was verified to report payments disabled, Online
  mode, Razorpay, and Test Mode off; it does not include the secret. Rotate
  the Razorpay secret before re-enabling payments. A replacement was not
  saved because the authenticated form did not contain both replacement values
  when checked. No checkout or charge was initiated.
- **Admin custom domain:** CloudFront distribution `E1XFBPQK0GMQJJ`
  (`d1u1pjyhmo2bti.cloudfront.net`) is deployed with the alias
  `admin.sahayakservice.com`, the issued ACM certificate, HTTPS redirect, and
  SPA fallback. The HTTPS-configured Admin bundle is uploaded to S3 and the
  CloudFront invalidation is complete. Direct CloudFront requests using the
  custom host returned HTTP 200 for `/` and `/login`; the bundle contains the
  HTTPS API URL, and the production API CORS preflight returns HTTP 200 with
  the expected `Access-Control-Allow-Origin`. The DNS-only Cloudflare CNAME
  (`admin` → `d1u1pjyhmo2bti.cloudfront.net`) now resolves on both
  authoritative nameservers and public resolvers. The custom hostname was
  opened successfully at `/login`.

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
- The prior full backend reactor run recorded the baseline release. The
  incremental backend patch passed focused booking/Live Work/gateway reactor
  tests (64 tests total) and is deployed as `65eb610`; the full backend
  reactor was not rerun for this patch.
- Admin V4/V5, Catalogue V12/V13, Booking V15, and Live Jobs V5 were applied
  during the baseline deployment. Live Jobs V6 was applied in deployment
  `65eb610`. The remote repository still lacks `dev` and `QA`;
  this release was promoted directly to `prod` at the user's explicit
  direction. Future releases should restore the normal promotion flow.
- The previously published APK remains version 1.0.6 build 7. The current
  1.0.9+10 production APK is signed and verified locally but has not been
  published to the Play Store; it supersedes the earlier 1.0.8+9 build.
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
- Live Jobs V6 adds a nullable custom-category column and category seeds; it
  was applied to production during deployment `65eb610`.
- Admin category/settings endpoints and catalogue internal category operations
  were extended for the dashboard. Auth login now resolves either email or a
  normalized mobile identifier while retaining the existing request property.
- Admin customer endpoints now expose non-erased customer profiles and verified
  mobile status from auth-service, plus real booking/payment/ticket aggregates
  from booking-service. Customer notes are stored as scoped admin-activity
  audit records; this addition requires no new database migration.

The original migrations and endpoints above were applied and verified during
deployment `67652a1`. Live Jobs V6 was applied and verified separately during
deployment `65eb610`.

## Verification completed

| Check | Result |
|---|---|
| Prior production-baseline full backend Maven reactor | Passed: 108 tests |
| Flutter app tests | Passed: 54 |
| Flutter app analysis | Passed: no issues |
| Live Work Flutter package tests | Passed: 5 |
| Live Work Flutter analysis | Passed: no issues |
| Live Work backend tests | Passed: 18 relevant tests |
| Admin TypeScript/Vite production build | Passed |
| `git diff --check` | Passed (only existing line-ending warnings) |
| Production `/actuator/health` | HTTP 200; response `UP` |
| Production `/api/v1/app/config` | HTTP 200 after container startup |
| Production database migrations | Verified at admin 5, auth 6, booking 15, catalogue 13, notifications 2, Live Jobs 6 |
| Live Work V6 database backup | Verified archive at `/var/backups/sahayak/20261219T2310-65eb610-livejobs.dump` |
| Live Work categories API | HTTP 200; 23 categories returned, “Other” last; V6 nullable column verified |
| Changed backend tests | Passed: 64 common/booking/Live Jobs tests; gateway module has no tests |
| Admin S3 website | New index and hashed assets uploaded; website served the updated index |
| Admin custom-domain bundle | HTTPS API URL verified in CloudFront-served JavaScript; invalidation completed |
| Admin custom-domain TLS/API | CloudFront alias and ACM certificate attached; API CORS preflight HTTP 200 |
| Final Cloudflare DNS | DNS-only CNAME resolves on authoritative and public DNS; custom hostname opens to login |
| Admin route fix | Commit `1f08b75` deployed; Categories and Customers load production data |
| Production source | `prod` at code commit `65eb610` |
| Raju deployment configuration | Enabled and API key present; live Gemini response not verified |
| Previously published APK metadata | Version 1.0.6, build 7 |
| Current worktree release APK/signature | Version 1.0.9, build 10; arm64-v8a only; signed and verified |
| APK SHA-256 | `04029E46800EE8ACB1FCC73652022D5CE88BA1C928904FDA84B8BEB8B48F90FF` |
| Production backend endpoints | Health, app config, and categories each returned HTTP 200 |
| Release API configuration | Production API URL verified in signed APK; release defaults to production |
| Current worktree deployment | Backend commit `65eb610` deployed; remaining unrelated/mobile worktree changes are not all deployed; current APK remains unpublished |
| Production payment runtime config | Verified disabled; Online/Razorpay selected, Test Mode off; secret rotation required |
| Payment activity | No checkout or charge initiated |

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
5. Rotate the exposed Razorpay secret, enter the replacement through the
   authenticated Admin Settings form, and verify only the public runtime
   configuration before enabling production checkout. Run a provider
   verification only with explicit authorization; do not make a charge.
6. Verify the 1.0.9+10 APK on an Android device, then publish it only after
   the remaining release checks.
