import { copyToClipboard, shareLinkFor, shareMessageFor, type Event } from "@core";
import { Button, Card } from "../../kodev";
import { useToast } from "../../components/Toasts";

export function ShareSection({ event }: { event: Event }) {
  const toast = useToast();
  const link = shareLinkFor(event);
  const copy = async (text: string, what: string) => {
    const ok = await copyToClipboard(text);
    toast(ok ? `${what} copiado.` : `Não deu para copiar. Selecione e copie manualmente.`, ok ? "success" : "danger");
  };

  return (
    <Card className="ui-share" aria-label="Convite">
      <p className="caption ui-muted">Código</p>
      <p className="heading ui-accent ui-code" aria-label={`Código ${event.code.split("").join(" ")}`}>
        {event.code}
      </p>
      <p className="caption ui-muted">Link</p>
      <p className="body ui-link">{link}</p>
      <div className="ui-share__actions">
        <Button size="sm" variant="secondary" onClick={() => void copy(event.code, "Código")}>
          Copiar código
        </Button>
        <Button size="sm" variant="secondary" onClick={() => void copy(link, "Link")}>
          Copiar link
        </Button>
        <Button size="sm" block onClick={() => void copy(shareMessageFor(event), "Convite")}>
          Copiar convite
        </Button>
      </div>
      {event.status === "drawn" ? (
        <p className="caption ui-muted ui-share__note">O sorteio já foi feito: ninguém novo consegue entrar.</p>
      ) : null}
    </Card>
  );
}
