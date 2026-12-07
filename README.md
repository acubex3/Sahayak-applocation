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

## Hosting (Render)

`render.yaml` is a Render Blueprint for the free tier (no card required). It defines six backend web services, one free Postgres database (`sahayak-db`), plus the Flutter web and admin static sites. Every backend service is public, and services call each other over their `https://<name>.onrender.com` URLs. Each service uses its own schema in the shared database (`currentSchema=auth`, `catalogue`, `notifications`, `booking`, `admin`).

Free-tier limits: free web services sleep after 15 minutes idle, the free database expires after 30 days, and free instances have limited memory for six JVMs.

1. In Render, choose New > Blueprint and connect this repo on the branch for the environment (`QA` or `prod`).
2. Fill in the `sync: false` values in the dashboard: `DB_URL` per service (`jdbc:postgresql://<db-internal-host>:5432/sahayak?currentSchema=<schema>`), `JWT_SECRET` and `INTERNAL_TOKEN` (the same value for every service that uses them), `ADMIN_BOOTSTRAP_*`, `CORS_ALLOWED_ORIGINS`.
3. Each service's `DB_USERNAME` and `DB_PASSWORD` come from `sahayak-db` automatically. The frontend API URLs are set in `render.yaml` and assume the default service names. If Render adds a suffix to a name, update the URLs.
4. Known gap for v1: partner photo uploads are stored on the local disk (`UPLOAD_DIR`). Render's container disks are ephemeral, so move uploads to object storage before relying on them.
