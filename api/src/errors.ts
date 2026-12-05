import type { ContentfulStatusCode } from "hono/utils/http-status";
import type { ErrorCode } from "./contract";

export class ApiError extends Error {
  constructor(
    readonly status: ContentfulStatusCode,
    readonly code: ErrorCode,
    message: string,
    readonly details?: unknown[],
  ) {
    super(message);
  }
}

export const notFound = (what = "Recurso") => new ApiError(404, "not_found", `${what} não encontrado.`);
export const unauthorized = () => new ApiError(401, "unauthorized", "Credenciais ausentes ou inválidas.");
export const eventClosed = () =>
  new ApiError(409, "event_closed", "O sorteio deste evento já foi realizado.");
