import { describe, expect, it } from "vitest";
import { createExclusionRequestSchema, eventFormSchema, eventToFormValues, updateEventRequestSchema, validate } from "./schemas";

describe("eventFormSchema", () => {
  it("converts form strings into the API body", () => {
    expect(validate(eventFormSchema, { name: "  Natal  ", eventDate: "2026-12-24", suggestedValue: "100,00" })).toEqual({
      ok: true,
      data: { name: "Natal", eventDate: "2026-12-24", suggestedValueCents: 10000 },
    });
    expect(validate(eventFormSchema, { name: "Natal", eventDate: "", suggestedValue: "" })).toEqual({
      ok: true,
      data: { name: "Natal", eventDate: null, suggestedValueCents: null },
    });
  });

  it("returns field errors in PT-BR", () => {
    const r = validate(eventFormSchema, { name: "  ", eventDate: "2026-02-30", suggestedValue: "abc" });
    expect(r.ok).toBe(false);
    if (r.ok) return;
    expect(r.errors.name).toMatch(/nome/);
    expect(r.errors.eventDate).toBe("Data inválida.");
    // value is only checked once the object-level fields pass
    const r2 = validate(eventFormSchema, { name: "N", eventDate: "", suggestedValue: "abc" });
    expect(r2).toEqual({ ok: false, errors: { suggestedValue: "Valor inválido. Ex.: 50,00" } });
  });

  it("round-trips an event into form values", () => {
    expect(eventToFormValues({ name: "N", eventDate: null, suggestedValueCents: 5050 })).toEqual({ name: "N", eventDate: "", suggestedValue: "50,50" });
  });
});

describe("other schemas", () => {
  it("rejects an exclusion of someone with themselves", () => {
    expect(validate(createExclusionRequestSchema, { giverId: "a", receiverId: "a" })).toEqual({
      ok: false,
      errors: { receiverId: "Escolha duas pessoas diferentes." },
    });
    expect(validate(createExclusionRequestSchema, { giverId: "a", receiverId: "b", mutual: true }).ok).toBe(true);
  });

  it("rejects an empty update", () => {
    expect(validate(updateEventRequestSchema, {}).ok).toBe(false);
    expect(validate(updateEventRequestSchema, { eventDate: null }).ok).toBe(true);
  });
});
