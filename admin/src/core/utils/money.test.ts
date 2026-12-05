import { describe, expect, it } from "vitest";
import { centsToInput, formatCents, parseBRLToCents } from "./money";

describe("money", () => {
  it.each([
    ["", null], ["  ", null], ["50", 5000], ["50,5", 5050], ["50,00", 5000], ["0,99", 99],
    ["1.234,56", 123456], ["R$ 1.234,56", 123456], ["1234.56", 123456], ["1.234", 123400], ["1234,5", 123450],
  ])("parses %j", (input, cents) => {
    expect(parseBRLToCents(input)).toBe(cents);
  });

  it.each(["abc", "-10", "1,234,56", "10,123", "1.23.4", "12.345.6"])("rejects %j", (input) => {
    expect(parseBRLToCents(input)).toBeNaN();
  });

  it("formats", () => {
    expect(formatCents(5000).replace(/\s/g, " ")).toBe("R$ 50,00");
    expect(formatCents(null)).toBe("");
    expect(centsToInput(123456)).toBe("1234,56");
    expect(centsToInput(null)).toBe("");
  });
});
