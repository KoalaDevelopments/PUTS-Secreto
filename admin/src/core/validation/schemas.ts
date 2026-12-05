import { z } from "zod";
import type { CreateEventRequest, CreateExclusionRequest, UpdateEventRequest } from "../api/contract";
import { parseBRLToCents } from "../utils/money";

export const EVENT_NAME_MAX = 80; // contract has no limit for event names; keep it short for the app UI.
export const SUGGESTED_VALUE_MAX_CENTS = 100_000_000; // R$ 1.000.000,00 in cents, sanity cap

const isRealDate = (s: string) => {
  const [y, m, d] = s.split("-").map(Number);
  const dt = new Date(Date.UTC(y!, m! - 1, d!));
  return dt.getUTCFullYear() === y && dt.getUTCMonth() === m! - 1 && dt.getUTCDate() === d;
};

export const eventDateSchema = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}$/, "Data no formato AAAA-MM-DD.")
  .refine(isRealDate, "Data inválida.");

export const eventNameSchema = z
  .string()
  .trim()
  .min(1, "Dê um nome ao amigo secreto.")
  .max(EVENT_NAME_MAX, `Máximo de ${EVENT_NAME_MAX} caracteres.`);

export const suggestedValueCentsSchema = z
  .number()
  .int("Valor em centavos inteiros.")
  .min(0, "Valor não pode ser negativo.")
  .max(SUGGESTED_VALUE_MAX_CENTS, "Valor alto demais.");

/** Shape the form holds: raw strings as typed. */
export interface EventFormValues {
  name: string;
  /** "" or "YYYY-MM-DD" (what <input type="date"> gives). */
  eventDate: string;
  /** "" or "50,00" style text. */
  suggestedValue: string;
}

/** Form strings -> API body. Empty date/value become null. */
export const eventFormSchema = z
  .object({
    name: eventNameSchema,
    eventDate: z.union([z.literal(""), eventDateSchema]),
    suggestedValue: z.string(),
  })
  .transform((v, ctx): CreateEventRequest => {
    const cents = parseBRLToCents(v.suggestedValue);
    if (cents !== null && Number.isNaN(cents)) {
      ctx.addIssue({ code: "custom", path: ["suggestedValue"], message: "Valor inválido. Ex.: 50,00" });
      return z.NEVER;
    }
    if (cents !== null && cents > SUGGESTED_VALUE_MAX_CENTS) {
      ctx.addIssue({ code: "custom", path: ["suggestedValue"], message: "Valor alto demais." });
      return z.NEVER;
    }
    return { name: v.name, eventDate: v.eventDate || null, suggestedValueCents: cents };
  });

export const createEventRequestSchema = z.object({
  name: eventNameSchema,
  eventDate: eventDateSchema.nullable().optional(),
  suggestedValueCents: suggestedValueCentsSchema.nullable().optional(),
}) satisfies z.ZodType<CreateEventRequest>;

export const updateEventRequestSchema = createEventRequestSchema
  .partial()
  .refine((v) => Object.keys(v).length > 0, "Nada para atualizar.") satisfies z.ZodType<UpdateEventRequest>;

export const createExclusionRequestSchema = z
  .object({
    giverId: z.string().min(1, "Escolha quem não pode tirar."),
    receiverId: z.string().min(1, "Escolha quem não pode ser tirado."),
    mutual: z.boolean().optional(),
  })
  .refine((v) => v.giverId !== v.receiverId, { message: "Escolha duas pessoas diferentes.", path: ["receiverId"] }) satisfies z.ZodType<CreateExclusionRequest>;

export type FieldErrors<K extends string = string> = Partial<Record<K, string>>;

/** Flattens a zod error to { field: firstMessage } for forms; "_form" holds root errors. */
export function toFieldErrors(error: z.ZodError): FieldErrors {
  const out: FieldErrors = {};
  for (const issue of error.issues) {
    const key = issue.path.length ? String(issue.path[0]) : "_form";
    out[key] ??= issue.message;
  }
  return out;
}

export type ValidationResult<T> = { ok: true; data: T } | { ok: false; errors: FieldErrors };

export function validate<T>(schema: z.ZodType<T>, input: unknown): ValidationResult<T> {
  const r = schema.safeParse(input);
  return r.success ? { ok: true, data: r.data } : { ok: false, errors: toFieldErrors(r.error) };
}

/** Prefills the form from an existing event. */
export function eventToFormValues(e: { name: string; eventDate: string | null; suggestedValueCents: number | null }): EventFormValues {
  return {
    name: e.name,
    eventDate: e.eventDate ?? "",
    suggestedValue: e.suggestedValueCents === null ? "" : (e.suggestedValueCents / 100).toFixed(2).replace(".", ","),
  };
}
