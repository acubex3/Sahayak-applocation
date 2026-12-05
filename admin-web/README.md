# SAHAYAK Admin Portal (React + Vite + TypeScript)

Complete frontend implementation for the SAHAYAK Admin & Staff Control Center, built with React, Vite, TypeScript, Tailwind CSS, Recharts, Lucide React, React Hook Form, Zod, and React Router.

## Quick Start

```bash
npm install
npm run dev
```

## Demo Accounts (Frontend Simulation Only)
On the `/login` screen, you can sign in with any of the 8 pre-configured demo accounts:
- **Super Admin** (`vikram.rao@sahayak.app`) — Full access + multi-workspace switcher
- **Help & Support** (`neha.support@sahayak.app`)
- **Booking Manager** (`rohan.bookings@sahayak.app`)
- **Verification Executive** (`kavita.verify@sahayak.app`)
- **Refund Manager** (`karan.finance@sahayak.app`)
- **Technical Manager** (`arjun.tech@sahayak.app`)
- **Customer Relationship Manager** (`priya.crm@sahayak.app`)
- **Operations Manager** (`siddharth.ops@sahayak.app`)

## Future Spring Boot Integration
1. Copy `.env.example` to `.env`
2. Set `VITE_API_BASE_URL` to your Spring Boot backend URL (e.g., `http://localhost:8080/api/admin`)
3. Set `VITE_USE_MOCK_API=false`
4. All UI screens consume data through `src/services/repositories/*`, which delegate to `src/services/api/httpClient.ts` when `USE_MOCK_API` is `false`.
