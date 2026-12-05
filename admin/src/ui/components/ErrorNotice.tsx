import type { ApiError } from "@core";
import { Button } from "../kodev";

/** Inline error block for a failed query or mutation. Always says it in words (danger + text). */
export function ErrorNotice({ error, onRetry }: { error: ApiError | null | undefined; onRetry?: () => void }) {
  if (!error) return null;
  return (
    <div className="ui-error" role="alert">
      <p className="body">{error.message}</p>
      {onRetry ? (
        <Button variant="secondary" size="sm" onClick={onRetry}>
          Tentar de novo
        </Button>
      ) : null}
    </div>
  );
}
