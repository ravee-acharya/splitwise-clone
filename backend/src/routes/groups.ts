import { Router } from "express";
import { randomUUID } from "crypto";
import { z } from "zod";
import { prisma } from "../prisma";
import { authMiddleware, AuthedRequest } from "../middleware/auth";
import { computeNetBalances, simplifyDebts } from "../services/balances";

export const groupsRouter = Router();
groupsRouter.use(authMiddleware);

async function assertMember(groupId: string, userId: string) {
  const membership = await prisma.groupMember.findUnique({
    where: { userId_groupId: { userId, groupId } },
  });
  return !!membership;
}

const createGroupSchema = z.object({ name: z.string().min(1) });

groupsRouter.post("/", async (req: AuthedRequest, res) => {
  const parsed = createGroupSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  const group = await prisma.group.create({
    data: {
      name: parsed.data.name,
      createdBy: req.userId!,
      members: { create: { userId: req.userId! } },
    },
    include: { members: { include: { user: true } } },
  });
  res.status(201).json(group);
});

groupsRouter.get("/", async (req: AuthedRequest, res) => {
  const groups = await prisma.group.findMany({
    where: { members: { some: { userId: req.userId } } },
    include: { members: { include: { user: true } } },
    orderBy: { createdAt: "desc" },
  });
  res.json(groups);
});

groupsRouter.get("/:id", async (req: AuthedRequest, res) => {
  if (!(await assertMember(req.params.id, req.userId!))) {
    return res.status(403).json({ error: "Not a member of this group" });
  }
  const group = await prisma.group.findUnique({
    where: { id: req.params.id },
    include: { members: { include: { user: true } } },
  });
  if (!group) return res.status(404).json({ error: "Group not found" });
  res.json(group);
});

groupsRouter.get("/:id/balances", async (req: AuthedRequest, res) => {
  const groupId = req.params.id;
  if (!(await assertMember(groupId, req.userId!))) {
    return res.status(403).json({ error: "Not a member of this group" });
  }

  const [members, expenses, settlements] = await Promise.all([
    prisma.groupMember.findMany({ where: { groupId }, include: { user: true } }),
    prisma.expense.findMany({ where: { groupId }, include: { splits: true } }),
    prisma.settlement.findMany({ where: { groupId } }),
  ]);

  const netBalances = computeNetBalances({
    userIds: members.map((m) => m.userId),
    expenses: expenses.map((e) => ({
      paidById: e.paidById,
      amount: Number(e.amount),
      splits: e.splits.map((s) => ({ userId: s.userId, amountOwed: Number(s.amountOwed) })),
    })),
    settlements: settlements.map((s) => ({
      fromUserId: s.fromUserId,
      toUserId: s.toUserId,
      amount: Number(s.amount),
    })),
  });

  const simplified = simplifyDebts(netBalances);

  res.json({
    balances: netBalances.map((b) => {
      const member = members.find((m) => m.userId === b.userId);
      return { userId: b.userId, name: member?.user.name, net: b.net };
    }),
    simplifiedPayments: simplified,
  });
});

const inviteSchema = z.object({ email: z.string().email() });

groupsRouter.post("/:id/invite", async (req: AuthedRequest, res) => {
  const groupId = req.params.id;
  if (!(await assertMember(groupId, req.userId!))) {
    return res.status(403).json({ error: "Not a member of this group" });
  }
  const parsed = inviteSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  const invite = await prisma.invite.create({
    data: {
      token: randomUUID(),
      groupId,
      email: parsed.data.email,
      invitedBy: req.userId!,
      expiresAt: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
    },
  });
  res.status(201).json(invite);
});

groupsRouter.post("/join/:token", async (req: AuthedRequest, res) => {
  const invite = await prisma.invite.findUnique({ where: { token: req.params.token } });
  if (!invite) return res.status(404).json({ error: "Invite not found" });
  if (invite.expiresAt < new Date()) return res.status(410).json({ error: "Invite expired" });

  const existing = await prisma.groupMember.findUnique({
    where: { userId_groupId: { userId: req.userId!, groupId: invite.groupId } },
  });
  if (existing) return res.status(200).json({ groupId: invite.groupId, alreadyMember: true });

  await prisma.groupMember.create({ data: { userId: req.userId!, groupId: invite.groupId } });
  res.status(201).json({ groupId: invite.groupId, alreadyMember: false });
});
