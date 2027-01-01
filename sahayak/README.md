# SAHAYAK — Multi-Service Marketplace (Flutter)

**Every Skill. Every Service. One Platform.**

SAHAYAK connects customers with nearby verified service professionals (electricians, plumbers, carpenters, cleaners, AC technicians, drivers, tutors, and more) across a two-sided Customer & Sahayak Partner experience.

---

## 1. Technologies Used
- **Framework**: Flutter (Dart `>=3.5.0 <4.0.0`, Material 3, Roboto system typography)
- **State Management**: `flutter_riverpod` (`^2.6.1`)
- **Navigation**: `go_router` (`^14.6.2`) with role-guarded Guest, Customer, and Partner shells
- **Media & Cropping**: `image_picker`, `image_cropper` (circular crop), `flutter_image_compress`, `file_picker` (`^13.4.1`)
- **Payments**: `razorpay_flutter` (`^1.3.7`) with backend order & HMAC signature verification
- **Location & Maps**: `geolocator`, `google_maps_flutter`
- **Connectivity & Device**: `connectivity_plus` (with real DNS reachability probe), `package_info_plus`, `url_launcher`, `shared_preferences`, `permission_handler`

---

## 2. Folder Structure

```text
lib/
├── main.dart                     # App entry point (ProviderScope + SahayakApp)
├── app/
│   ├── app.dart                  # MaterialApp.router & global text scaling clamp
│   ├── router.dart               # Barrel export for centralized routing
│   ├── config/
│   │   └── app_config.dart       # Environment, API base URL, Razorpay key, timeouts
│   └── routes/
│       ├── route_names.dart      # Centralized route constants & path builders
│       └── app_routes.dart       # GoRouter configuration & role guards
├── core/
│   ├── constants/
│   │   └── app_constants.dart    # App name, commission defaults, limits, support info
│   ├── errors/
│   │   └── app_exceptions.dart   # Typed exceptions (Network, Auth, Booking, Server)
│   ├── network/
│   │   ├── api_client.dart       # Centralized HTTP client & AuthTokenManager
│   │   ├── api_endpoints.dart    # Spring Boot REST endpoint constants
│   │   └── api_response.dart     # Generic ApiResponse<T> & PaginatedResponse<T>
│   ├── services/                 # Media, permissions, connectivity, calling, Razorpay, prefs
│   ├── theme/                    # AppColors, AppTheme (Roboto), AppText & spacing tokens
│   ├── utils/                    # Formatting helpers (currency, dates, phone masking)
│   ├── validators/               # Email, Indian mobile, password strength validators
│   └── widgets/                  # Reusable buttons, cards, dialogs, skeletons, nav bar
├── data/
│   ├── models.dart               # Domain models (Booking, Sahayak, Subscription, etc.)
│   ├── repository.dart           # SahayakRepository contract
│   ├── providers.dart            # Core Riverpod providers (session, API client, repos)
│   ├── app_data_providers.dart   # Feature providers (subscriptions, payments, slots, etc.)
│   ├── booking_store.dart          # Booking lifecycle state machine & OTP rules
│   ├── faq_content.dart          # Static FAQ copy
│   └── signup.dart               # 3-step Sahayak partner registration state
└── features/                     # Feature modules (auth, booking, bookings, favourites,
                                  # home, notifications, onboarding, partner, payments,
                                  # profile, sahayak, search, shell, signup, splash, support)
```

---

## 3. Setup & Running

### Install Dependencies
```bash
flutter create . --org com.sahayak --project-name sahayak --platforms android
python tool/configure_android.py
flutter pub get
```

### Run the App (Development)
```bash
flutter run
```

### Run with Live Backend / Razorpay Public Key
```bash
flutter run --dart-define=APP_ENV=staging --dart-define=API_BASE_URL=https://staging-api.sahayak.app/api/v1 --dart-define=RAZORPAY_KEY_ID=rzp_test_your_key
```

### Firebase Phone Authentication

Before testing phone sign-in, enable **Phone** in Firebase Console under
Authentication > Sign-in method. Register the Android package
`com.acubex.sahayak` and add the SHA-1 and SHA-256 fingerprints for both the
debug certificate and the release signing certificate. Download the matching
`google-services.json` into `android/app/`, then test the verification flow on
a real Android device with Google Play services.

Firebase may display a reCAPTCHA or Play Integrity challenge when automatic
verification is unavailable. The app shows progress and retryable errors, but
the challenge itself is controlled by Firebase; use device logs from a failed
attempt to diagnose provider-specific failures. Never share signing private
keys or Firebase service-account credentials.

The Android app has no third-party advertising SDK, but it can display
admin-managed promotional/advertising banners. Declare that the app contains
ads in Play Console when those placements are enabled.

---

## 4. Building a Release APK / App Bundle
```bash
# Production ARM64 APK (the release default is production unless overridden)
flutter build apk --release --target-platform android-arm64 --dart-define=APP_ENV=prod --dart-define=API_BASE_URL=https://54-253-204-153.sslip.io/api/v1

# Split APKs per CPU architecture (~20–25 MB each)
flutter build apk --release --split-per-abi

# Play Store App Bundle (.aab)
flutter build appbundle --release --obfuscate --split-debug-info=build/app/outputs/symbols --dart-define=APP_ENV=prod --dart-define=API_BASE_URL=https://54-253-204-153.sslip.io/api/v1
```
Output APK location: `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (or `app-release.apk` without `--split-per-abi`).

### Play Store Upload Prerequisites

- Sahayak and Live Work digital access plans currently use Razorpay to preserve
  the existing checkout flow. Google Play may reject a release that charges
  through Razorpay for digital in-app access; resolve this before Play submission.
- Deploy the updated booking, live-jobs, and notifications services and apply
  their database migrations before relying on the related backend changes.
- Publish `admin-web/public/delete-account.html` at a public HTTPS URL and enter
  that URL in Play Console. The page is not public until the admin website is
  deployed to a domain you control.
- Booking payments and digital access plans currently use Razorpay.

---

## 5. Common Maintenance Tasks

### Change Application Colors & Fonts
- **Colors**: Edit `lib/core/theme/app_colors.dart` (`AppColors.primary`, `AppColors.bg`, `AppColors.accent`, etc.).
- **Fonts & Text Sizes**: Edit `lib/core/theme/app_theme.dart` and `lib/core/theme/app_tokens.dart` (`AppText`).

### Add a New Screen
1. Create the screen widget under `lib/features/<feature>/`.
2. Add the route constant (and builder if parameterized) to `lib/app/routes/route_names.dart`.
3. Register the `GoRoute` in `lib/app/routes/app_routes.dart` (and update `_isCustomerOnly` / `_isPartnerOnly` guards if role-restricted).
4. Navigate with `context.push(RouteNames.yourRoute)`.

### Add a New Feature
1. Add domain models in `lib/data/models.dart` (or feature-local `models/`).
2. Add Riverpod state/notifier in `lib/data/app_data_providers.dart` or `lib/features/<feature>/`.
3. Add endpoint constants in `lib/core/network/api_endpoints.dart`.
4. Build the UI under `lib/features/<feature>/` using shared widgets from `lib/core/widgets/`.

### Connect a New Backend API
See `docs/API_GUIDE.md` for full instructions on implementing `SahayakRepository` using `apiClientProvider` (`ApiClient`).

### Update Dependencies
```bash
flutter pub outdated
flutter pub upgrade
flutter analyze
flutter test
```
