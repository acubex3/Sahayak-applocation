# Sahayak Implementation Report — Section 19

> **Status:** The 2026-12-21 backend rollout completed on EC2 `i-0d1aa0daa2ff92d44` in `ap-southeast-2`. All six updated application containers are running, and Booking migrations V17–V20 plus Admin V9 are recorded as successful. The signed arm64 APK targets the same production API host and its checksum matches the previously verified build. Public health after rollout, physical-device behavior, and live payment-provider transactions have not been verified. This report does not claim that every requirement in Sections 1–19 is complete; incomplete items and external checks remain listed below.

## Release status

### Razorpay checkout incident — latest status (2026-12-21)

- The original subscription dialog appeared before Razorpay checkout opened.
  Production app config is enabled for `ONLINE/RAZORPAY` with Test Mode off,
  and the fixed live Key ID matches the configured public Key ID. Admin's
  read-only provider connection test rejected the saved Key ID/secret pair
  with “Razorpay rejected the saved credentials or key mode.” The saved live
  Key Secret is therefore unvalidated and is the current blocker; no charge
  was attempted.
- Added a password-only replacement Key Secret field in Admin Settings. The
  backend encrypts the submitted value and never returns it to the UI. The
  Admin web bundle and matching `index.html` were uploaded to the existing S3
  bucket. CloudFront accepted invalidation
  `ICGAKJMNBJYPKKKHO1RIAKERA9` for `/index.html` and the new hashed JS asset.
  The deployed `https://admin.sahayakservice.com/admin/settings` page serves
  the replacement field. `admin.sahayak.com` does not currently resolve in
  public DNS; the existing production Admin hostname is
  `admin.sahayakservice.com`.
- Production Admin still has `RAZORPAY_KEY_SECRET` in the root-owned
  `/opt/sahayak-admin-secrets.env` (mode 600). The currently running Admin
  image gives that environment value precedence over the encrypted database
  value. Once the owner saves the correct live secret privately through Admin
  Settings, remove only the old environment entry, recreate only the Admin
  container, then run Admin's Test connection. Do not claim provider readiness
  until that test succeeds. No real payment was initiated.
- Locally, encrypted Admin-saved secrets now take precedence over the
  environment fallback, with focused backend tests passing. The Admin service
  code change has not been deployed; production can use the saved secret after
  the old environment override is removed. Checkout now labels server errors
  before the payment sheet opens as checkout-start failures rather than failed
  charges.
- The new Flutter regression test and release APK could not be verified:
  Flutter fails to write `C:\Users\abdul\AppData\Roaming\.flutter_tool_state`
  in this sandbox. The existing signed `1.0.0+15` APK remains unchanged and is
  not the new payment-error build. No live charge or device checkout test was
  performed.

### Latest current-worktree state

- Added Admin-controlled free-use quotas for customer bookings, Sahayak
  bookings, Live Work posting, and Live Work acceptance. Free access is
  disabled unless Admin grants it; Live Work POST and ACCEPT plans and pricing
  are managed separately.
- Updated the Flutter purchase and cancellation flows to use those policies;
  the app no longer assumes three free Sahayak acceptances without an Admin
  grant. Live Work checkout uses the existing verified Razorpay flow.
- Current targeted validation passed: 106 backend tests, the complete Flutter
  app suite (76 tests), the Live Work Flutter suite (5 tests), Flutter
  analysis, and the Admin web production build.
- The existing signed arm64 APK at
  `sahayak/build/app/outputs/flutter-apk/app-release.apk`: version `1.0.0`
  (build `15`), 36,467,835 bytes, APK Signature Scheme v2, targeting
  `https://54-253-204-153.sslip.io/api/v1`. SHA-256:
  `9E9375E9399118B0ED967A94FFED291E58A823166F3E4A60F632672B901BCA63`.
  The package metadata, arm64 library, signature, and compiled production API
  URL were verified locally (`com.acubex.sahayak`, `arm64-v8a`,
  `https://54-253-204-153.sslip.io/api/v1`). Its SHA-256 matches the
  previously verified APK; the rollout does not require an APK API URL change.
- **AWS rollout (2026-12-21):** SSM command
  `d7379ac5-fe73-423c-8718-9ac215ad8f55` completed successfully. The Admin,
  auth, booking, gateway, Live Jobs, and notifications containers now use
  `release-20261221T0750Z`; all six were observed running. Database and
  catalogue containers were left unchanged. The retained pre-deployment
  backup checksum and gzip integrity were verified before rollout.
- **Migration verification:** PostgreSQL Flyway history records Booking
  V17–V20 and Admin V9 with `success=true`. The containers have no configured
  Docker health checks, and public API health was not confirmed after rollout.
- **Admin web deployment (2026-12-21):** `npm.cmd run build` passed in
  `admin-web` with
  `VITE_API_BASE_URL=https://54-253-204-153.sslip.io/api/v1/admin`. The
  resulting `index.html`, favicon, and hashed assets were uploaded to S3
  bucket `sahayak-admin-web-268489081807`. CloudFront distribution
  `E1XFBPQK0GMQJJ` (alias `admin.sahayakservice.com`) invalidation
  `I8F2TYYK58NYDIQMVI9Z98GOG5` completed. The public root and `/login` served
  the new bundle; its configured API URL was verified. Authenticated Admin
  workflows and API operations were not tested in this rollout.
- No live Razorpay transaction, refund, or provider-connection test was run.
  Do not treat the APK/backend pair as end-to-end verified until public
  reachability and the remaining device/payment checks pass.

### Latest AWS deployment and APK (2026-12-20)

- Deployed current-worktree images for auth, notifications, booking, admin,
  and gateway to EC2 `i-0d1aa0daa2ff92d44` in `ap-southeast-2`. Image tags use
  `worktree-20261220T214559`. Database, catalogue, and Live Jobs containers
  were not recreated.
- Admin Flyway V8 is applied and verified. After startup, production returned
  HTTP 200 for gateway health, home banners, customer-home advertisements,
  and public app config. The Raju chat route correctly requires authentication
  (HTTP 401 without a token).
- Booking runs with Raju enabled, primary model
  `gemini-3.1-flash-lite`, and fallback `gemini-3.5-flash-lite`. Small direct
  provider generation probes succeeded; an authenticated in-app conversation
  was not tested, so full chat is not claimed as verified.
- Built and verified the signed arm64 APK at
  `sahayak/build/app/outputs/flutter-apk/app-release.apk`: version `1.0.0`
  (build `15`), 36,402,387 bytes, APK Signature Scheme v2, production API
  `https://54-253-204-153.sslip.io/api/v1`. SHA-256:
  `BFA7B4FC6AF5BA636824C98C47167A1EE0367150D01BD485E28335FE54FD16E8`.
  It has not been installed on a physical device or published to Play Store.
- The verified pre-deployment database backup remains at
  `/var/backups/sahayak/20261220T161412Z-latest-backend-predeploy.sql.gz`.
  Temporary transfer storage and build staging were removed. The production
  image override remains at `/opt/sahayak-deploy-worktree-20261220T214559.yml`.
- The deployed images were built from the dirty local worktree, not a new
  Git commit. Branch `prod` remains at `65eb610`; preserve the local changes
  and do not imply that the deployed source is reproducible from `prod`.
- **Razorpay Admin update (2026-12-20):** The admin service now runs
  `sahayak-admin:razorpay-coded-keyid-20261220T233500Z` (JAR SHA-256
  `61E3C3AC3BF258812D5DA1DEAD94B18FB470D40AC6B42B876C08B2648F2499C3`).
  The updated Admin bundle is live behind CloudFront, and public app config
  returned HTTP 200 after the service restart. The public Key ID is fixed by
  `RazorpayKeyId.VALUE`; Admin Settings no longer displays or edits it. The
  backend reads `RAZORPAY_KEY_SECRET` and optional `RAZORPAY_WEBHOOK_SECRET`
  from its environment, with existing encrypted database values retained as a
  compatibility fallback. The AWS Systems Manager parameter
  `/sahayak/prod/razorpay/key-secret` was created as a SecureString and its
  name/type were confirmed; its value was not displayed. AWS Organizations
  denies `ssm:GetParameter` from EC2 (`AccessDeniedException`), so the backend
  does not consume that parameter. Instead, the Key Secret was entered through
  hidden input into `/opt/sahayak-admin-secrets.env` on EC2 (mode `600`,
  root-owned), which the existing Compose setup loads. Only the Admin container
  was recreated. It is running the deployed image, and its environment value
  was verified to match the protected file without displaying it. The new
  credential has not yet passed Admin's Test connection; the prior saved pair
  returned HTTP 401. No checkout or charge was attempted. The production app-config Key ID matched
  the source constant. The deployed portal returned HTTP 200 and its active
  bundle has no Key ID input.
- **Latest targeted validation:** Admin Maven package passed all 31
  admin-service tests; `npm.cmd run build` passed for Admin web. The deployed
  Admin bundle was confirmed to contain the code-managed Key ID message and no
  Key ID input placeholder.
- No Flutter files changed for this update. The signed `1.0.0+15` arm64 APK
  remains the current release build; it was not rebuilt or republished.

### Deployment and feature status update (2026-12-20)

- **Payment system:** Backend payment configuration is live and reports
  `ONLINE/Razorpay/Test Mode off`. The app-config, gateway payment route,
  order, verification, webhook, and idempotency code is implemented and
  covered by backend tests. The public Key ID is fixed in backend code, not
  Admin Settings; online configuration requires a backend Key Secret and
  matching test/live mode.
  A Webhook Secret is optional for checkout, while incoming webhooks remain
  unverifiable unless one is configured. Order responses include and the app
  validates the public Key ID. The backend changes and runtime secret are
  deployed, but provider verification and transactions have not been tested.
- **Raju AI:** The latest booking image is
  `sahayak-booking:worktree-20261220T214559`. Production has Raju enabled,
  with `gemini-3.1-flash-lite` primary and `gemini-3.5-flash-lite` fallback.
  Requests fail over on transient provider errors, missing models, timeouts,
  or empty responses; each call is bounded to a 3-second connection and
  7-second read timeout. Small direct generation probes succeeded, but an
  authenticated in-app chat still needs a signed-in test.
- **Job alert music:** The supplied music is now the looping sound for the
  existing incoming-booking alert. It is included in the newly built signed
  arm64 APK; it does not change unrelated notification channels.
- **Ads:** The advertisement public route was missing in the gateway and was
  corrected and deployed. Public `GET /api/v1/advertisements?position=CUSTOMER_HOME`
  now returns HTTP 200. It currently returns an empty list because no
  advertisements are enabled. The Flutter placements and ad CRUD/active
  service code exist, but a live enabled-ad and click/impression test remains.

**Earlier production baseline:** release `67652a1` remains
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

Production Flyway versions are admin 8, auth 6, booking 16, catalogue 13,
notifications 2, and Live Jobs 6. The pre-deployment duplicate checks for
pending payments and free-trial grants both returned zero. Private database
backups include
`/var/backups/sahayak/20261216T175907Z-67652a1` and the verified pre-V6 dump
`/var/backups/sahayak/20261219T2310-65eb610-livejobs.dump`. The 2026-12-20
rollout deployed the current-worktree booking and admin JARs as runtime-only
images to EC2 instance `i-0d1aa0daa2ff92d44`; no Maven build ran on the
memory-constrained host during that initial rollout. The later Raju failover
image was built with Docker's Maven builder. Admin migrations V6/V7/V8 and
booking V16 are applied. Both containers report `{"status":"UP"}`. The signed APK's
configured HTTPS host, `https://54-253-204-153.sslip.io`, returned HTTP 200
for `/actuator/health`, `/api/v1/app/config`, and `/api/v1/categories`. The
deployed booking JAR SHA-256 is
`38306155ef378672aa47a02f37718345ab1ca03da3986a5007818e689b5870f9`; the
admin JAR SHA-256 is
`bf357ff5152304a12e84fe7d73e01f19cbc6c3a965f5d7e6d3b045c363f558cb`.
A protected pre-deployment database dump is retained at
`/var/backups/sahayak/20261220T0909Z-cd31e52a-predeploy.dump` (9,790,103
bytes; mode 0600; archive listing verified). The temporary transfer bucket,
objects, IAM role/profile, and EC2 association were removed after deployment.

The public runtime configuration currently reports payments enabled, Online
mode, Razorpay, and Test Mode off. No checkout or charge was initiated.
Earlier work recorded that the Razorpay secret was exposed in tool output;
the owner confirmed a live secret was rotated. A secure EC2-side read-only
check still returned HTTP 401 for the saved live Key ID/Key Secret pair, and
the stored Webhook Secret remains absent. No checkout, charge, or successful
provider verification was run. `api.sahayakservice.com` does not
currently resolve in public DNS, although Caddy has a route for it. The mobile
app and current admin
production example use the working `54-253-204-153.sslip.io` hostname, so
their API requests succeeded during this verification. Raju is enabled and
its API key is configured as a production secret. Primary and fallback model
metadata requests returned HTTP 200; an authenticated generated reply remains
unverified.

This deployment does **not** mean every requirement is complete. The Admin
Dashboard still has unsupported modules/actions and Raju still lacks some
Section 8 actions. The Admin frontend from the current worktree was uploaded
for the HTTPS custom-domain setup; its source remains uncommitted. The current
booking/admin service JARs were deployed from the worktree, but the `prod`
Git branch remains at `65eb610`; no commit was created, and remaining
frontend/mobile changes are not represented by that branch. A reported APK
connectivity issue exposed that `APP_ENV` defaulted to development, so a plain
release build could target `localhost`. Release builds now default to
production, while debug builds remain on development. The latest signed APK
is version 1.0.0, build 15, targeting `arm64-v8a` only (36,402,387 bytes). It
is available at `sahayak/build/app/outputs/flutter-apk/app-release.apk`
(SHA-256:
`BFA7B4FC6AF5BA636824C98C47167A1EE0367150D01BD485E28335FE54FD16E8`).
The APK v2 signature, package/version metadata, arm64 ABI, and compiled
production API endpoint were verified locally. It has not been published to
the Play Store or installed on a physical device.

Live Work migration V6 is additive and has been applied to production with
commit `65eb610`; the Android APK is separately built and has not been
published to the Play Store. The earlier rollout deployed booking/admin; the
subsequent Raju failover rollout redeployed booking only. Gateway, auth,
catalogue, notifications, admin, and Live Jobs were left unchanged in the
Raju rollout.

### Current worktree update

- **Live Work terminology and categories:** Backend commit `65eb610` now
  serves the additional predefined categories, validates and stores the
  optional “Other” custom category, returns it for display, and maps legacy
  notification wording. The additive V6 migration is applied. The updated
  mobile posting UI is in the local APK, not yet published to the Play Store.
- **Mobile reliability and UX:** Updated posting success navigation, loading
  states, safe-area handling, search close behavior, address summaries,
  ratings, registration/OTP loading, support status refresh, and camera/gallery
  permission handling. The guest home screen no longer shows the “Why Choose
  SAHAYAK?” or “Benefits of Using SAHAYAK” sections. Raju response
  timeout/fallback/context behavior was also improved.
- **Production Razorpay configuration:** An earlier browser accessibility
  snapshot exposed the secret in tool output, and a prior report said payments
  were disabled. The live runtime endpoint now reports payments enabled,
  Online/Razorpay, and Test Mode off. The owner confirms the live secret was
  rotated and approves leaving payments enabled. No checkout or charge was
  initiated during this deployment.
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

### Current code and release status

- The paid `SINGLE` plan now grants one booking acceptance (`usageLimit=1`) rather than unlimited access for one day. It uses the existing non-null `expiresAt` API/database contract with a 36,500-day validity; the subscription screen labels it as a booking credit and shows remaining credits. No database migration or plan-price change was made.
- The booking-service portion of the single-credit change is included in the deployed booking JAR. The updated mobile subscription display is in the release APK, which has not been published.
- The single-credit change passed focused backend and Flutter tests. The full current Flutter suite passed (73 tests) and `flutter analyze` reported no issues. The full backend Maven reactor passed (149 tests). `git diff --check` passed; only existing line-ending warnings were reported.
- The latest arm64 release APK is version 1.0.0+15 (36,402,387 bytes); its v2 signature, package/version, ABI, and production API endpoint were verified locally. The Flutter build emitted a Kotlin Gradle Plugin migration warning for `flutter_image_compress_common`, but completed successfully.
- Section 23.8 prices remain admin-configured and unchanged. The specified Weekly price (₹500) is higher than Monthly (₹200); the owner should confirm this pricing.
- Booking and admin JARs from the current worktree were deployed and verified; the source changes remain uncommitted and `prod` remains at `65eb610`. Temporary AWS deployment credentials and transfer storage were removed. The production database backup is retained at the protected path above.
- The public `api.sahayakservice.com` DNS name is unresolved; the app's configured `sslip.io` API host is resolving and served the verified endpoints. Android device checks were not run (`adb` is unavailable). Firebase SMS region, quota/billing, and signing-fingerprint settings remain unverified in Firebase Console.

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
- The five backend images now running in production were built from uncommitted local
  worktree changes. The `prod` branch remains at `65eb610`, so those exact
  deployed sources are not yet reproducible from the remote Git branch.
- The full backend reactor passed 149 tests after the Raju change, including
  all 8 Raju-specific tests. The Raju failover image is deployed; other
  services were not rebuilt in that rollout.
- Admin V4/V5, Catalogue V12/V13, Booking V15, and Live Jobs V5 were applied
  during the baseline deployment. Live Jobs V6 was applied in deployment
  `65eb610`; Admin V6/V7 and Booking V16 were applied on 2026-12-20. The
  remote repository still lacks `dev` and `QA`;
  this release was promoted directly to `prod` at the user's explicit
  direction. Future releases should restore the normal promotion flow.
- The previously published APK remains version 1.0.6 build 7. The current
  1.0.0+15 production APK is signed and verified locally but has not been
  published to the Play Store.
- Real Android device launch/OTP testing, an authenticated generated Raju
  reply, and payment provider verification remain external checks.

## Database/API changes in this worktree

- Admin V4 adds persistent general settings.
- Catalogue V12 permits withdrawn partner-rate proposals; V13 persists admin
  category metadata.
- Booking V15 adds persisted usage for the separate free booking-acceptance
  trial.
- Booking V16 adds a nullable failure-reason field for payment verification;
  it was applied during the 2026-12-20 booking-service rollout.
- Admin V8 adds notification delivery status; it was applied during the
  2026-12-20 admin-service rollout.
- Admin V9 adds the default support phone. Booking V17/V18 add the booking
  cancellation/refund workflow; Booking V19 adds Admin access policy and
  separate Live Work subscription plans; Booking V20 adds customer free
  booking usage. These current-worktree migrations have not been applied to
  production.
- Admin V6/V7 add persistent home-banner/assets and advertisement storage;
  both were applied during the 2026-12-20 admin-service rollout.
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
deployment `65eb610`. Admin V6/V7 and Booking V16 were applied and verified in
the 2026-12-20 rollout.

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
| Current rollout database migrations | Booking V17–V20 and Admin V9 verified with `success=true`; other service migration versions were not rechecked in this rollout |
| Live Work V6 database backup | Verified archive at `/var/backups/sahayak/20261219T2310-65eb610-livejobs.dump` |
| Current pre-deployment DB backup | Verified archive at `/var/backups/sahayak/20261220T0909Z-cd31e52a-predeploy.dump`; 9,790,103 bytes, mode 0600 |
| Live Work categories API | HTTP 200; 23 categories returned, “Other” last; V6 nullable column verified |
| Changed backend tests | Passed: 64 common/booking/Live Jobs tests; gateway module has no tests |
| Admin S3 website | New index, favicon, and hashed assets uploaded; public root and `/login` served the updated build |
| Admin custom-domain bundle | `admin.sahayakservice.com`; API URL verified in the bundle; CloudFront invalidation `I8F2TYYK58NYDIQMVI9Z98GOG5` completed |
| Admin custom-domain TLS/API | CloudFront alias and ACM certificate attached; API CORS preflight HTTP 200 |
| Final Cloudflare DNS | DNS-only CNAME resolves on authoritative and public DNS; custom hostname opens to login |
| Admin route fix | Commit `1f08b75` deployed; Categories and Customers load production data |
| Production source | `prod` at code commit `65eb610` |
| Raju deployment configuration | Enabled; primary `gemini-3.1-flash-lite`, fallback `gemini-3.5-flash-lite`; small direct generation probes succeeded; authenticated reply still needs app-session verification |
| Previously published APK metadata | Version 1.0.6, build 7 |
| Current worktree release APK/signature | Version 1.0.0, build 15; arm64-v8a only; v2 signed and verified |
| APK SHA-256 | `BFA7B4FC6AF5BA636824C98C47167A1EE0367150D01BD485E28335FE54FD16E8` |
| Production backend endpoints | Health, home banners, customer-home ads, and app config returned HTTP 200 after startup |
| Release API configuration | Production API URL verified in signed APK; release defaults to production |
| Earlier worktree deployment | Booking and admin JARs deployed as `sahayak-booking:deploy-cd31e52a` and `sahayak-admin:deploy-cd31e52a`; other services unchanged |
| Deployed JAR checksums | Booking `38306155ef378672aa47a02f37718345ab1ca03da3986a5007818e689b5870f9`; admin `bf357ff5152304a12e84fe7d73e01f19cbc6c3a965f5d7e6d3b045c363f558cb` |
| Deployed backend service health | Booking and admin `/actuator/health` both returned `{"status":"UP"}`; all containers remained running |
| Public API verification | `https://54-253-204-153.sslip.io` returned HTTP 200 for health, home banners, customer-home ads, and app config |
| API vanity DNS | `api.sahayakservice.com` did not resolve during verification; the configured `sslip.io` host resolves and works |
| Advertisement public gateway route | Redeployed; `GET /api/v1/advertisements?position=CUSTOMER_HOME` returned HTTP 200 with an empty active list |
| Subscription/payment/Raju gateway routes | Redeployed; authenticated routes return HTTP 401 without a JWT instead of 404 or 500 |
| Gateway and booking post-fix health | Both internal `/actuator/health` endpoints returned `{"status":"UP"}` |
| Production payment runtime config | Enabled; Online/Razorpay selected, Test Mode off. The Key ID is fixed in backend code and absent from Admin Settings. The saved Key ID/secret pair failed Admin's Test connection with “Razorpay rejected the saved credentials or key mode.” The root-only EC2 environment file contains a Key Secret entry; its value was not displayed |
| Latest Admin payment UI | Password-only replacement Key Secret control is live at `admin.sahayakservice.com/admin/settings`; S3 upload succeeded and CloudFront accepted invalidation `ICGAKJMNBJYPKKKHO1RIAKERA9` |
| Latest Flutter payment-fix validation | Test and release build could not be verified because Flutter cannot write `C:\Users\abdul\AppData\Roaming\.flutter_tool_state` in the active sandbox; the prior signed APK is unchanged |
| Payment activity | No checkout or charge initiated |
| Latest full Flutter suite | Passed: 73 tests; `flutter analyze` passed with no issues |
| Latest full backend Maven reactor | Passed: 149 tests |
| Raju booking-service test suite | Passed: 56 booking tests; 8 Raju-specific tests, including fallback behavior |
| Latest release APK | Built: version 1.0.0+15; arm64-v8a; 36,402,387 bytes; v2 signed; production API endpoint verified |
| Latest current-worktree APK | Built and verified: version 1.0.0+15; arm64-v8a only; 36,467,835 bytes; v2 signed; SHA-256 `9E9375E9399118B0ED967A94FFED291E58A823166F3E4A60F632672B901BCA63` |
| Latest worktree tests | Passed: 106 backend tests, Flutter app 76 tests, Live Work Flutter package 5 tests, Flutter analysis, Admin web build |
| Current access-policy/Live Work rollout | Deployed; Booking V17–V20 and Admin V9 are recorded successful |
| Current AWS service state | Six release containers were observed running; Docker health checks are not configured |
| Current backend deployment | Completed by SSM command `d7379ac5-fe73-423c-8718-9ac215ad8f55`; six application services use `release-20261221T0750Z`; database and catalogue were not recreated |
| Current public API health | Not verified after this rollout; do not infer reachability from container state |
| Raju production image | `sahayak-booking:worktree-20261220T214559`; running with primary/fallback model IDs configured |
| Latest backend rollout | Auth, notifications, booking, and gateway use `worktree-20261220T214559`; Admin uses `razorpay-coded-keyid-20261220T233500Z`; database/catalogue/Live Jobs containers unchanged |
| Payment backend deployment | Admin image `sahayak-admin:razorpay-coded-keyid-20261220T233500Z`, JAR SHA-256 `61E3C3AC3BF258812D5DA1DEAD94B18FB470D40AC6B42B876C08B2648F2499C3`; booking image unchanged |
| AWS deployment cleanup | Temporary transfer bucket/objects removed; narrowly scoped SSM policy added to the EC2 role, but AWS Organizations denies parameter access |
| Production source branch | `prod` remains at `65eb610`; latest deployed images contain uncommitted worktree changes |
| Android device verification | Not run; `adb` unavailable |
| Firebase SMS delivery configuration | Not verified in Firebase Console |

## Required next steps before claiming completion

1. Finish backend-backed implementations for every admin dashboard module,
   including customer, financial/refund, technical telemetry, CRM, and policy
   APIs. Keep unsupported live operations unavailable rather than simulating
   success.
2. Complete the remaining Section 8 Raju actions with authenticated data,
   explicit confirmation for mutations, and tests; do not fabricate unavailable
   wallet, coupon, referral, or support data.
3. Commit and push the deployed booking/admin source changes before future
   releases; the production `prod` branch does not currently contain those
   uncommitted sources.
4. Provision a valid Razorpay Key Secret through the approved backend secret
   mechanism and inject it as `RAZORPAY_KEY_SECRET`; optionally configure
   `RAZORPAY_WEBHOOK_SECRET` for webhook verification. The live Key ID is fixed
   in backend code. The secret is now injected from the root-owned, mode-600
   `/opt/sahayak-admin-secrets.env` file, and the Admin container was recreated.
   The SSM parameter remains inaccessible to EC2 and is not used by the backend.
   Run Admin's Test connection to validate the newly injected credential; do
   not initiate a charge until provider connectivity is verified.
5. Resolve or deliberately retire the `api.sahayakservice.com` vanity DNS
   route; the app currently works through the `sslip.io` host.
6. Verify Firebase SMS settings, a live Gemini response, and Android
   install/launch/OTP behavior on a physical device.
7. Publish the signed 1.0.0+15 APK only after owner approval and the remaining
   release checks. Complete the Section 19 report only after the open
   requirements and external checks are resolved.
