# SAHAYAK Admin Portal (React + Vite + TypeScript)

Complete frontend implementation for the SAHAYAK Admin & Staff Control Center, built with React, Vite, TypeScript, Tailwind CSS, Recharts, Lucide React, React Hook Form, Zod, and React Router.

## Quick Start

```bash
npm install
npm run dev
```

## Backend integration
1. Copy `.env.example` to `.env`
2. Set `VITE_API_BASE_URL` to the admin API URL (e.g., `http://localhost:8080/api/v1/admin`).
3. Sign in with an administrator or staff account created by the backend.

The dashboard, partner verification, bookings, support tickets, staff, audit log and notification broadcast use the admin API. Screens without backend support are marked unavailable; demo roles and simulated records are not shown. Custom role policies and notification history are not supported. Use HTTPS for deployed portals and APIs.

The Super Admin APIs also support customer and Sahayak account creation/profile editing/deletion, configurable subscription tiers, policy drafts/publications, Home Banner management, notification delivery history, and Live Work category imports (PDF, TXT, CSV, TSV, or JSON; 5 MB maximum).

### Published content and plan contract

`GET /api/v1/content-policies` returns only published documents as `{ id, title, content, version, publishedAt }`. Draft edits are stored separately and remain hidden until explicitly published. `GET /api/v1/partner/subscription-plans` preserves the existing `type` and `price` fields and adds `label` and `durationDays`; only enabled published tiers are returned. The Flutter legal/help content currently uses local static sources, so the mobile client must consume these APIs to replace its static copy; no mobile screens were changed in this admin/backend scope.

For production, copy `production.env.example` to `.env.production` before building. It points the portal at the existing HTTPS API host. The CloudFront distribution, TLS certificate, DNS-only Cloudflare CNAME, and API CORS are configured for `https://admin.sahayakservice.com`.

### Razorpay configuration

Admin Settings does not expose the Razorpay Key ID; it is fixed in the admin-service source configuration and supplied through the existing runtime-config API. Super Admins can replace the Key Secret through the password-only field; it is encrypted by the backend and never returned to the web or mobile client. The current source prefers an encrypted Admin-saved secret, with `RAZORPAY_KEY_SECRET` as a fallback. `RAZORPAY_WEBHOOK_SECRET` is optional for checkout but required to verify incoming webhooks. The admin service does not fetch values directly from AWS Parameter Store. The currently running production image predates the new secret precedence; until it is redeployed, remove the old environment override and recreate the Admin service after saving a replacement secret in Admin Settings.
