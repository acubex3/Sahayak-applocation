# Release notes — Sahayak 1.0.1 (version code 17)

## Android release preparation

- Disabled cleartext network traffic in the release manifest while preserving it for debug and profile builds.
- Suppressed Flutter `debugPrint` output in release mode only.
- Removed the invalid Google Maps API key placeholder; map-dependent features require a valid restricted key.
- Added Raju AI data-processing disclosure to the local Privacy Policy fallback.
- No new feature, screen, workflow, API, or business-logic changes.

## Release status

These notes describe release-hardening changes. They do not indicate that the app has been approved by Google Play or that manual publication requirements have been completed.
