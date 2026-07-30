import { describe, expect, it } from "vitest";
import { computeNetBalances, simplifyDebts } from "./balances";

describe("computeNetBalances", () => {
  it("credits the payer and debits each participant's share", () => {
    const balances = computeNetBalances({
      userIds: ["a", "b", "c"],
      expenses: [
        {
          paidById: "a",
          amount: 90,
          splits: [
            { userId: "a", amountOwed: 30 },
            { userId: "b", amountOwed: 30 },
            { userId: "c", amountOwed: 30 },
          ],
        },
      ],
      settlements: [],
    });

    expect(balances.find((b) => b.userId === "a")?.net).toBe(60);
    expect(balances.find((b) => b.userId === "b")?.net).toBe(-30);
    expect(balances.find((b) => b.userId === "c")?.net).toBe(-30);
  });

  it("applies settlements to reduce balances", () => {
    const balances = computeNetBalances({
      userIds: ["a", "b"],
      expenses: [],
      settlements: [{ fromUserId: "b", toUserId: "a", amount: 30 }],
    });
    expect(balances.find((b) => b.userId === "a")?.net).toBe(-30);
    expect(balances.find((b) => b.userId === "b")?.net).toBe(30);
  });
});

describe("simplifyDebts", () => {
  it("produces zero payments when already settled", () => {
    expect(simplifyDebts([{ userId: "a", net: 0 }])).toEqual([]);
  });

  it("matches a single debtor to a single creditor", () => {
    const payments = simplifyDebts([
      { userId: "a", net: 60 },
      { userId: "b", net: -30 },
      { userId: "c", net: -30 },
    ]);
    expect(payments).toHaveLength(2);
    const total = payments.reduce((sum, p) => sum + p.amount, 0);
    expect(total).toBeCloseTo(60);
    for (const p of payments) expect(p.toUserId).toBe("a");
  });

  it("minimizes transaction count across three unbalanced parties", () => {
    // a owes 50, b owes 20, c is owed 70 -> should resolve in 2 payments
    const payments = simplifyDebts([
      { userId: "a", net: -50 },
      { userId: "b", net: -20 },
      { userId: "c", net: 70 },
    ]);
    expect(payments).toHaveLength(2);
    expect(payments.every((p) => p.toUserId === "c")).toBe(true);
  });
});
