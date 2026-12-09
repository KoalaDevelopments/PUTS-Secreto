import type { Event } from "../api/contract";
import { formatCents } from "./money";

declare const __PUBLIC_BASE_URL__: string | undefined;

const FALLBACK_BASE_URL =
  typeof __PUBLIC_BASE_URL__ === "string" ? __PUBLIC_BASE_URL__ : "https://secreto.puts.koaladevelopments.com";

/** Invite deep link. Prefers the server-provided joinUrl (source of truth). */
export function shareLinkFor(event: Pick<Event, "code" | "joinUrl">): string {
  if (event.joinUrl) return event.joinUrl;
  return `${FALLBACK_BASE_URL.replace(/\/+$/, "")}/j/${encodeURIComponent(event.code)}`;
}

/**
 * Link that restores a participant's access on a new device: the invite link
 * with the reissued token in the fragment (`/j/CODE#t=TOKEN`). The fragment
 * never reaches the server, so the token stays out of request logs.
 */
export function recoveryLinkFor(event: Pick<Event, "code" | "joinUrl">, token: string): string {
  return `${shareLinkFor(event)}#t=${encodeURIComponent(token)}`;
}

/** "2026-12-24" -> "24/12/2026" (no timezone shift: it's a calendar date). */
export function formatEventDate(date: string | null | undefined): string {
  if (!date) return "";
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(date);
  return m ? `${m[3]}/${m[2]}/${m[1]}` : date;
}

/** Ready-to-paste PT-BR invite (WhatsApp etc.). */
export function shareMessageFor(event: Pick<Event, "name" | "code" | "joinUrl" | "eventDate" | "suggestedValueCents">): string {
  const lines = [`🎁 Amigo secreto: ${event.name}`];
  if (event.eventDate) lines.push(`📅 ${formatEventDate(event.eventDate)}`);
  if (event.suggestedValueCents !== null) lines.push(`💰 Valor sugerido: ${formatCents(event.suggestedValueCents)}`);
  lines.push("", `Entre pelo link: ${shareLinkFor(event)}`, `Ou use o código no app: ${event.code}`);
  return lines.join("\n");
}

/** Copies text; falls back to execCommand when the Clipboard API is unavailable. Resolves false on failure. */
export async function copyToClipboard(text: string): Promise<boolean> {
  try {
    if (navigator.clipboard?.writeText) {
      await navigator.clipboard.writeText(text);
      return true;
    }
  } catch {
    // fall through
  }
  try {
    const ta = document.createElement("textarea");
    ta.value = text;
    ta.setAttribute("readonly", "");
    ta.style.position = "fixed";
    ta.style.opacity = "0";
    document.body.appendChild(ta);
    ta.select();
    const ok = document.execCommand("copy");
    document.body.removeChild(ta);
    return ok;
  } catch {
    return false;
  }
}
