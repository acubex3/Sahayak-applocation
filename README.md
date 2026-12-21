# Sahayak

Monorepo for the Sahayak home-services platform.

| Folder | What it is |
| --- | --- |
| `sahayak/` | Flutter app for customers and partners (Android, web) |
| `backend/` | Spring Boot microservices on PostgreSQL: auth, catalogue, booking, notifications, admin, API gateway |
| `admin-web/` | React admin portal |

## Branches

| Branch | Purpose | Deploys to |
| --- | --- | --- |
| `prod` | Released code only. Default branch. | Production |
| `QA` | Release candidate under test | QA environment |
| `dev` | Integration branch for active work | Development environment |

Flow: feature branch → PR into `dev` → promote `dev` to `QA` → promote `QA` to `prod`. Never commit directly to `prod` or `QA`. Hotfixes branch from `prod` and merge back into `dev`.

## Secrets

Never commit credentials, keystores, or `.env` files. Config comes from environment variables. See `sahayak/.env.example` and each service's `application.yml`. Keystores and `key.properties` stay on the build machine.

## Local setup

- Backend: `mvn -f backend/<service>/pom.xml spring-boot:run` (needs `DB_PASSWORD`, `JWT_SECRET`, `INTERNAL_TOKEN`)
- Admin portal: `cd admin-web && npm install && npm run dev`
- Flutter app: `cd sahayak && flutter pub get && flutter run`

## Booking API rollout

New price-agreement bookings send `priceAgreementEnabled: true` and
`expectedServiceAmount`, the service price shown to the customer. The backend
rejects changed prices so the customer can review the latest rate. Partners
must use an updated app to review and accept these bookings; older clients
cannot create new price-agreement bookings or accept them without a version.
Coordinate client upgrades and partner rate approvals before deploying this API.
An admin proposes each service price in Sahayak Management; the partner must
approve it in Services & Prices before customers can book. Partners also need
an active complimentary access grant to accept price-agreement bookings while
paid subscriptions are unavailable.

Partner signup uploads the selected profile photo after creating the account.
Approved partners' photos are publicly viewable in the marketplace; keep
`UPLOAD_DIR` on persistent storage. Existing photos that were never uploaded
must be added again from the partner profile. Signup ID documents are not yet
uploaded and must not be treated as verified.

## Hosting (Render)

`render.yaml` is a Render Blueprint for the free tier (no card required). It defines six backend web services, one free Postgres database (`sahayak-db`), plus the Flutter web and admin static sites. Every backend service is public, and services call each other over their `https://<name>.onrender.com` URLs. Each service uses its own schema in the shared database (`currentSchema=auth`, `catalogue`, `notifications`, `booking`, `admin`).

Free-tier limits: free web services sleep after 15 minutes idle, the free database expires after 30 days, and free instances have limited memory for six JVMs.

1. In Render, choose New > Blueprint and connect this repo on the branch for the environment (`QA` or `prod`).
2. Fill in the `sync: false` values in the dashboard: `DB_URL` per service (`jdbc:postgresql://<db-internal-host>:5432/sahayak?currentSchema=<schema>`), `JWT_SECRET` and `INTERNAL_TOKEN` (the same value for every service that uses them), `ADMIN_BOOTSTRAP_*`, `CORS_ALLOWED_ORIGINS`.
3. Each service's `DB_USERNAME` and `DB_PASSWORD` come from `sahayak-db` automatically. The frontend API URLs are set in `render.yaml` and assume the default service names. If Render adds a suffix to a name, update the URLs.
4. Known gap for v1: partner photo uploads are stored on the local disk (`UPLOAD_DIR`). Render's container disks are ephemeral, so move uploads to object storage before relying on them.

## Raju AI (Google Gemini)

The authenticated booking-service endpoint `POST /api/v1/assistant/raju/chat`
uses Gemini 3.6 Flash by default and switches to Gemini 3.8 Flash when the
primary model has a transient provider failure or returns no answer. Each
provider request is bounded so that both attempts fit within the mobile
client's request timeout. Set `RAJU_AI_FALLBACK_MODEL_ID` to override the
fallback model. Raju remains disabled unless
`RAJU_AI_ENABLED=true` and the backend has `RAJU_AI_API_KEY` configured as a
server-side secret. `RAJU_AI_MODEL_ID` can override the default model. The API
key is sent only in the backend's provider request header; never place it in
the app, repository, or chat.

Raju sends the current message, up to four recent AI-only chat exchanges, and,
only when the user explicitly attaches one, a JPEG or PNG photo (maximum 5 MB)
to Gemini. Chat context is kept in memory in the open screen and is not
persistent; account lookup answers are not added to AI history. Account data,
identifiers, attachment names, and videos are not sent to the model. Existing
account lookups, app navigation, and safety-critical household guidance remain
local or use their existing authenticated APIs. If the AI endpoint is disabled
or unavailable, the app explains that rather than silently presenting an AI
answer.

## Data protection (DPDP Act 2023)

Implemented in code: consent and policy version recorded at sign-up (`terms_accepted_at`, `policy_version`), 18+ age gate, account data export, nominee, privacy requests and grievances (7-day response), account erasure after a 7-day grace period (auth, booking and notifications), OTP purge after one day, and 8-year retention of completed or cancelled bookings without personal contact data.

Before launch, the operator must still do the following:

- **Breach runbook.** When a personal data breach is found: contain the incident and preserve logs; assess the affected users and data; notify the Data Protection Board of India without delay and within the time set by the Rules (currently 72 hours, to be confirmed by counsel); notify affected users; record the breach and actions taken.
- **Vendor agreements.** Put a data processing agreement or equivalent terms in place with the hosting provider, SMS and email providers, Google (sign-in), and Razorpay (payments). Confirm the hosting region.
- **Grievance officer.** Publish a named contact and keep the `privacy@sahayak.app` mailbox monitored.
- **Secrets.** Rotate the database password and Google client secrets before hosting. Never commit them.
- **Legal review.** Have counsel confirm the interpretation of the Act and Rules. The DPDP practical guide is a secondary source.
