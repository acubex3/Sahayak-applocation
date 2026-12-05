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
