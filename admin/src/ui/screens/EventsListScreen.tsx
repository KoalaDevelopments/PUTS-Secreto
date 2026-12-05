import { formatCents, formatEventDate, useEvents, type Event } from "@core";
import { Button, Card } from "../kodev";
import { ErrorNotice } from "../components/ErrorNotice";
import { PageHeader } from "../components/Shell";
import { StatusTag } from "../components/StatusTag";
import { paths } from "../router";

export function EventsListScreen() {
  const { data, error, isPending, refetch } = useEvents();

  return (
    <>
      <PageHeader
        title="Amigos secretos"
        actions={
          <Button href={paths.new} icon="plus">
            Novo amigo secreto
          </Button>
        }
      />
      {isPending ? <p className="body ui-muted">Carregando…</p> : null}
      <ErrorNotice error={error} onRetry={() => void refetch()} />
      {data && data.length === 0 ? (
        <Card className="ui-empty">
          <h2 className="title">Nenhum amigo secreto ainda</h2>
          <p className="body ui-muted">Crie o primeiro e compartilhe o código com a galera.</p>
          <div>
            <Button href={paths.new} icon="plus">
              Criar amigo secreto
            </Button>
          </div>
        </Card>
      ) : null}
      {data && data.length > 0 ? (
        <ul className="ui-grid" aria-label="Amigos secretos">
          {data.map((e) => (
            <li key={e.id}>
              <EventCard event={e} />
            </li>
          ))}
        </ul>
      ) : null}
    </>
  );
}

function EventCard({ event }: { event: Event }) {
  const people = event.participantCount === 1 ? "1 pessoa" : `${event.participantCount} pessoas`;
  return (
    <Card href={paths.event(event.id)} className="ui-eventcard">
      <div className="ui-eventcard__top">
        <StatusTag status={event.status} />
        <span className="caption ui-muted">{event.code}</span>
      </div>
      <h2 className="title ui-eventcard__name">{event.name}</h2>
      <dl className="ui-facts body">
        <div>
          <dt className="caption ui-muted">Participantes</dt>
          <dd>{people}</dd>
        </div>
        <div>
          <dt className="caption ui-muted">Data</dt>
          <dd>{event.eventDate ? formatEventDate(event.eventDate) : "Sem data"}</dd>
        </div>
        <div>
          <dt className="caption ui-muted">Valor</dt>
          <dd>{event.suggestedValueCents !== null ? formatCents(event.suggestedValueCents) : "Livre"}</dd>
        </div>
      </dl>
    </Card>
  );
}
