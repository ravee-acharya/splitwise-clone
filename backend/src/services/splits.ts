export type SplitType = "EQUAL" | "EXACT" | "PERCENT";

export interface SplitInput {
  userId: string;
  value?: number; // exact amount for EXACT, percentage (0-100) for PERCENT, ignored for EQUAL
}

export interface ComputedSplit {
  userId: string;
  amountOwed: number;
}

/**
 * Any leftover cents from rounding are assigned to the first participant so
 * the splits always sum exactly to the expense amount.
 */
export function computeSplits(
  splitType: SplitType,
  amount: number,
  participants: SplitInput[]
): ComputedSplit[] {
  if (participants.length === 0) throw new Error("Expense must have at least one participant");

  let raw: number[];

  if (splitType === "EQUAL") {
    const share = amount / participants.length;
    raw = participants.map(() => Math.round(share * 100) / 100);
  } else if (splitType === "EXACT") {
    raw = participants.map((p) => {
      if (p.value == null) throw new Error(`Missing exact amount for user ${p.userId}`);
      return Math.round(p.value * 100) / 100;
    });
    const sum = Math.round(raw.reduce((a, b) => a + b, 0) * 100) / 100;
    if (Math.abs(sum - amount) > 0.01) {
      throw new Error(`Exact split amounts (${sum}) do not sum to expense amount (${amount})`);
    }
  } else if (splitType === "PERCENT") {
    raw = participants.map((p) => {
      if (p.value == null) throw new Error(`Missing percentage for user ${p.userId}`);
      return Math.round(((p.value / 100) * amount) * 100) / 100;
    });
    const totalPercent = participants.reduce((a, p) => a + (p.value ?? 0), 0);
    if (Math.abs(totalPercent - 100) > 0.01) {
      throw new Error(`Percentages (${totalPercent}) must sum to 100`);
    }
  } else {
    throw new Error(`Unknown split type: ${splitType}`);
  }

  const roundedSum = Math.round(raw.reduce((a, b) => a + b, 0) * 100) / 100;
  const diff = Math.round((amount - roundedSum) * 100) / 100;
  if (diff !== 0) raw[0] = Math.round((raw[0] + diff) * 100) / 100;

  return participants.map((p, i) => ({ userId: p.userId, amountOwed: raw[i] }));
}
