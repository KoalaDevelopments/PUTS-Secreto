// Placeholder owned by the "UI - Painel admin" track: replace freely.
// Only shows that the core is wired (lists events or the API error).
import { useEvents } from "@core";

export default function App() {
  const { data, error, isPending } = useEvents();
  if (isPending) return <p>Carregando…</p>;
  if (error) return <p role="alert">{error.message} ({error.code})</p>;
  return (
    <main>
      <h1>PUTS Secreto · Admin</h1>
      <ul>{data.map((e) => <li key={e.id}>{e.name} · {e.code} · {e.status}</li>)}</ul>
    </main>
  );
}
