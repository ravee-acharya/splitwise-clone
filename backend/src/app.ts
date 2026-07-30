import express from "express";
import cors from "cors";
import { authRouter } from "./routes/auth";
import { usersRouter } from "./routes/users";
import { groupsRouter } from "./routes/groups";
import { expensesRouter } from "./routes/expenses";
import { settlementsRouter } from "./routes/settlements";

export function createApp() {
  const app = express();
  app.use(cors());
  app.use(express.json());

  app.get("/health", (_req, res) => res.json({ ok: true }));

  app.use("/auth", authRouter);
  app.use("/users", usersRouter);
  app.use("/groups", groupsRouter);
  app.use("/groups/:id/expenses", expensesRouter);
  app.use("/groups/:id/settlements", settlementsRouter);

  return app;
}
