# Admin panel UI

UI track of the admin panel. Imports data only from `@core` (hooks, types, validation, utils) and
components only from `./kodev` (KODev Design System, see `kodev/README.md`).

```
ui/
  kodev/        KODev DS for React (vendored) + generated tokens.css
  router.ts     hash routes: #/ · #/eventos/novo · #/eventos/:id · #/eventos/:id/editar
  components/   Shell (top bar, page header, section), Select, Toasts, ConfirmDialog, ErrorNotice, StatusTag
  screens/      EventsListScreen, EventFormScreen (create/edit), EventDetailScreen + detail/ sections
  styles/app.css  layout only, KODev tokens only
  __tests__/    screen tests (Testing Library, API mocked through CoreProvider)
```

Screens: events list · create/edit event (name, date, suggested value) · event detail with share card
(code, link, invite text), draw (pre-check reasons, confirm, `draw_impossible`, done state, undo),
participants (remove, new access token shown once), exclusions (pair editor, mutual by default) and delete.
