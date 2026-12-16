# SAHAYAK Live Jobs

Live Jobs is a Flutter feature package used by the main SAHAYAK app. It keeps
the existing screens and visual style while loading listings, assignments,
notifications, and summaries from the authenticated backend. The feature does
not include demo jobs or a mock repository.

## Run the integrated web app

From the repository root in PowerShell:

```powershell
Set-Location .\sahayak
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8080/api/v1
```

Set `API_BASE_URL` to the reachable API gateway URL for your environment. The
main app supplies the logged-in user's bearer token through its existing API
client. Running this package by itself does not configure authentication or a
backend client; it displays an explicit configuration error rather than sample
content.

## Backend

The Spring Boot `live-jobs-service` persists jobs, assignments, notifications,
and safety reports in PostgreSQL. Flyway creates the schema and seeds only the
category catalogue. The API gateway routes `/api/v1/live-jobs/**` to the
service through `LIVE_JOBS_URL`.

The service uses these environment variables:

| Variable | Purpose |
|---|---|
| `SERVER_PORT` | Service port; defaults to `8086` |
| `DB_URL` | PostgreSQL JDBC URL; defaults to local `sahayak_live_jobs` |
| `DB_USERNAME` / `DB_PASSWORD` | Database credentials |
| `JWT_SECRET` | Shared HS256 JWT signing secret |
| `INTERNAL_TOKEN` | Service-to-service auth profile lookup token |
| `AUTH_URL` | Auth service base URL; defaults to `http://localhost:8081` |
| `CATALOGUE_URL` | Catalogue service base URL; defaults to `http://localhost:8082` |
| `LIVE_JOBS_URL` | Gateway route target; defaults to `http://localhost:8086` |

Configure secrets through the deployment environment; do not commit them.
The service depends on PostgreSQL, the auth service, and the catalogue service.

## API

All endpoints are under `/api/v1/live-jobs` and use the standard
`{success, data, message}` response envelope.

| Method | Path | Purpose |
|---|---|---|
| `GET` | `/categories` | Active job categories |
| `GET` | `?lat=&lng=&radiusKm=&search=&filter=` | Discover open jobs |
| `GET` | `/{id}` | Job details |
| `POST` | `/` | Create a job as a customer |
| `GET` | `/my-posted` | Customer's jobs and counts |
| `POST` | `/{id}/cancel` | Cancel an owned job |
| `GET` | `/{id}/applicants` | Workers assigned to an owned job |
| `POST` | `/{id}/accept` | Accept an open job as a worker |
| `GET` | `/my-work` | Worker's assignments |
| `POST` | `/assignments/{id}/complete` | Mark an assignment complete |
| `GET` | `/earnings` | Estimate from assignment rates and duration |
| `GET` | `/worker-billing` | Billing configuration and invoice summary |
| `GET` | `/notifications` | Current user's notifications |
| `POST` | `/notifications/read-all` | Mark current user's notifications read |
| `POST` | `/report` | Create a safety report for a job or associated user |

Role and ownership checks are enforced by the service as well as by the app's
route guards. Worker acceptance is protected against duplicate and
over-capacity assignments.

## Billing behavior

Platform billing is not configured. The service reports billing as disabled,
returns zero platform charges and no invoices, and the UI does not offer a
payment action. Estimated job earnings are separate from platform charges;
direct client-to-worker payments are not processed or tracked by this feature.

## Validation

From the repository root:

```powershell
Set-Location .\sahayak_live_jobs
flutter analyze
flutter test
```

Backend tests:

```powershell
mvn -f backend\pom.xml -pl live-jobs-service,auth-service -am test
```
