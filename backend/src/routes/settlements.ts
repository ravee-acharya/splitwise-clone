import { Router } from "express";
import { z } from "zod";
import { prisma } from "../prisma";
import { authMiddleware, AuthedRequest } from "../middleware/auth";

export const settlementsRouter = Router({ mergeParams: true });
settlementsRouter.use(authMiddleware);

async function assertMember(groupId: string, userId: string) {
  const membership = await prisma.groupMember.findUnique({
    where: { userId_groupId: { userId, groupId } },
  });
  return !!membership;
}

const createSettlementSchema = z.object({
  fromUserId: z.string(),
  toUserId: z.string(),
  amount: z.number().positive(),
});

settlementsRouter.get("/", async (req: AuthedRequest, res) => {
  const groupId = req.params.id;
  if (!(await assertMember(groupId, req.userId!))) {
    return res.status(403).json({ error: "Not a member of this group" });
  }
  const settlements = await prisma.settlement.findMany({
    where: { groupId },
    orderBy: { date: "desc" },
  });
  res.json(settlements);
});

settlementsRouter.post("/", async (req: AuthedRequest, res) => {
  const groupId = req.params.id;
  if (!(await assertMember(groupId, req.userId!))) {
    return res.status(403).json({ error: "Not a member of this group" });
  }
  const parsed = createSettlementSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

  const settlement = await prisma.settlement.create({
    data: { groupId, ...parsed.data },
  });
  res.status(201).json(settlement);
});
