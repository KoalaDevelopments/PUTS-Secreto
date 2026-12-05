import { useMemo, useState, type FormEvent } from "react";
import {
  createExclusionRequestSchema, groupExclusions, useAddExclusion, useDeleteExclusion, validate,
  type AdminEventDetailResponse, type FieldErrors,
} from "@core";
import { Button, Checkbox, IconButton } from "../../kodev";
import { ErrorNotice } from "../../components/ErrorNotice";
import { Select } from "../../components/Select";
import { Section } from "../../components/Shell";
import { useToast } from "../../components/Toasts";

export function ExclusionsSection({ detail }: { detail: AdminEventDetailResponse }) {
  const { event, participants, exclusions } = detail;
  const add = useAddExclusion(event.id);
  const del = useDeleteExclusion(event.id);
  const toast = useToast();
  const open = event.status === "open";
  const pairs = useMemo(() => groupExclusions(exclusions), [exclusions]);
  const nameOf = (id: string) => participants.find((p) => p.id === id)?.name ?? "?";

  const [giverId, setGiverId] = useState("");
  const [receiverId, setReceiverId] = useState("");
  const [mutual, setMutual] = useState(true);
  const [errors, setErrors] = useState<FieldErrors>({});

  const submit = (e: FormEvent) => {
    e.preventDefault();
    const r = validate(createExclusionRequestSchema, { giverId, receiverId, mutual });
    if (!r.ok) return setErrors(r.errors);
    setErrors({});
    add.mutate(r.data, {
      onSuccess: () => {
        setGiverId("");
        setReceiverId("");
        toast("Restrição adicionada.", "success");
      },
    });
  };

  return (
    <Section
      title="Restrições"
      description="Quem não pode tirar quem. Ex.: casais ou quem mora junto."
    >
      {pairs.length === 0 ? (
        <p className="body ui-muted ui-empty-line">Nenhuma restrição. Qualquer pessoa pode tirar qualquer outra.</p>
      ) : (
        <ul className="ui-list" aria-label="Restrições">
          {pairs.map((pair) => {
            const a = nameOf(pair.aId);
            const b = nameOf(pair.bId);
            const text = pair.mutual ? `${a} e ${b} não se tiram` : `${a} não pode tirar ${b}`;
            return (
              <li key={pair.exclusionIds.join("+")} className="ui-list__item">
                <div className="ui-list__main">
                  <p className="body">{text}</p>
                  <p className="caption ui-muted">{pair.mutual ? "Nas duas direções" : "Só nessa direção"}</p>
                </div>
                {open ? (
                  <IconButton
                    icon="close"
                    label={`Remover restrição: ${text}`}
                    size="sm"
                    disabled={del.isPending}
                    onClick={() => del.mutate(pair.exclusionIds, { onSuccess: () => toast("Restrição removida.", "success") })}
                  />
                ) : null}
              </li>
            );
          })}
        </ul>
      )}
      <ErrorNotice error={del.error} />

      {open && participants.length >= 2 ? (
        <form className="ui-exclusion-form" onSubmit={submit} noValidate aria-label="Nova restrição">
          <div className="ui-form__row">
            <Select label="Quem" value={giverId} onChange={(e) => {
                const v = e.target.value;
                setGiverId(v);
                if (v === receiverId) setReceiverId("");
              }} error={errors.giverId}>
              <option value="">Escolha…</option>
              {participants.map((p) => (
                <option key={p.id} value={p.id}>
                  {p.name}
                </option>
              ))}
            </Select>
            <Select
              label="Não pode tirar"
              value={receiverId}
              onChange={(e) => setReceiverId(e.target.value)}
              error={errors.receiverId}
            >
              <option value="">Escolha…</option>
              {participants
                .filter((p) => p.id !== giverId)
                .map((p) => (
                  <option key={p.id} value={p.id}>
                    {p.name}
                  </option>
                ))}
            </Select>
          </div>
          <div className="ui-exclusion-form__foot">
            <Checkbox label="Nas duas direções" checked={mutual} onChange={(e) => setMutual(e.target.checked)} />
            <Button type="submit" variant="secondary" icon="plus" disabled={add.isPending} aria-busy={add.isPending}>
              Adicionar restrição
            </Button>
          </div>
          <ErrorNotice error={add.error} />
        </form>
      ) : null}
      {open && participants.length < 2 ? (
        <p className="caption ui-muted">Restrições ficam disponíveis com pelo menos 2 participantes.</p>
      ) : null}
    </Section>
  );
}
