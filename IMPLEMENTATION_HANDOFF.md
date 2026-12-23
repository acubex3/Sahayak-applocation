# Sahayak Implementation Handoff

This handoff is for continuing the requirements work in this repository. Read
the requirements PDF before making further changes:

- `C:\Users\abdul\Downloads\Sahayak_Requirements.pdf` (Sections 1–19)

## Latest continuation findings

- **Raju UI update — 2026-12-23:** Replaced the green floating chatbot icon
  with a full-body animated Raju button at the bottom-right and removed the
  static robot card from Home. Tapping the robot opens Raju chat. `flutter
  analyze` passed, and the focused robot-button and small-screen shell tests
  passed. No new APK was built; the verified `1.0.0+16` APK below predates
  this UI update.
- **Admin connection error fix — 2026-12-23:** Rebuilt Admin with HTTPS
  backend base URL `https://54-253-204-153.sslip.io/api/v1/admin`; the
  deployed HTTP backend URL was blocked as mixed content by browsers. New
  bundle `index-CVnV_sAr.js` is live after CloudFront invalidation
  `ICPKR1478WPI3OEXYVVKJNA1T4`. Verified HTTPS login API CORS preflight and
  normal request validation; Admin root and login routes return HTTP 200.
- **Admin domain deployment — 2026-12-23:** Built Admin assets uploaded to S3
  origin `sahayak-admin-web-268489081807` and served by CloudFront distribution
  `E1XFBPQK0GMQJJ`. Public DNS `admin.sahayakservice.com` resolves to
  `d1u1pjyhmo2bti.cloudfront.net`. `/`, `/login`, favicon, and JS bundle
  verified HTTP 200; invalidation `I16XC9CI8U6BRPOISMVH0GYD13` completed.

- **AWS backend and APK release — 2026-12-23:** Verified backend source archive
  download and checksum on EC2 `i-0d1aa0daa2ff92d44`; created pre-deployment
  dump `/var/backups/sahayak/20261222T183130Z-predeploy.sql.gz` and removed
  temporary exact-object S3 read permissions. Rebuilt/restarted Core services
  and Live Jobs, and confirmed `https://54-253-204-153.sslip.io/actuator/health`
  returns HTTP 200 `{"status":"UP"}`.
- Built and verified the arm64 release APK at
  `sahayak/build/app/outputs/flutter-apk/app-release.apk`. It is
  36,646,100 bytes, version `1.0.0+16`, package `com.acubex.sahayak`, native
  ABI `arm64-v8a`, and signed; SHA-256:
  `413FF0C22740215435548A698CB4CFE06A777918ACD0AF4E497D78E54292BE91`.

- **Pre-deployment feature updates (2026-12-22):** Admin changes in the
  current worktree add customer/Sahayak CRUD, subscription-plan
  draft/publish controls, policy drafts and publishing, staff deletion with
  token invalidation, and category imports from PDF, TXT, CSV, TSV, and JSON.
  Admin-web production build passed. The user ran
  `mvn -pl admin-service -am test` from `backend`; PDFBox 2.0.31 downloaded,
  all 33 Admin service tests and 4 common tests passed, and main/test sources
  compiled. The public policy endpoint is
  `GET /api/v1/content-policies`, returns published snapshots only, and needs
  no authentication; the Flutter Policies & Transparency screen now consumes
  it with built-in copy as the offline/error fallback.
- The previous Raju home-card treatment was replaced by the bottom-right
  full-body animated Raju button described above, linking to `/raju`.
- Live Work now links to My Work, shows accepted-work rate/duration/estimated
  earnings, and filters full-capacity jobs. A chart regression test was added
  for direct customer payments, but the earnings screen was not changed and
  that test was not run. Live Jobs compilation with tests skipped passed;
  Surefire stalled with a JVM attach-pipe error. Flutter tests were not run
  because the runner stalled or did not discover the focused tests. The two
  focused tests for the latest Raju UI and small-screen shell now pass; the
  full Flutter test suite has not been rerun.
- Notification publishing and home-banner workflows were retained but not
  re-tested. These latest feature changes are **not deployed** and no APK was
  built; keep both on hold until remaining validation is resolved and the
  owner confirms release readiness.
- **Admin deployment and public health verified (2026-12-22):** All 8 files
  from the current `admin-web/dist` build were uploaded to
  `sahayak-admin-web-268489081807`; CloudFront distribution `E1XFBPQK0GMQJJ`
  invalidation `ID0HI2IOQT8KO03W94TE8813SM` completed. The public root and
  `/login` load the new `index-DWXQxIgO.js` bundle and render the Admin login
  page. Public `/actuator/health` returns `{"status":"UP"}`. Authenticated Admin
  operations were not tested.
- **Fresh APK build reported successful (2026-12-22):** The user copied the
  Flutter app and its sibling `sahayak_live_jobs` package outside OneDrive and
  reports that the arm64 release build completed, producing a 34.8 MB APK at
  `C:\src\Sahayak\build\app\outputs\flutter-apk\app-release.apk`. Earlier
  OneDrive builds failed because Gradle found
  `sahayak/build/app/intermediates/incremental/packageRelease/tmp/arm64-v8aRelease/dex-renamer-state.txt`
  as a Microsoft OneDrive reparse-point entry instead of a regular file. After
  that exact ignored intermediate was removed, the next run failed on
  `sahayak/build/app/outputs/apk/release/baselineProfiles/0/app-arm64-v8a-release.dm`;
  inspection confirmed it has the same OneDrive reparse-point tag. This proves
  the issue affects generated outputs throughout this OneDrive workspace, so
  deleting individual files is not a durable fix. The agent sandbox denied
  read access to `C:\src`, so the new APK's version, signature, and checksum
  have not been independently verified. The previous signed `1.0.0+15` APK
  must not be substituted for this new build.
- **Razorpay status (updated 2026-12-22):** The subscription error previously
  occurred before Razorpay opened. Production config reports payments enabled,
  `ONLINE/RAZORPAY`, Test Mode off, and the fixed live Key ID matches the
  configured public ID. The owner has now reported that Admin's read-only
  Test connection succeeded after saving the live Key Secret. This outcome was
  not independently observed in this session; no live charge was attempted.
- **Recurring Booking payment 503 fixed persistently (2026-12-23):** The
  running Booking container again lacked `ADMIN_URL` and defaulted to
  unreachable `http://localhost:8085`; the earlier one-off fix was not in the
  persistent Compose override. Added `ADMIN_URL: http://admin:8080` to
  `/home/ubuntu/Sahayak-applocation/docker-compose.override.yml`, recreated
  only Booking, and verified its live environment. The authenticated
  Booking-to-Admin `/internal/v1/app-config/payment` request now returns HTTP
  200 (`success=true`, Razorpay selected, payments enabled, Test Mode off).
  Gateway health is UP. No payment order or charge was initiated; ask the user
  to retry and report if checkout still fails.
- **Admin secret rotation UI is deployed:** The password-only replacement
  Key Secret control is live at
  `https://admin.sahayakservice.com/admin/settings`. The new JS bundle and
  matching `index.html` were uploaded to `sahayak-admin-web-268489081807`;
  CloudFront accepted invalidation
  `ICGAKJMNBJYPKKKHO1RIAKERA9` for `/index.html` and the new asset. The domain
  requested earlier, `admin.sahayak.com`, does not resolve in public DNS; the
  current production hostname is `admin.sahayakservice.com`.
- **Provider verification:** The owner confirmed the live
  Razorpay Key Secret was saved through Admin Settings. A read-only SSM check
  confirmed the environment override remains present in
  `/opt/sahayak-admin-secrets.env` (mode `600`, owner `root`) and that the
  running Admin container is tagged `sahayak-admin:deploy-bf841cb`. Commit
  `bf841cb` prioritizes and decrypts an encrypted Admin-saved Key Secret before
  falling back to the environment value. This contradicts the earlier
  assumption that the environment value always wins; do not remove the
  production override or recreate the container based on that assumption.
  The owner reports Admin's read-only Test connection succeeded after the
  save; this result was not independently observed in this session. No live
  charge was attempted, so end-to-end live payment remains unverified.
- **Payment code and mobile release:** Focused admin backend tests passed. The
  Flutter checkout message distinguishes a pre-checkout server error from a
  failed charge. The user reports that the arm64 release APK built successfully
  outside OneDrive; the agent sandbox denied read access to its `C:\src` output,
  so artifact version, signature, and checksum remain unverified. Flutter
  regression tests were not run in this build. The prior signed `1.0.0+15` APK
  is unchanged and must not be substituted for the reported new artifact.

- **Admin web deployment (2026-12-21):** `npm.cmd run build` passed with
  `VITE_API_BASE_URL=https://54-253-204-153.sslip.io/api/v1/admin`. The latest
  build was uploaded to S3 bucket `sahayak-admin-web-268489081807` and is
  served at `https://admin.sahayakservice.com/`. CloudFront distribution
  `E1XFBPQK0GMQJJ` invalidation `I8F2TYYK58NYDIQMVI9Z98GOG5` completed. The
  public root and `/login` served the new build; authenticated Admin workflows
  and API operations were not tested.
- **Latest Razorpay/Admin rollout (2026-12-20):** Admin service image
  `sahayak-admin:razorpay-coded-keyid-20261220T233500Z` is deployed, the updated
  Admin bundle is live through CloudFront, and public app config returned HTTP
  200 after restart. The live Key ID is fixed in backend source as
  `RazorpayKeyId.VALUE` and is no longer displayed or editable in Admin
  Settings. The admin service reads `RAZORPAY_KEY_SECRET` and optional `RAZORPAY_WEBHOOK_SECRET`
  from its runtime environment; existing encrypted DB values remain a
  compatibility fallback. The SSM parameter
  `/sahayak/prod/razorpay/key-secret` was created as SecureString and its
  name/type were confirmed; its value was not displayed. AWS Organizations
  denies EC2 `ssm:GetParameter`, so the backend does not consume that parameter.
  Instead, the Key Secret was entered via hidden input into
  `/opt/sahayak-admin-secrets.env` on EC2 (mode `600`, root-owned), which the
  existing Compose setup loads. Only the Admin container was recreated; it is
  running the deployed image, and its environment value was verified to match
  the protected file without displaying it. Admin's Test connection is still
  needed to validate this credential. No checkout or charge was attempted. The
  current signed arm64 APK remains version `1.0.0+15` because this update did
  not change Flutter code.
- Implementation commit `67652a1` was pushed to `prod` at the user's explicit
  direction and deployed to the AWS EC2 Docker Compose stack. Auth, booking,
  catalogue, admin, Live Jobs, and gateway images were rebuilt from a fresh
  snapshot of that commit and restarted. The admin portal bundle was uploaded
  to `sahayak-admin-web-268489081807`.
- Incremental backend commit `65eb610` was subsequently pushed directly to
  `prod` at the user's request. Booking, Live Jobs, and gateway images were
  rebuilt from that commit and recreated; other services were left running.
  Live Jobs V6 applied successfully. Production health, app config, core
  categories, and Live Work categories returned HTTP 200 after startup. The
  Live Work API returned 23 categories with `Other` last; the admin-origin
  CORS preflight also returned HTTP 200.
- Production database versions now report admin 5, auth 6, booking 15,
  catalogue 13, notifications 2, and Live Jobs 6. Pending-payment duplicate
  checks and free-trial duplicate checks returned zero before migration.
  Private database backups are at
  `/var/backups/sahayak/20261216T175907Z-67652a1` and
  `/var/backups/sahayak/20261219T2310-65eb610-livejobs.dump`; the latter was
  verified as a readable PostgreSQL archive before V6.
- The production gateway health endpoint returned `UP` and
  `/api/v1/app/config` returned HTTP 200 after service startup. The admin S3
  website served the new bundle. The API remains at
  `https://54-253-204-153.sslip.io`. CloudFront distribution
  `E1XFBPQK0GMQJJ` (`d1u1pjyhmo2bti.cloudfront.net`) is deployed with the
  `admin.sahayakservice.com` alias, issued ACM certificate, HTTPS redirect,
  and SPA fallback. The ACM validation CNAME is published and the certificate
  is issued. The current Admin bundle was uploaded to the S3 website with the
  HTTPS API URL; CloudFront invalidation completed. Its `/` and `/login` routes
  returned HTTP 200 when tested through CloudFront using the custom host, and
  the API CORS preflight returns HTTP 200 for that origin. The only remaining
  domain step is complete: the DNS-only Cloudflare CNAME `admin` →
  `d1u1pjyhmo2bti.cloudfront.net` resolves on authoritative and public DNS.
  The hostname opens to the Admin login page.
- Admin route fix `1f08b75` is pushed to `prod` and its rebuilt bundle is
  uploaded to the S3 website. It removes the workspace route allowlist that
  incorrectly replaced most screens with a generic unavailable message.
  Categories and Customers were verified to load data in production. Payments
  still reports that finance/refund APIs are not connected; this is a real
  backend gap, not a routing issue.
- Raju is enabled and its API key is configured as a production secret (value
  must not be read or copied). Booking is deployed as
  `sahayak-booking:raju-model-fallback-20261220`, using `gemini-3.6-flash`
  with `gemini-3.8-flash` fallback and bounded provider timeouts. Read-only
  requests for both model IDs returned HTTP 200; an authenticated generated
  reply still needs a signed-in app-session test. The published APK remains
  version 1.0.6, build 7. A reported APK
  connectivity issue exposed that `APP_ENV` defaulted to development, so a
  plain release build could target `localhost`. Release builds now default to
  production; debug builds remain on development. The guest home screen no
  longer shows “Why Choose SAHAYAK?” or “Benefits of Using SAHAYAK.” The
  latest local APK is signed version 1.0.0+15, targeting arm64-v8a only; it
  is not published to the Play Store. It includes the supplied incoming
  booking alert music. SHA-256:
  `B33278B8CB522707285E0E91D39B78EEF6E6096CBCB8B54AF49029E0158ED599`.
- The production deployment does not complete every requirement. The remaining
  Admin Dashboard integrations and Raju Section 8 actions are listed in
  `FINAL_IMPLEMENTATION_REPORT.md`.
- A public Route 53 zone was created and then deleted with the user's approval;
  Route 53 now shows zero hosted zones. The separate CloudFront distribution
  for the admin custom domain is deployed as described above.
- Latest validation passed: 140 backend Maven tests, 73 Flutter app tests,
  Flutter analysis, and the arm64 APK release build. Earlier Live Jobs Flutter
  and Admin TypeScript/Vite validations remain recorded below. Remaining work
  and release limitations are documented in the implementation report.
- Responsive signup/legal, working-hours, booking-review, reschedule, and
  search-filter forms now use full-screen layouts. Admin notification
  broadcasts have persisted history with per-broadcast progress/failure state
  (Admin V5). Customer and technical-error live screens no longer claim mock
  data as production data; their missing backend connections are explicit.
- The new APK targets the deployed backend and is verified; see the release
  details below. Remaining release gates are live OTP/payment/device checks
  and publishing the APK to the Play Store.

## Repository state

- Branch: `admin/live-backend-only`
- Base commit: `d90ab17`
- Backend commit `65eb610` is deployed to `prod`; baseline `67652a1` remains
  the source for the other unchanged backend services. Android release commit
  `d8a4cbc` sets version 1.0.7+8. Do not reset, clean, or discard subsequent
  user changes.
- The AWS CLI is installed at
  `%LOCALAPPDATA%\Programs\Amazon\AWSCLIV2\aws.exe`; authenticated identity
  verification succeeded and the production EC2 instance is Online in SSM.
  The repository documents Render hosting and contains a Render Blueprint,
  but has no automated AWS deployment workflow. The production host has
  untracked Compose/secrets files; preserve them and never add secrets to Git.
- Origin has the feature branch and `prod`; `dev` and `QA` remain unpublished.
  This release was directly promoted at the user's instruction. Use the normal
  promotion flow for future releases when those branches are restored.
- The latest verified 1.0.0+15 arm64-v8a signed APK is at
  `sahayak\build\app\outputs\flutter-apk\app-release.apk`; its checksum and
  verification details are recorded below. It embeds the production API
  endpoint and fetches live backend data. Production health, app-config,
  categories, and Live Work categories returned HTTP 200 after deployment.

## Implemented or substantially implemented

- Booking alert ringtone/vibration and responsive navigation/profile changes.
- Live Jobs expiry, access configuration, subscription checks, and promotional
  access badges.
- Earnings presentation, notification clear/delete behavior, profile logout,
  Google sign-in profile navigation, and the Section 13 delayed/idempotent
  completed-booking follow-up.
- Runtime payment configuration in the admin API and dashboard. The public
  Key ID is fixed in backend code and no longer appears in Admin Settings;
  current source prefers an encrypted Admin-saved Key Secret, with the
  environment value as fallback. Public config omits secrets. The currently
  running production Admin image predates that precedence change; see the
  latest continuation findings before rotating the production secret. Legacy
  admin/backend ads settings remain only for app-config API compatibility.
- The Android app no longer includes the Google Mobile Ads SDK, ad manifest
  metadata, initialization, or customer/guest/partner ad placements.
- Razorpay order creation, server-side HMAC verification, payment history,
  subscription purchase wiring, and additive booking `paymentStatus` support
  are implemented and covered by the backend and Flutter regression suites.
  Live Razorpay credentials and live checkout have not been tested.
- Raju has authenticated profile, booking, notification, partner-access,
  booking location/ETA, and payment-history queries where existing APIs allow
  them; navigation, English/Hindi/Hinglish guidance, and brief household
  context are present. Open-ended text and explicit JPEG/PNG photo requests
  now use the authenticated booking-service endpoint with Google Gemini 3.6
  Flash defaults. It receives the current message, up to four recent AI-only
  exchanges held in screen memory, and an explicitly attached photo. Account
  lookup answers, identifiers, attachment names, and videos are not sent.
- Phone OTP now presents loading, retry, and friendly error states.

## Remaining work

1. **Payments: live transaction not verified**
   - Booking payment-status compatibility, server-derived subscription pricing,
     payment verification, and retry handling have been reviewed and covered
     by backend tests. Pending orders are saved before the Razorpay call and
     recovered by their stable receipt after an ambiguous provider response.
     Cancelled checkout retries reuse the existing order; stale booking
     amounts are rejected.
   - Booking-service tests pass locally. The additive payment migrations,
     including `V14__prevent_duplicate_pending_payments.sql`, have not been
     applied to a live database. Check for duplicate pending rows before
     applying V14.
   - Owner confirmed saving the live Key Secret in password-only Admin
     Settings and reports that the read-only Test connection succeeded; never
     request the secret in chat. The running container is tagged
     `sahayak-admin:deploy-bf841cb`, whose source prioritizes encrypted
     Admin-saved secrets. Leave the existing root-owned
     `/opt/sahayak-admin-secrets.env` unchanged unless a failed provider test
     proves the environment fallback is the cause. No live transaction has
     been authorized or verified.
     `RAZORPAY_WEBHOOK_SECRET` remains optional for checkout and required to
     verify incoming webhooks. The SSM parameter remains inaccessible and
     unused.
   - Cashfree, PhonePe, and Stripe are not implemented; keep them fail-closed
     and do not claim they work.
2. **Mobile ads removed**
   - The Flutter/Android app has no ads SDK, initialization, manifest
     metadata, or placements. Do not add these back without user approval.
   - Admin/backend ad configuration remains unchanged for API compatibility;
     the mobile client ignores it.
3. **Phone OTP diagnosis**
   - In the open Firebase project, Phone sign-in is enabled and all four
     supplied fingerprints are already listed for `com.acubex.sahayak`.
     The first SHA-1/SHA-256 pair matches the current release APK signer; the
     other pair's certificate role remains unknown.
   - Firebase marks the APK-matching SHA-1 with “Conflict detected”. Identify
     the other Firebase app/project using that fingerprint before changing or
     deleting any certificate registration. The supplied
     `google-services (2).json` matches the existing ignored app config.
   - Reproduce on a real device and inspect redacted FirebaseAuth/reCAPTCHA/
     Play Integrity logs. Do not claim a confirmed OTP root cause without
     device evidence.
4. **Raju**
   - Do not invent wallet, coupon, referral, address-book, or support-ticket
     data where no authenticated backend API exists.
   - Production Gemini is enabled and the backend API key is present in the
     service environment; never inspect or copy its value. Primary model:
     `gemini-3.6-flash`; fallback: `gemini-3.8-flash`
     (`RAJU_AI_FALLBACK_MODEL_ID`). The booking service is deployed with
     bounded 3-second connect / 7-second read timeouts and failover on provider
     errors, model-not-found, empty answers, and connection failures. Read-only
     model metadata requests returned HTTP 200 for both IDs. A generated
     response through an authenticated Sahayak session remains unverified.
     Raju no longer requires Bedrock or an AWS model-invocation role.
   - The chat screen now keeps up to four recent AI-only exchanges in memory
     and sends them as context with the next model request. The history is not
     persisted and excludes local account lookup responses. Only explicitly
     attached JPEG/PNG photos (up to 5 MB) are forwarded; identifiers,
     attachment names, and videos are not sent. Account lookups, navigation,
     and safety-critical local responses retain their existing flows. General
     model-driven authenticated tools and confirmation-gated actions still
     need implementation and tests.
5. **Final verification and release**
   - Latest validation passed: 140 backend Maven tests (including 8
     Raju-specific tests), 73 Flutter app tests, Flutter analysis, and the
     release APK build. The APK v2 signature and bundled incoming-booking MP3
     asset were verified.
   - A signed ad-free APK was built from app release commit `d8a4cbc` as
     version 1.0.7, build 8, targeting
     `https://54-253-204-153.sslip.io/api/v1`. It is at
     `sahayak\build\app\outputs\flutter-apk\app-release.apk`, size 69,073,965
     bytes, SHA-256
     `8CE8363FA6A0081722031E844FBED5DA97040B9B223F0FC51A4BD9B118664C5A`.
     `apksigner` verified the APK with one signer and Android signature scheme
     v2; `aapt` confirmed package `com.acubex.sahayak` and version 1.0.7/build
     8. This APK has not been published to the Play Store. Keep the signing
     key and passwords local; never copy them into this file or source control.
   - Authenticated live Gemini generation remains unverified even though both
     configured model IDs are accessible and the production key is configured.
     Wallet, coupon, referral, and support-ticket data still lack supported
     authenticated APIs.
6. **AWS deployment**
   - The existing AWS target is the EC2 host in `ap-southeast-2`, with
     incremental backend commit `65eb610` on `prod`. Booking, Live Jobs, and
     gateway images were rebuilt from `/tmp/sahayak-deploy-65eb610` and
     restarted. Auth, catalogue, admin, and notifications remain on the
     existing deployment. The S3 admin bundle was uploaded to
     `sahayak-admin-web-268489081807`.
   - The gateway health endpoint returned `UP`; `/api/v1/app/config` returned
     HTTP 200 after startup. Database versions were verified at admin 5,
     auth 6, booking 15, catalogue 13, notifications 2, and Live Jobs 6.
     Duplicate checks required by the pending-payment and free-trial indexes
     returned zero. The Live Work category endpoint returned 23 entries,
     including `electrician`, with `other` last. The pre-V6 Live Jobs backup
     was verified at
     `/var/backups/sahayak/20261219T2310-65eb610-livejobs.dump`.
   - The deployed HTTPS API is `https://54-253-204-153.sslip.io`. Do not
     create a replacement domain or CloudFront distribution. The production
     host has untracked Compose/secrets files; preserve them, and never print
     or commit secret values. This deployment bypassed `dev` and `QA` at the
     user's explicit direction; use the documented promotion process for
     future releases.

## Credentials and configuration another agent may need

Secret credentials and signing material must never be copied into this file,
commits, chat, logs, or screenshots. Public service identifiers and the
user-supplied certificate fingerprints are recorded below because another
agent needs them for the requested setup.

| Purpose | Required configuration | Where/how to provide it |
|---|---|---|
| Payment-secret encryption | `APP_CONFIG_ENCRYPTION_KEY` (Base64-encoded 32-byte key) | AWS secret manager/environment for the admin service; retained for encrypted legacy DB values |
| Razorpay test/live checkout | `RazorpayKeyId.VALUE`, encrypted Admin-saved Key Secret, optional `RAZORPAY_WEBHOOK_SECRET`, `testMode` | Key ID is fixed in admin-service source. Owner saved the replacement Key Secret directly in Admin Settings. The running `deploy-bf841cb` source prioritizes encrypted saved values, with the environment value as fallback; run Admin's Test connection before changing the root-owned `/opt/sahayak-admin-secrets.env` |
| Internal service calls | `INTERNAL_TOKEN`, `ADMIN_URL`, `BOOKING_URL` | Deployment secret/environment; use one shared internal token and correct private service URLs |
| AWS deployment | Approved AWS role/SSM access for the target account and region | Use the existing authorized AWS identity; do not create or store static access keys in the repository |
| Mobile ads | None in Flutter/Android app | Admin/backend legacy ads fields are retained for app-config API compatibility; no ad SDK or placements are included in the mobile client |
| Firebase Phone Auth | Firebase Console Phone provider setting and SHA-1/SHA-256 for signing certificates | Phone is enabled and all four supplied fingerprints are listed. Resolve the Firebase “Conflict detected” warning on the release SHA-1; no private key is needed in this handoff |
| Raju AI | `RAJU_AI_ENABLED`, `RAJU_AI_API_KEY`, `RAJU_AI_MODEL_ID`, `RAJU_AI_FALLBACK_MODEL_ID` | Production uses Gemini 3.6 Flash with Gemini 3.8 Flash fallback. Store the API key only in the booking-service secret store/environment; never commit or disclose it |
| Android release signing | Existing ignored `sahayak\android\key.properties` and its referenced keystore | Already local to the build machine; never copy the file contents or keystore into the repository |

User-supplied fingerprints (certificate roles not confirmed for the second
pair):

- SHA-1: `b7:d2:51:e7:42:9f:65:0a:40:e9:93:3f:37:92:a7:21:3b:05:b2:8f`
- SHA-1: `56:47:e0:4f:0f:1b:57:00:3e:5c:0f:f9:bb:4c:c6:35:5c:ba:6a:e0`
- SHA-256: `df:ec:6c:15:4e:56:c7:ea:d6:1e:fe:92:92:77:47:14:d8:83:0c:42:3e:69:77:5f:67:30:b9:81:28:20:12:82`
- SHA-256: `2c:ee:30:ae:52:97:ef:5b:1a:50:1e:da:2c:9b:78:99:c1:29:be:a4:c8:ec:2f:3e:42:78:a8:2d:b6:8f:0a:6f`

## Validation already observed

- Full backend Maven reactor tests passed (140 tests, including the updated
  Raju failover tests).
- The changed common/booking/Live Jobs backend modules passed 64 focused Maven
  tests before production deployment; the gateway module has no tests.
- Flutter app analysis passed; 73 Flutter app tests passed. Earlier Live Jobs
  package tests also passed.
- Admin dashboard TypeScript/Vite build passed.
- Production commit `65eb610` is deployed; Live Jobs V6, gateway health,
  app-config, Live Work categories, and admin CORS were verified.
- The signed 1.0.7+8 ad-free production APK was verified with `apksigner` and
  `aapt`; SHA-256:
  `8CE8363FA6A0081722031E844FBED5DA97040B9B223F0FC51A4BD9B118664C5A`.
- The currently configured Firebase project/app/package match the supplied
  Android Firebase config. Phone provider is enabled; no Firebase settings
  were changed in the console.
- Backend baseline `65eb610` remains on `prod`; the later current-worktree
  admin image `sahayak-admin:razorpay-coded-keyid-20261220T233500Z` and Admin bundle
  are deployed. Other worktree changes should not be assumed deployed. The
  Flutter release APK 1.0.0+15 targets the production API but remains
  unpublished and requires device verification.

## Prompt for the next agent

> Continue the Sahayak implementation from the current worktree. First read
> `IMPLEMENTATION_HANDOFF.md` and the complete requirements PDF at
> `C:\Users\abdul\Downloads\Sahayak_Requirements.pdf`, then inspect `git status`
> and the latest payment/booking edits before changing anything. The worktree is
> intentionally dirty; do not reset, clean, or discard existing changes.
>
> Finish every requirement that can be completed safely, preserve the existing
> UI, APIs, and booking/authentication/subscription behavior, and add focused
> tests. Review and complete the Razorpay booking/subscription flows, payment
> status migration and retry behavior. Keep unsupported providers fail-closed.
> Never simulate a successful payment or trust client-supplied amounts/status.
>
> Do not put secret values, passwords, tokens, private keys, or signing material
> in source control or this handoff. Ask the user for missing external
> configuration when needed. Mobile ads were removed from the Flutter/Android
> app; preserve the admin/backend ads fields for API compatibility and do not
> re-add an ads SDK without user approval. Firebase Phone
> sign-in is enabled and the supplied fingerprints are listed, but the APK
> SHA-1 has a conflict warning; diagnose it without deleting registrations.
> No device/logcat evidence is available, so do not claim a confirmed OTP root
> cause. Raju uses Google Gemini 3.6 Flash with Gemini 3.8 Flash fallback
> through the authenticated booking-service API. The production integration
> is enabled and its API key is configured as a deployment secret; never read
> or disclose its value. Only the current message, up to four
> recent AI-only exchanges, and explicitly attached JPEG/PNG images may be
> sent; never send account lookup responses, identifiers, attachment filenames,
> or videos. Continue implementing Section 8 authenticated data tools and
> confirmation-gated actions without changing the existing chat API or UI.
> The repository documents Render, not AWS. The user identified the existing
> AWS host and authorized deployment; the S3 admin bundle points to
> `https://54-253-204-153.sslip.io`, whose HTTPS health route is `UP`. The
> latest APK targets the existing production API, but still needs physical
> device verification. For the separate admin hostname
> `admin.sahayakservice.com`, the CloudFront distribution and ACM certificate
> are deployed, the HTTPS API bundle is uploaded, CORS is verified, and the
> Cloudflare DNS-only CNAME resolves publicly. The hostname opens to the Admin
> login page.
> Commit `65eb610` is already deployed to AWS production at the user's explicit
> request. Preserve the remaining dirty worktree; do not assume unrelated
> mobile/admin changes are deployed. Use the documented branch promotion flow
> for future releases when available. The user approved replacing Bedrock
> with Gemini; do not add another model provider without new approval. Raju may
> only report authenticated data from existing APIs; do not invent missing
> wallet/coupon/referral data.
>
> Re-run the complete backend tests, both Flutter test suites/analyzers, and
> admin-web build after any remaining changes. Verify the signed 1.0.0+15 APK
> on device; the backend commit `65eb610` and Live Jobs migration V6 are
> already in production.
