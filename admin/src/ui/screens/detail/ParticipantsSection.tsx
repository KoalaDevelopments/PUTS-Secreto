import { useState } from "react";
import { copyToClipboard, useReissueToken, useRemoveParticipant, type AdminEventDetailResponse, type AdminParticipant } from "@core";
import { Avatar, Button, Dialog } from "../../kodev";
import { ConfirmDialog } from "../../components/ConfirmDialog";
import { ErrorNotice } from "../../components/ErrorNotice";
import { Section } from "../../components/Shell";
import { useToast } from "../../components/Toasts";

const date = new Intl.DateTimeFormat("pt-BR", { dateStyle: "short" });

export function ParticipantsSection({ detail }: { detail: AdminEventDetailResponse }) {
  const { event, participants } = detail;
  const remove = useRemoveParticipant(event.id);
  const reissue = useReissueToken(event.id);
  const toast = useToast();
  const [toRemove, setToRemove] = useState<AdminParticipant | null>(null);
  const [toReissue, setToReissue] = useState<AdminParticipant | null>(null);
  const [token, setToken] = useState<{ name: string; token: string } | null>(null);
  const open = event.status === "open";

  return (
    <Section
      title={`Participantes (${participants.length})`}
      description={open ? "Quem entrou pelo código ou link." : "Lista travada: o sorteio já foi feito."}
    >
      {participants.length === 0 ? (
        <p className="body ui-muted ui-empty-line">Ninguém entrou ainda. Compartilhe o código ao lado.</p>
      ) : (
        <ul className="ui-list" aria-label="Participantes">
          {participants.map((p) => (
            <li key={p.id} className="ui-list__item">
              <Avatar name={p.name} size={40} />
              <div className="ui-list__main">
                <p className="body ui-strong">{p.name}</p>
                <p className="caption ui-muted">
                  {p.joinedAt ? `Entrou ${date.format(new Date(p.joinedAt))}` : ""}
                  {p.joinedAt ? " · " : ""}
                  {p.wishlistCount === 0 ? "Sem desejos" : p.wishlistCount === 1 ? "1 desejo" : `${p.wishlistCount} desejos`}
                </p>
              </div>
              <div className="ui-list__actions">
                <Button variant="ghost" size="sm" onClick={() => setToReissue(p)}>
                  Novo acesso
                </Button>
                {open ? (
                  <Button variant="ghost" size="sm" onClick={() => setToRemove(p)}>
                    Remover
                  </Button>
                ) : null}
              </div>
            </li>
          ))}
        </ul>
      )}
      <ErrorNotice error={remove.error ?? reissue.error} />

      <ConfirmDialog
        open={toRemove !== null}
        title={`Remover ${toRemove?.name ?? ""}?`}
        confirmLabel="Remover"
        busy={remove.isPending}
        onCancel={() => setToRemove(null)}
        onConfirm={() => {
          const p = toRemove;
          if (!p) return;
          remove.mutate(p.id, {
            onSuccess: () => toast(`${p.name} saiu do amigo secreto.`, "success"),
            onSettled: () => setToRemove(null),
          });
        }}
      >
        <p>A lista de desejos e as restrições dessa pessoa também são apagadas.</p>
      </ConfirmDialog>

      <ConfirmDialog
        open={toReissue !== null}
        title={`Gerar novo acesso para ${toReissue?.name ?? ""}?`}
        confirmLabel="Gerar acesso"
        busy={reissue.isPending}
        onCancel={() => setToReissue(null)}
        onConfirm={() => {
          const p = toReissue;
          if (!p) return;
          reissue.mutate(p.id, {
            onSuccess: (t) => setToken({ name: p.name, token: t }),
            onSettled: () => setToReissue(null),
          });
        }}
      >
        <p>Use quando a pessoa trocou de celular ou reinstalou o app. O acesso antigo para de funcionar na hora.</p>
      </ConfirmDialog>

      <Dialog
        open={token !== null}
        onClose={() => setToken(null)}
        title={`Novo acesso de ${token?.name ?? ""}`}
        actions={
          <>
            <Button variant="secondary" onClick={() => setToken(null)}>
              Fechar
            </Button>
            <Button
              onClick={async () => {
                if (!token) return;
                const ok = await copyToClipboard(token.token);
                toast(ok ? "Acesso copiado." : "Não deu para copiar. Selecione e copie manualmente.", ok ? "success" : "danger");
              }}
            >
              Copiar
            </Button>
          </>
        }
      >
        <p>Envie para a pessoa. Ele aparece só agora: depois de fechar, não dá para ver de novo.</p>
        <pre className="ui-token body">{token?.token}</pre>
      </Dialog>
    </Section>
  );
}
