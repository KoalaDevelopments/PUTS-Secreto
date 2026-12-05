import "./ui/kodev";
import "./ui/styles/app.css";
import { Button, Card } from "./ui/kodev";
import { Shell } from "./ui/components/Shell";
import { ToastProvider } from "./ui/components/Toasts";
import { paths, useRoute } from "./ui/router";
import { CreateEventScreen, EditEventScreen } from "./ui/screens/EventFormScreen";
import { EventDetailScreen } from "./ui/screens/EventDetailScreen";
import { EventsListScreen } from "./ui/screens/EventsListScreen";

export default function App() {
  const route = useRoute();
  return (
    <ToastProvider>
      <Shell>
        {route.name === "list" ? <EventsListScreen /> : null}
        {route.name === "new" ? <CreateEventScreen /> : null}
        {route.name === "event" ? <EventDetailScreen key={route.id} id={route.id} /> : null}
        {route.name === "edit" ? <EditEventScreen key={route.id} id={route.id} /> : null}
        {route.name === "notFound" ? (
          <Card>
            <h1 className="title">Página não encontrada</h1>
            <p className="body ui-muted">Esse endereço não existe no painel.</p>
            <Button variant="secondary" href={paths.list}>
              Ver amigos secretos
            </Button>
          </Card>
        ) : null}
      </Shell>
    </ToastProvider>
  );
}
