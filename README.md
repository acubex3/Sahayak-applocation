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

`render.yaml` is a Render Blueprint. It defines the backend services and four Postgres databases (one per service), plus the Flutter web and admin static sites. Only `sahayak-gateway` is public. The other services and databases use Render's private network.

1. In Render, choose New > Blueprint and connect this repo on the branch for the environment (`QA` or `prod`).
2. Fill in the `sync: false` values in the dashboard: `DB_URL` per service (`jdbc:postgresql://<internal-host>:5432/<db>`), `JWT_SECRET` and `INTERNAL_TOKEN` (the same value for every service that uses them), `ADMIN_BOOTSTRAP_*`, `CORS_ALLOWED_ORIGINS`, `VITE_API_BASE_URL`, and `API_BASE_URL`.
3. Each service's `DB_USERNAME` and `DB_PASSWORD` come from its database automatically.
4. Known gap for v1: partner photo uploads are stored on the local disk (`UPLOAD_DIR`). Render's container disks are ephemeral, so move uploads to object storage before relying on them.
