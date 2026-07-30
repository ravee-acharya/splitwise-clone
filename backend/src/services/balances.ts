export interface NetBalance {
  userId: string;
  net: number; // positive = is owed money, negative = owes money
}

export interface SimplifiedPayment {
  fromUserId: string;
  toUserId: string;
  amount: number;
}

const EPSILON = 0.005;

/**
 * Greedy min-cash-flow: repeatedly match the largest debtor with the largest
 * creditor until all balances settle. Minimizes the number of transactions
 * needed to zero out a group's net balances.
 */
export function simplifyDebts(balances: NetBalance[]): SimplifiedPayment[] {
  const debtors = balances
    .filter((b) => b.net < -EPSILON)
    .map((b) => ({ userId: b.userId, amount: -b.net }))
    .sort((a, b) => b.amount - a.amount);

  const creditors = balances
    .filter((b) => b.net > EPSILON)
    .map((b) => ({ userId: b.userId, amount: b.net }))
    .sort((a, b) => b.amount - a.amount);

  const payments: SimplifiedPayment[] = [];
  let i = 0;
  let j = 0;

  while (i < debtors.length && j < creditors.length) {
    const debtor = debtors[i];
    const creditor = creditors[j];
    const amount = Math.min(debtor.amount, creditor.amount);

    payments.push({
      fromUserId: debtor.userId,
      toUserId: creditor.userId,
      amount: Math.round(amount * 100) / 100,
    });

    debtor.amount -= amount;
    creditor.amount -= amount;

    if (debtor.amount <= EPSILON) i++;
    if (creditor.amount <= EPSILON) j++;
  }

  return payments;
}

export interface ExpenseForBalance {
  paidById: string;
  amount: number;
  splits: { userId: string; amountOwed: number }[];
}

export interface SettlementForBalance {
  fromUserId: string;
  toUserId: string;
  amount: number;
}

/**
 * Net balance per user = (total they paid for expenses) - (total they owe
 * across all expense splits) + (settlements they paid out) - (settlements
 * they received). Positive means the group owes them money.
 */
export function computeNetBalances(params: {
  userIds: string[];
  expenses: ExpenseForBalance[];
  settlements: SettlementForBalance[];
}): NetBalance[] {
  const net = new Map<string, number>(params.userIds.map((id) => [id, 0]));

  for (const expense of params.expenses) {
    net.set(expense.paidById, (net.get(expense.paidById) ?? 0) + expense.amount);
    for (const split of expense.splits) {
      net.set(split.userId, (net.get(split.userId) ?? 0) - split.amountOwed);
    }
  }

  for (const settlement of params.settlements) {
    net.set(settlement.fromUserId, (net.get(settlement.fromUserId) ?? 0) + settlement.amount);
    net.set(settlement.toUserId, (net.get(settlement.toUserId) ?? 0) - settlement.amount);
  }

  return Array.from(net.entries()).map(([userId, netAmount]) => ({
    userId,
    net: Math.round(netAmount * 100) / 100,
  }));
}
