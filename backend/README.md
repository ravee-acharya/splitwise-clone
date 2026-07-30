# Splitwise Clone — Backend

Node.js + Express + Prisma + PostgreSQL API for the SplitEasy app.

## Setup

1. Install [Node.js 20+](https://nodejs.org/) and PostgreSQL (or run Postgres via Docker).
2. Copy the env file and fill in your database credentials:
   ```bash
   cp .env.example .env
   ```
3. Install dependencies:
   ```bash
   npm install
   ```
4. Run the initial migration (creates all tables):
   ```bash
   npm run prisma:migrate
   ```
5. Start the dev server:
   ```bash
   npm run dev
   ```
   The API listens on `http://localhost:4000` by default (`PORT` in `.env`).

## Testing

```bash
npm test
```

Runs unit tests for the split-calculation and debt-simplification logic (`src/services/*.test.ts`).

## API overview

- `POST /auth/signup`, `POST /auth/login`
- `GET/PUT /users/me`
- `GET/POST /groups`, `GET /groups/:id`
- `POST /groups/:id/invite`, `POST /groups/join/:token`
- `GET/POST /groups/:id/expenses`, `PUT/DELETE /groups/:id/expenses/:expenseId`
- `GET /groups/:id/balances` — net balances + simplified settle-up payments
- `GET/POST /groups/:id/settlements`

All routes except `/auth/*` and `/health` require `Authorization: Bearer <jwt>`.
