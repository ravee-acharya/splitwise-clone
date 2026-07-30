# SplitEasy — Splitwise-style expense splitter

Two independent projects:

- `backend/` — Node.js + Express + Prisma + PostgreSQL API (auth, groups, expenses, balances, settlements)
- `mobile/` — Flutter app (iOS + Android)

See each folder's README for setup. Quick start, in order:

1. **Backend**
   ```bash
   cd backend
   cp .env.example .env   # then edit DATABASE_URL / JWT_SECRET
   npm install
   npm run prisma:migrate
   npm test                # unit tests for split + debt-simplification logic
   npm run dev              # http://localhost:4000
   ```
2. **Mobile**
   ```bash
   cd mobile
   flutter create . --project-name spliteasy --org com.spliteasy
   flutter pub get
   flutter run
   ```

## Verification status

This project was scaffolded in an environment without Node.js or the Flutter
SDK installed, so `npm install`/`npm test` and `flutter create`/`flutter run`
could not be executed here. All backend and Flutter source files were written
by hand and reviewed for correctness, but you should run the steps above
locally to install dependencies and do the actual end-to-end walkthrough:
signup → create group → add expenses (equal/exact/percent splits) → check
balances → settle up.
