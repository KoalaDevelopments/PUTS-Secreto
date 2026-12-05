import { useSyncExternalStore } from "react";

// Hash routing: the panel is served by `vite dev/preview` only, so no server rewrites needed.
export type Route =
  | { name: "list" }
  | { name: "new" }
  | { name: "event"; id: string }
  | { name: "edit"; id: string }
  | { name: "notFound" };

export const paths = {
  list: "#/",
  new: "#/eventos/novo",
  event: (id: string) => `#/eventos/${encodeURIComponent(id)}`,
  edit: (id: string) => `#/eventos/${encodeURIComponent(id)}/editar`,
};

export function parseHash(hash: string): Route {
  const path = hash.replace(/^#/, "").replace(/\/+$/, "") || "/";
  if (path === "/") return { name: "list" };
  if (path === "/eventos/novo") return { name: "new" };
  const m = /^\/eventos\/([^/]+)(\/editar)?$/.exec(path);
  if (m) {
    const id = decodeURIComponent(m[1]!);
    return m[2] ? { name: "edit", id } : { name: "event", id };
  }
  return { name: "notFound" };
}

const subscribe = (cb: () => void) => {
  window.addEventListener("hashchange", cb);
  return () => window.removeEventListener("hashchange", cb);
};

export function useRoute(): Route {
  const hash = useSyncExternalStore(subscribe, () => window.location.hash);
  return parseHash(hash);
}

export function navigate(href: string) {
  window.location.hash = href.replace(/^#/, "");
}
