# Sahayak Implementation Handoff

This handoff is for continuing the requirements work in this repository. Read
the requirements PDF before making further changes:

- `C:\Users\abdul\Downloads\Sahayak_Requirements.pdf` (Sections 1–19)

## Latest continuation findings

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
  must not be read or copied). A live Gemini response is still unverified.
  The published APK remains version 1.0.6, build 7. A reported APK
  connectivity issue exposed that `APP_ENV` defaulted to development, so a
  plain release build could target `localhost`. Release builds now default to
  production; debug builds remain on development. The latest local APK is
  signed version 1.0.9+10, targeting arm64-v8a only; it is not published to
  the Play Store. SHA-256:
  `04029E46800EE8ACB1FCC73652022D5CE88BA1C928904FDA84B8BEB8B48F90FF`.
- The production deployment does not complete every requirement. The remaining
  Admin Dashboard integrations and Raju Section 8 actions are listed in
  `FINAL_IMPLEMENTATION_REPORT.md`.
- A public Route 53 zone was created and then deleted with the user's approval;
  Route 53 now shows zero hosted zones. The separate CloudFront distribution
  for the admin custom domain is deployed as described above.
- Latest validation passed: 108 backend Maven tests; 54 Flutter app tests and
  full Flutter analysis; 1 Live Jobs Flutter test and analysis; and the admin
  TypeScript/Vite production build. Remaining work and release limitations are
  documented in the implementation report.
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
- The latest verified 1.0.9+10 arm64-v8a signed APK is at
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
- Runtime payment configuration in the admin API and dashboard. Payment
  secrets are encrypted at rest; public config omits secrets. Legacy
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

1. **Payments: external verification remains**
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
   - Configure Razorpay test credentials and verify end-to-end checkout,
     retry, and webhook/verification behavior in the deployed environment.
     Live Razorpay credentials and live checkout have not been tested.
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
   - Google Gemini 3.6 Flash is selected. The code is disabled by default;
     set `RAJU_AI_ENABLED=true`, `RAJU_AI_API_KEY` as a backend secret, and
     optionally `RAJU_AI_MODEL_ID` in the booking-service environment. No
     Gemini API key is configured in the current environment, so live
     invocation has not been tested. Raju no longer requires Bedrock or an
     AWS model-invocation role.
   - The chat screen now keeps up to four recent AI-only exchanges in memory
     and sends them as context with the next model request. The history is not
     persisted and excludes local account lookup responses. Only explicitly
     attached JPEG/PNG photos (up to 5 MB) are forwarded; identifiers,
     attachment names, and videos are not sent. Account lookups, navigation,
     and safety-critical local responses retain their existing flows. General
     model-driven authenticated tools and confirmation-gated actions still
     need implementation and tests.
5. **Final verification and release**
   - Latest validation passed: 108 backend Maven tests, 54 Flutter app tests
     and full analysis, 1 Live Jobs Flutter test and analysis, and the admin
     TypeScript/Vite build. The release APK build also passed.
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
   - Live Gemini invocation remains unverified even though the production
     setting is enabled and its API key is configured. Wallet, coupon,
     referral, and support-ticket data still lack supported authenticated APIs.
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
| Payment-secret encryption | `APP_CONFIG_ENCRYPTION_KEY` (Base64-encoded 32-byte key) | AWS secret manager/environment for admin service before saving payment secrets |
| Razorpay test/live checkout | `keyId`, `keySecret`, `webhookSecret`, `testMode` | Super-admin Payment Configuration; server secrets are encrypted. Use test credentials for verification before live mode |
| Internal service calls | `INTERNAL_TOKEN`, `ADMIN_URL`, `BOOKING_URL` | Deployment secret/environment; use one shared internal token and correct private service URLs |
| AWS deployment | Approved AWS role/SSM access for the target account and region | Use the existing authorized AWS identity; do not create or store static access keys in the repository |
| Mobile ads | None in Flutter/Android app | Admin/backend legacy ads fields are retained for app-config API compatibility; no ad SDK or placements are included in the mobile client |
| Firebase Phone Auth | Firebase Console Phone provider setting and SHA-1/SHA-256 for signing certificates | Phone is enabled and all four supplied fingerprints are listed. Resolve the Firebase “Conflict detected” warning on the release SHA-1; no private key is needed in this handoff |
| Raju AI | `RAJU_AI_ENABLED`, `RAJU_AI_API_KEY`, optional `RAJU_AI_MODEL_ID` | Google Gemini 3.6 Flash selected. Store the API key only in the booking-service secret store/environment; never commit it or send it in chat |
| Android release signing | Existing ignored `sahayak\android\key.properties` and its referenced keystore | Already local to the build machine; never copy the file contents or keystore into the repository |

User-supplied fingerprints (certificate roles not confirmed for the second
pair):

- SHA-1: `b7:d2:51:e7:42:9f:65:0a:40:e9:93:3f:37:92:a7:21:3b:05:b2:8f`
- SHA-1: `56:47:e0:4f:0f:1b:57:00:3e:5c:0f:f9:bb:4c:c6:35:5c:ba:6a:e0`
- SHA-256: `df:ec:6c:15:4e:56:c7:ea:d6:1e:fe:92:92:77:47:14:d8:83:0c:42:3e:69:77:5f:67:30:b9:81:28:20:12:82`
- SHA-256: `2c:ee:30:ae:52:97:ef:5b:1a:50:1e:da:2c:9b:78:99:c1:29:be:a4:c8:ec:2f:3e:42:78:a8:2d:b6:8f:0a:6f`

## Validation already observed

- Full backend Maven reactor tests passed (108 tests).
- The changed common/booking/Live Jobs backend modules passed 64 focused Maven
  tests before production deployment; the gateway module has no tests.
- Flutter app analysis passed; 54 Flutter app tests and 1 Live Jobs test passed.
- Admin dashboard TypeScript/Vite build passed.
- Production commit `65eb610` is deployed; Live Jobs V6, gateway health,
  app-config, Live Work categories, and admin CORS were verified.
- The signed 1.0.7+8 ad-free production APK was verified with `apksigner` and
  `aapt`; SHA-256:
  `8CE8363FA6A0081722031E844FBED5DA97040B9B223F0FC51A4BD9B118664C5A`.
- The currently configured Firebase project/app/package match the supplied
  Android Firebase config. Phone provider is enabled; no Firebase settings
  were changed in the console.
- The latest backend production deployment is `65eb610`; no other worktree
  changes should be assumed deployed. The Flutter release APK 1.0.9+10 targets
  the production API but remains unpublished and requires device verification.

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
> cause. Raju uses Google Gemini 3.6 Flash through the authenticated
> booking-service API. It is disabled by default until `RAJU_AI_API_KEY` is
> configured as a deployment secret. Only the current message, up to four
> recent AI-only exchanges, and explicitly attached JPEG/PNG images may be
> sent; never send account lookup responses, identifiers, attachment filenames,
> or videos. Continue implementing Section 8 authenticated data tools and
> confirmation-gated actions without changing the existing chat API or UI.
> The repository documents Render, not AWS. The user identified the existing
> AWS host and authorized deployment; the S3 admin bundle points to
> `https://54-253-204-153.sslip.io`, whose HTTPS health route is `UP`. The
> current APK used unresolved `api.sahayak.app`; the local production default
> now targets the existing host. For the separate admin hostname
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
> admin-web build after any remaining changes. Verify the signed 1.0.9+10 APK
> on device; the backend commit `65eb610` and Live Jobs migration V6 are
> already in production.
