import type { ErrorBody, ErrorCode } from "./contract";

/** Codes from the API contract plus client-side failures. */
export type ApiErrorCode = ErrorCode | "network_error" | "unknown";

/** Fallback PT-BR messages, used when the server sends none (or for client-side errors). */
export const DEFAULT_ERROR_MESSAGES: Record<ApiErrorCode, string> = {
  validation_error: "Dados inválidos.",
  unauthorized: "Chave de admin ausente ou inválida. Confira ADMIN_KEY no .env.local e reinicie o painel.",
  not_found: "Não encontrado.",
  name_taken: "Esse nome já está em uso neste amigo secreto.",
  event_closed: "O sorteio já foi feito: participantes e restrições não podem mais mudar.",
  already_drawn: "Este amigo secreto já foi sorteado.",
  not_drawn: "O sorteio ainda não foi feito.",
  draw_impossible:
    "Não dá para sortear: são necessários pelo menos 3 participantes e as restrições precisam permitir um sorteio válido.",
  network_error: "Não foi possível falar com o servidor. Verifique a conexão e o API_BASE_URL.",
  internal_error: "Erro interno no servidor. Tente de novo em instantes.",
  unknown: "Erro inesperado.",
};

const KNOWN_CODES = new Set<string>(Object.keys(DEFAULT_ERROR_MESSAGES));

export class ApiError extends Error {
  readonly code: ApiErrorCode;
  /** HTTP status, or 0 when the request never got a response. */
  readonly status: number;
  readonly details?: unknown[];

  constructor(code: ApiErrorCode, status: number, message?: string, details?: unknown[]) {
    super(message || DEFAULT_ERROR_MESSAGES[code]);
    this.name = "ApiError";
    this.code = code;
    this.status = status;
    this.details = details;
  }

  /** 4xx errors are the caller's fault: retrying won't help. */
  get isClientError(): boolean {
    return this.status >= 400 && this.status < 500;
  }

  static fromBody(status: number, body: unknown): ApiError {
    const err = (body as Partial<ErrorBody> | null)?.error;
    if (err && typeof err.code === "string") {
      const code = (KNOWN_CODES.has(err.code) ? err.code : "unknown") as ApiErrorCode;
      return new ApiError(code, status, typeof err.message === "string" ? err.message : undefined, err.details);
    }
    if (status === 401) return new ApiError("unauthorized", status);
    if (status === 404) return new ApiError("not_found", status);
    return new ApiError("unknown", status, `Erro inesperado (HTTP ${status}).`);
  }
}

export function isApiError(e: unknown, code?: ApiErrorCode): e is ApiError {
  return e instanceof ApiError && (code === undefined || e.code === code);
}
