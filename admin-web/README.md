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
