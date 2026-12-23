# Sahayak production readiness report

**Audit scope:** Google Play release preparation without feature, layout, workflow, API, or business-logic changes; only release hardening and policy disclosure copy were changed.
**App:** `com.acubex.sahayak`
**Version:** `1.0.1+17`
**Status:** Not ready for Play submission until the manual blockers below are resolved.

## Issues found

- The main Android manifest enabled cleartext traffic, including for release.
- Flutter `debugPrint` calls were not suppressed in release mode.
- The invalid Google Maps key placeholder was removed from the Android manifest. No valid key is configured; production map-dependent features may not work until a restricted key is supplied.
- The app has in-app privacy and account-deletion content, but no public privacy-policy URL or external account-deletion request page was found in the repository.
- The app loads policy content from the backend. A disclosure for Raju AI messages, included conversation context, and attached images was added to the local Privacy Policy fallback; the server-published policy must also be checked and updated before publishing.
- Sahayak subscriptions/paid Live Work access use an external payment provider according to the in-app policy. Google Play generally requires Play Billing for in-app features and subscriptions unless a stated exception or enrolled program applies. Obtain a policy determination before release; changing this payment path is outside this audit's no-workflow-change scope.
- No live production verification was performed for login, OTP, Google login, booking, Live Work, nearby workers, admin connectivity, Raju AI, notifications, ads, payments, or subscriptions. A production smoke test is still required.
- Camera, coarse/fine location, notifications, vibration, and internet permissions map to existing app flows; no unused permission was identified for removal in this review.

## Issues fixed

- Release manifest now disables cleartext traffic.
- Debug and profile manifests explicitly retain cleartext traffic for development configurations.
- Flutter `debugPrint` is suppressed only in release mode.
- Removed the literal Google Maps placeholder instead of shipping a nonfunctional placeholder value.
- The local Privacy Policy fallback now discloses Raju AI processing by Google Gemini. The backend-published policy remains to be verified.
- No new feature, layout, workflow, API, or business-logic change was made. Existing map functionality still requires a valid Maps key; only policy disclosure copy was updated.

## Google Play requirements and documents

- App configuration inspected: application ID `com.acubex.sahayak`, version `1.0.1+17`, target API 36, release signing configuration, and Firebase Android package match.
- Drafts created: [Privacy Policy](./privacy-policy.md), [Terms & Conditions](./terms-and-conditions.md), and [Release Notes](./release-notes.md).
- A public account-deletion page draft is available as [account-deletion.html](./account-deletion.html); it must be hosted at a stable HTTPS URL and entered in Play Console.
- A PDF copy of the audit and manual requirements is available as [play-store-release-audit.pdf](./play-store-release-audit.pdf).
- The drafts are not public URLs and are not legal approval. The production backend's published policy content may override the local fallback policy shown by the app.
- Complete the Play Console Data Safety form from the actual backend, SDK, and third-party provider behavior. The developer is responsible for accurate declarations.
- Firebase Messaging/Auth are present. Crashlytics and Analytics were not found in the app dependencies; neither was added because these services are not a Play publication prerequisite and enabling them changes data collection.

## Security fixes

- Release cleartext traffic disabled.
- Release-only `debugPrint` output suppression added.
- No actual Google Maps key was available to configure or embed. Supply one through a secure, package/signature-restricted configuration before testing map-dependent features.

## Build and signing status

- **ARM64 release APK:** Built successfully after the placeholder was removed (34.9 MB); APK v2 signature verified with one signer.
- **Release AAB:** Built successfully after the placeholder was removed (73.1 MB); JAR signature verification succeeded. The upload certificate is self-signed and has no timestamp; confirm the upload certificate and Play App Signing enrollment in Play Console.
- **Release manifest:** Merged APK manifest has `usesCleartextTraffic="false"` and no Maps API metadata placeholder.
- **Flutter analysis:** No issues found in the changed Dart files.
- **Flutter tests:** 79 passed; 5 failed. The same 5 failures reproduce when only the three affected test files are run: `legal_policy_content_test.dart`, `partner_add_service_test.dart`, and `payments_unavailable_test.dart` (missing expected policy/plan/payment text and widget interaction assertions). The policy test overrides published content, so it does not exercise the changed fallback copy. Investigate these failures before calling the app production-ready.
- **Build warning:** The `flutter_image_compress_common` plugin still applies Kotlin Gradle Plugin; Flutter warns future versions may require migration. It did not prevent these builds.
- Confirm the Play upload certificate and account ownership in Play Console. Never commit signing credentials.

## Manual steps remaining

1. Configure a Google Maps API key locally or in the protected build environment, restricted to `com.acubex.sahayak` and the release signing certificate; rebuild and test map-dependent flows.
2. Verify and publish the Privacy Policy, including Raju AI/Google Gemini processing, at a stable public HTTPS URL. Update the server-published policy content and its version/acceptance process as required.
3. Host [account-deletion.html](./account-deletion.html) at a public HTTPS URL, verify the email request path works, and enter the deletion URL in Play Console.
4. Complete and submit the Data Safety form based on all backend data, SDKs, and providers.
5. Resolve the Google Play Payments policy applicability for Sahayak subscriptions and paid Live Work access before release.
6. Run a production smoke test for every flow in the audit scope and confirm the current backend is healthy.
7. Complete the Play Console listing, content rating, app access instructions, privacy and deletion URLs, signing verification, and required review declarations.

## Reference policies

- [Google Play target API level requirements](https://developer.android.com/google/play/requirements/target-sdk)
- [Google Play Payments policy](https://support.google.com/googleplay/android-developer/answer/9858738?hl=en)
- [Google Play Data safety](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en)
- [Google Play User Data policy](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en)
- [Google Play account deletion requirements](https://support.google.com/googleplay/android-developer/answer/13327111?hl=en)
- [Google Play privacy policy requirements](https://support.google.com/googleplay/android-developer/answer/9859455?hl=en)
