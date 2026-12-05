import { render } from "@testing-library/react";
import { QueryClient } from "@tanstack/react-query";
import { CoreProvider, type AdminApi, type AdminEventDetailResponse, type Event } from "@core";
import App from "../../App";

// jsdom has no <dialog> modal API; the KODev Dialog calls showModal/close.
export function polyfillDialog() {
  const proto = HTMLDialogElement.prototype as HTMLDialogElement & { showModal?: () => void };
  proto.showModal ??= function (this: HTMLDialogElement) {
    this.setAttribute("open", "");
  };
  proto.close ??= function (this: HTMLDialogElement) {
    this.removeAttribute("open");
  };
}

export const ev = (over: Partial<Event> = {}): Event => ({
  id: "e1", name: "Natal", code: "K7XP4M", eventDate: "2026-12-24", suggestedValueCents: 10000, currency: "BRL",
  status: "open", participantCount: 4, createdAt: "2026-12-05T10:00:00Z", drawnAt: null,
  joinUrl: "https://secreto.puts.koaladevelopments.com/j/K7XP4M", ...over,
});

export const detail = (over: Partial<AdminEventDetailResponse> = {}): AdminEventDetailResponse => ({
  event: ev(),
  participants: ["Ana", "Bruno", "Carla", "Diego"].map((name, i) => ({ id: `p${i}`, name, joinedAt: "2026-12-01T12:00:00Z", wishlistCount: i })),
  exclusions: [],
  ...over,
});

export function renderApp(api: Partial<AdminApi>, hash = "#/") {
  window.location.hash = hash;
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return render(
    <CoreProvider api={api as AdminApi} client={client}>
      <App />
    </CoreProvider>,
  );
}
