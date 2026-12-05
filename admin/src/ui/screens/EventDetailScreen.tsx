import { useState } from "react";
import { formatCents, formatEventDate, useDeleteEvent, useEvent, type Event } from "@core";
import { Button } from "../kodev";
import { ConfirmDialog } from "../components/ConfirmDialog";
import { ErrorNotice } from "../components/ErrorNotice";
import { PageHeader } from "../components/Shell";
import { StatusTag } from "../components/StatusTag";
import { useToast } from "../components/Toasts";
import { navigate, paths } from "../router";
import { DrawSection } from "./detail/DrawSection";
import { ExclusionsSection } from "./detail/ExclusionsSection";
import { ParticipantsSection } from "./detail/ParticipantsSection";
import { ShareSection } from "./detail/ShareSection";

export function EventDetailScreen({ id }: { id: string }) {
  const { data, error, isPending, refetch } = useEvent(id);

  if (isPending) return <p className="body ui-muted">Carregando…</p>;
  if (!data) {
    return (
      <>
        <PageHeader title="Amigo secreto" back={{ href: paths.list, label: "Amigos secretos" }} />
        <ErrorNotice error={error} onRetry={error?.code === "not_found" ? undefined : () => void refetch()} />
      </>
    );
  }

  const { event } = data;
  return (
    <>
      <PageHeader
        title={event.name}
        back={{ href: paths.list, label: "Amigos secretos" }}
        meta={<EventMeta event={event} />}
        actions={
          <Button variant="secondary" href={paths.edit(event.id)}>
            Editar
          </Button>
        }
      />
      <div className="ui-detail">
        <div className="ui-detail__main">
          <DrawSection detail={data} />
          <ParticipantsSection detail={data} />
          <ExclusionsSection detail={data} />
        </div>
        <aside className="ui-detail__side">
          <ShareSection event={event} />
          <DeleteEventSection event={event} />
        </aside>
      </div>
    </>
  );
}

function EventMeta({ event }: { event: Event }) {
  return (
    <>
      <StatusTag status={event.status} />
      <span className="body ui-muted">{event.eventDate ? formatEventDate(event.eventDate) : "Sem data"}</span>
      <span className="body ui-muted">
        {event.suggestedValueCents !== null ? `Valor sugerido ${formatCents(event.suggestedValueCents)}` : "Valor livre"}
      </span>
    </>
  );
}

function DeleteEventSection({ event }: { event: Event }) {
  const del = useDeleteEvent();
  const toast = useToast();
  const [open, setOpen] = useState(false);
  return (
    <div className="ui-danger-zone">
      <Button variant="ghost" size="sm" onClick={() => setOpen(true)}>
        Excluir amigo secreto
      </Button>
      <ErrorNotice error={del.error} />
      <ConfirmDialog
        open={open}
        title="Excluir amigo secreto?"
        confirmLabel="Excluir"
        busy={del.isPending}
        onCancel={() => setOpen(false)}
        onConfirm={() =>
          del.mutate(event.id, {
            onSuccess: () => {
              setOpen(false);
              toast(`"${event.name}" excluído.`, "success");
              navigate(paths.list);
            },
            onError: () => setOpen(false),
          })
        }
      >
        <p>
          Isso apaga <strong>{event.name}</strong> com todos os participantes, listas de desejos, restrições e o sorteio.
          Não dá para desfazer.
        </p>
      </ConfirmDialog>
    </div>
  );
}
