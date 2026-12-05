import { useState } from "react";
import { useDraw, useDrawReadiness, useResetDraw, type AdminEventDetailResponse, type DrawIssue } from "@core";
import { Button, Card } from "../../kodev";
import { ConfirmDialog } from "../../components/ConfirmDialog";
import { ErrorNotice } from "../../components/ErrorNotice";
import { useToast } from "../../components/Toasts";

const dateTime = new Intl.DateTimeFormat("pt-BR", { dateStyle: "short", timeStyle: "short" });

export function describeIssue(issue: DrawIssue, nameOf: (id: string) => string): string {
  switch (issue.kind) {
    case "too_few_participants":
      return `São necessários pelo menos 3 participantes (agora: ${issue.count}).`;
    case "cannot_give":
      return `${nameOf(issue.participantId)} não pode tirar ninguém por causa das restrições.`;
    case "cannot_receive":
      return `Ninguém pode tirar ${nameOf(issue.participantId)} por causa das restrições.`;
    case "no_valid_assignment":
      return "As restrições não permitem um sorteio válido. Remova alguma restrição.";
  }
}

export function DrawSection({ detail }: { detail: AdminEventDetailResponse }) {
  const { event, participants } = detail;
  const eventId = event.id;
  const draw = useDraw(eventId);
  const reset = useResetDraw(eventId);
  const readiness = useDrawReadiness(detail);
  const toast = useToast();
  const [confirm, setConfirm] = useState<"draw" | "reset" | null>(null);
  const nameOf = (id: string) => participants.find((p) => p.id === id)?.name ?? "Alguém";

  if (event.status === "drawn") {
    return (
      <Card className="ui-draw ui-draw--done" aria-label="Sorteio">
        <div className="ui-draw__head">
          <div>
            <h2 className="title ui-accent">Sorteio feito</h2>
            <p className="body ui-muted">
              {event.drawnAt ? `Em ${dateTime.format(new Date(event.drawnAt))}. ` : ""}
              Cada pessoa vê quem tirou no app. O resultado não aparece aqui, já que você também pode estar participando.
            </p>
          </div>
          <Button variant="secondary" size="sm" onClick={() => setConfirm("reset")}>
            Desfazer sorteio
          </Button>
        </div>
        <ErrorNotice error={reset.error} />
        <ConfirmDialog
          open={confirm === "reset"}
          title="Desfazer o sorteio?"
          confirmLabel="Desfazer sorteio"
          busy={reset.isPending}
          onCancel={() => setConfirm(null)}
          onConfirm={() =>
            reset.mutate(undefined, {
              onSuccess: () => toast("Sorteio desfeito. O amigo secreto está aberto de novo.", "success"),
              onSettled: () => setConfirm(null),
            })
          }
        >
          <p>
            Quem já viu quem tirou vai perder esse resultado, e um novo sorteio pode dar pares diferentes. Use só se algo
            deu errado.
          </p>
        </ConfirmDialog>
      </Card>
    );
  }

  const ready = readiness?.ready ?? false;
  return (
    <Card className="ui-draw" aria-label="Sorteio">
      <div className="ui-draw__head">
        <div>
          <h2 className="title ui-accent">Sorteio</h2>
          <p className="body ui-muted">
            {ready
              ? "Tudo certo para sortear. Depois do sorteio ninguém entra, sai ou muda restrições."
              : "Ainda não dá para sortear:"}
          </p>
        </div>
        <Button onClick={() => setConfirm("draw")} disabled={!ready || draw.isPending} aria-busy={draw.isPending}>
          {draw.isPending ? "Sorteando…" : "Sortear"}
        </Button>
      </div>
      {!ready && readiness ? (
        <ul className="ui-issues body">
          {readiness.issues.map((issue, i) => (
            <li key={i}>{describeIssue(issue, nameOf)}</li>
          ))}
        </ul>
      ) : null}
      <ErrorNotice error={draw.error} />
      <ConfirmDialog
        open={confirm === "draw"}
        title="Sortear agora?"
        confirmLabel="Sortear"
        busy={draw.isPending}
        onCancel={() => setConfirm(null)}
        onConfirm={() =>
          draw.mutate(undefined, {
            onSuccess: () => toast("Sorteio feito! Cada pessoa já pode ver quem tirou no app.", "success"),
            onSettled: () => setConfirm(null),
          })
        }
      >
        <p>
          {participants.length} pessoas entram no sorteio. Depois dele, ninguém novo entra e as restrições ficam travadas.
        </p>
      </ConfirmDialog>
    </Card>
  );
}
