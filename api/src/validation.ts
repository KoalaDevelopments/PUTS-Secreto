import { z } from "zod";
import type { Context } from "hono";
import { ApiError } from "./errors";

const trimmed = (min: number, max: number) => z.string().trim().min(min).max(max);

const httpUrl = z
  .string()
  .trim()
  .max(2048)
  .refine((v) => {
    try {
      const u = new URL(v);
      return u.protocol === "http:" || u.protocol === "https:";
    } catch {
      return false;
    }
  }, "URL inválida (use http ou https)");

const isoDate = z.iso.date();
const cents = z.number().int().min(0).max(100_000_000);

export const createEventSchema = z.object({
  name: trimmed(1, 80),
  eventDate: isoDate.nullish(),
  suggestedValueCents: cents.nullish(),
});

export const updateEventSchema = z
  .object({ name: trimmed(1, 80), eventDate: isoDate.nullable(), suggestedValueCents: cents.nullable() })
  .partial();

export const createExclusionSchema = z.object({
  giverId: z.string().min(1),
  receiverId: z.string().min(1),
  mutual: z.boolean().optional().default(true),
});

export const joinSchema = z.object({ name: trimmed(1, 40) });

export const createWishlistItemSchema = z.object({
  title: trimmed(1, 120),
  url: z.union([httpUrl, z.literal("").transform(() => null)]).nullish(),
});

export const updateWishlistItemSchema = z
  .object({ title: trimmed(1, 120), url: z.union([httpUrl, z.literal("").transform(() => null)]).nullable() })
  .partial();

export async function parseBody<T extends z.ZodType>(c: Context, schema: T): Promise<z.infer<T>> {
  let raw: unknown;
  try {
    raw = await c.req.json();
  } catch {
    throw new ApiError(400, "validation_error", "Corpo da requisição precisa ser JSON válido.");
  }
  const parsed = schema.safeParse(raw);
  if (!parsed.success) {
    throw new ApiError(
      400,
      "validation_error",
      "Dados inválidos.",
      parsed.error.issues.map((i) => ({ path: i.path.join("."), message: i.message })),
    );
  }
  return parsed.data;
}
