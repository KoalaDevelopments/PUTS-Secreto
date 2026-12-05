const brl = new Intl.NumberFormat("pt-BR", { style: "currency", currency: "BRL" });

/** 5000 -> "R$ 50,00". null -> "". */
export function formatCents(cents: number | null | undefined): string {
  if (cents === null || cents === undefined) return "";
  return brl.format(cents / 100);
}

/**
 * Parses what a person types as a BRL amount into integer cents.
 * Accepts "50", "50,5", "50,00", "1.234,56", "R$ 1.234,56", "1234.56".
 * Returns null for empty input, NaN for anything unparseable or negative.
 */
export function parseBRLToCents(input: string): number | null {
  const s = input.replace(/R\$/gi, "").replace(/\s/g, "");
  if (s === "") return null;
  let normalized: string;
  if (s.includes(",")) {
    // pt-BR: "." thousands, "," decimals
    if (!/^\d{1,3}(\.\d{3})*(,\d{0,2})?$|^\d+(,\d{0,2})?$/.test(s)) return NaN;
    normalized = s.replace(/\./g, "").replace(",", ".");
  } else if (/^\d+(\.\d{1,2})?$/.test(s)) {
    normalized = s; // "1234.56" or "50"
  } else if (/^\d{1,3}(\.\d{3})+$/.test(s)) {
    normalized = s.replace(/\./g, ""); // "1.234"
  } else {
    return NaN;
  }
  const value = Number(normalized);
  if (!Number.isFinite(value) || value < 0) return NaN;
  return Math.round(value * 100);
}

/** 5000 -> "50,00" (for prefilling an input). */
export function centsToInput(cents: number | null | undefined): string {
  if (cents === null || cents === undefined) return "";
  return (cents / 100).toFixed(2).replace(".", ",");
}
