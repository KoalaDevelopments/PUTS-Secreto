import { useState, type FormEvent } from "react";
import {
  eventFormSchema, eventToFormValues, useCreateEvent, useEvent, useUpdateEvent, validate,
  type Event, type EventFormValues, type FieldErrors,
} from "@core";
import { Button, Card, TextField } from "../kodev";
import { ErrorNotice } from "../components/ErrorNotice";
import { PageHeader } from "../components/Shell";
import { useToast } from "../components/Toasts";
import { navigate, paths } from "../router";

const EMPTY: EventFormValues = { name: "", eventDate: "", suggestedValue: "" };

export function CreateEventScreen() {
  const create = useCreateEvent();
  const toast = useToast();
  return (
    <>
      <PageHeader title="Novo amigo secreto" back={{ href: paths.list, label: "Amigos secretos" }} />
      <EventForm
        initial={EMPTY}
        submitLabel="Criar amigo secreto"
        pending={create.isPending}
        error={create.error}
        cancelHref={paths.list}
        onSubmit={(data) =>
          create.mutate(data, {
            onSuccess: (event) => {
              toast(`"${event.name}" criado. Código ${event.code}.`, "success");
              navigate(paths.event(event.id));
            },
          })
        }
      />
    </>
  );
}

export function EditEventScreen({ id }: { id: string }) {
  const { data, error, isPending, refetch } = useEvent(id);
  return (
    <>
      <PageHeader title="Editar amigo secreto" back={{ href: paths.event(id), label: data?.event.name ?? "Voltar" }} />
      {isPending ? <p className="body ui-muted">Carregando…</p> : null}
      <ErrorNotice error={error} onRetry={() => void refetch()} />
      {data ? <EditForm event={data.event} /> : null}
    </>
  );
}

function EditForm({ event }: { event: Event }) {
  const update = useUpdateEvent(event.id);
  const toast = useToast();
  return (
    <EventForm
      initial={eventToFormValues(event)}
      submitLabel="Salvar"
      pending={update.isPending}
      error={update.error}
      cancelHref={paths.event(event.id)}
      note={event.status === "drawn" ? "O sorteio já foi feito. Mudar nome, data ou valor não altera quem tirou quem." : undefined}
      onSubmit={(data) =>
        update.mutate(data, {
          onSuccess: () => {
            toast("Alterações salvas.", "success");
            navigate(paths.event(event.id));
          },
        })
      }
    />
  );
}

interface EventFormProps {
  initial: EventFormValues;
  submitLabel: string;
  pending: boolean;
  error: ReturnType<typeof useCreateEvent>["error"];
  cancelHref: string;
  note?: string;
  onSubmit: (data: { name: string; eventDate?: string | null; suggestedValueCents?: number | null }) => void;
}

function EventForm({ initial, submitLabel, pending, error, cancelHref, note, onSubmit }: EventFormProps) {
  const [values, setValues] = useState(initial);
  const [errors, setErrors] = useState<FieldErrors>({});

  const set = (key: keyof EventFormValues) => (e: { target: { value: string } }) => {
    setValues((v) => ({ ...v, [key]: e.target.value }));
    if (errors[key]) setErrors((x) => ({ ...x, [key]: undefined }));
  };

  const submit = (e: FormEvent) => {
    e.preventDefault();
    const r = validate(eventFormSchema, values);
    if (!r.ok) return setErrors(r.errors);
    setErrors({});
    onSubmit(r.data);
  };

  return (
    <Card className="ui-formcard">
      <form className="ui-form" onSubmit={submit} noValidate>
        {note ? <p className="body ui-muted">{note}</p> : null}
        <TextField
          label="Nome"
          name="name"
          value={values.name}
          onChange={set("name")}
          error={errors.name}
          hint="Como a galera vai ver no app. Ex.: Natal da família 2026"
          autoComplete="off"
          required
          autoFocus
        />
        <div className="ui-form__row">
          <TextField
            label="Data da troca"
            name="eventDate"
            type="date"
            value={values.eventDate}
            onChange={set("eventDate")}
            error={errors.eventDate}
            hint="Opcional."
          />
          <TextField
            label="Valor sugerido (R$)"
            name="suggestedValue"
            inputMode="decimal"
            placeholder="50,00"
            value={values.suggestedValue}
            onChange={set("suggestedValue")}
            error={errors.suggestedValue}
            hint="Opcional. Deixe vazio para valor livre."
          />
        </div>
        <ErrorNotice error={error} />
        <div className="ui-form__actions">
          <Button variant="secondary" href={cancelHref}>
            Cancelar
          </Button>
          <Button type="submit" disabled={pending} aria-busy={pending}>
            {pending ? "Salvando…" : submitLabel}
          </Button>
        </div>
      </form>
    </Card>
  );
}
