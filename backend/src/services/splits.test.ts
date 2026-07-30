import { describe, expect, it } from "vitest";
import { computeSplits } from "./splits";

describe("computeSplits", () => {
  it("splits equally, assigning rounding remainder to the first participant", () => {
    const splits = computeSplits("EQUAL", 100, [{ userId: "a" }, { userId: "b" }, { userId: "c" }]);
    const total = splits.reduce((sum, s) => sum + s.amountOwed, 0);
    expect(total).toBeCloseTo(100);
    expect(splits[0].amountOwed).toBeGreaterThanOrEqual(33.33);
  });

  it("accepts exact splits that sum to the total", () => {
    const splits = computeSplits("EXACT", 100, [
      { userId: "a", value: 60 },
      { userId: "b", value: 40 },
    ]);
    expect(splits).toEqual([
      { userId: "a", amountOwed: 60 },
      { userId: "b", amountOwed: 40 },
    ]);
  });

  it("rejects exact splits that do not sum to the total", () => {
    expect(() =>
      computeSplits("EXACT", 100, [
        { userId: "a", value: 60 },
        { userId: "b", value: 30 },
      ])
    ).toThrow();
  });

  it("splits by percentage", () => {
    const splits = computeSplits("PERCENT", 200, [
      { userId: "a", value: 25 },
      { userId: "b", value: 75 },
    ]);
    expect(splits).toEqual([
      { userId: "a", amountOwed: 50 },
      { userId: "b", amountOwed: 150 },
    ]);
  });

  it("rejects percentages that do not sum to 100", () => {
    expect(() =>
      computeSplits("PERCENT", 200, [
        { userId: "a", value: 25 },
        { userId: "b", value: 50 },
      ])
    ).toThrow();
  });
});
