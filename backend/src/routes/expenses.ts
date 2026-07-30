import { Router } from "express";
import { z } from "zod";
import { prisma } from "../prisma";
import { authMiddleware, AuthedRequest } from "../middleware/auth";
import { computeSplits } from "../services/splits";

export const expensesRouter = Router({ mergeParams: true });
expensesRouter.use(authMiddleware);

async function assertMember(groupId: string, userId: string) {
  const membership = await prisma.groupMember.findUnique({
    where: { userId_groupId: { userId, groupId } },
  });
  return !!membership;
}

const participantSchema = z.object({ userId: z.string(), value: z.number().optional() });

const createExpenseSchema = z.object({
  description: z.string().min(1),
  amount: z.number().positive(),
  currency: z.string().default("USD"),
  category: z.string().default("General"),
  splitType: z.enum(["EQUAL", "EXACT", "PERCENT"]).default("EQUAL"),
  paidById: z.string(),
  date: z.string().datetime().optional(),
  participants: z.array(participantSchema).min(1),
});

expensesRouter.get("/", async (req: AuthedRequest, res) => {
  const groupId = req.params.id;
  if (!(await assertMember(groupId, req.userId!))) {
    return res.status(403).json({ error: "Not a member of this group" });
  }
  const expenses = await prisma.expense.findMany({
    where: { groupId },
    include: { splits: true, paidBy: true, createdBy: true },
    orderBy: { date: "desc" },
  });
  res.json(expenses);
});

expensesRouter.post("/", async (req: AuthedRequest, res) => {
  const groupId = req.params.id;
  if (!(await assertMember(groupId, req.userId!))) {
    return res.status(403).json({ error: "Not a member of this group" });
  }
  const parsed = createExpenseSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });
  const data = parsed.data;

  let computedSplits;
  try {
    computedSplits = computeSplits(data.splitType, data.amount, data.participants);
  } catch (err) {
    return res.status(400).json({ error: (err as Error).message });
  }

  const expense = await prisma.expense.create({
    data: {
      groupId,
      description: data.description,
      amount: data.amount,
      currency: data.currency,
      category: data.category,
      splitType: data.splitType,
      paidById: data.paidById,
      createdById: req.userId!,
      date: data.date ? new Date(data.date) : undefined,
      splits: { create: computedSplits.map((s) => ({ userId: s.userId, amountOwed: s.amountOwed })) },
    },
    include: { splits: true },
  });
  res.status(201).json(expense);
});

const updateExpenseSchema = createExpenseSchema.partial().extend({
  description: z.string().min(1).optional(),
});

expensesRouter.put("/:expenseId", async (req: AuthedRequest, res) => {
  const groupId = req.params.id;
  if (!(await assertMember(groupId, req.userId!))) {
    return res.status(403).json({ error: "Not a member of this group" });
  }
  const existing = await prisma.expense.findUnique({ where: { id: req.params.expenseId } });
  if (!existing || existing.groupId !== groupId) {
    return res.status(404).json({ error: "Expense not found" });
  }

  const parsed = updateExpenseSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });
  const data = parsed.data;

  const amount = data.amount ?? Number(existing.amount);
  const splitType = data.splitType ?? existing.splitType;

  let updateData: Record<string, unknown> = {
    description: data.description ?? existing.description,
    amount,
    currency: data.currency ?? existing.currency,
    category: data.category ?? existing.category,
    splitType,
    paidById: data.paidById ?? existing.paidById,
    date: data.date ? new Date(data.date) : undefined,
  };

  if (data.participants) {
    let computedSplits;
    try {
      computedSplits = computeSplits(splitType as "EQUAL" | "EXACT" | "PERCENT", amount, data.participants);
    } catch (err) {
      return res.status(400).json({ error: (err as Error).message });
    }
    await prisma.expenseSplit.deleteMany({ where: { expenseId: existing.id } });
    updateData.splits = { create: computedSplits.map((s) => ({ userId: s.userId, amountOwed: s.amountOwed })) };
  }

  const expense = await prisma.expense.update({
    where: { id: existing.id },
    data: updateData,
    include: { splits: true },
  });
  res.json(expense);
});

expensesRouter.delete("/:expenseId", async (req: AuthedRequest, res) => {
  const groupId = req.params.id;
  if (!(await assertMember(groupId, req.userId!))) {
    return res.status(403).json({ error: "Not a member of this group" });
  }
  const existing = await prisma.expense.findUnique({ where: { id: req.params.expenseId } });
  if (!existing || existing.groupId !== groupId) {
    return res.status(404).json({ error: "Expense not found" });
  }
  await prisma.expense.delete({ where: { id: existing.id } });
  res.status(204).send();
});
