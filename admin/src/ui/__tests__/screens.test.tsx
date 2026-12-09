import { afterEach, beforeAll, describe, expect, it, vi } from "vitest";
import { cleanup, fireEvent, screen, waitFor, within } from "@testing-library/react";
import { ApiError } from "@core";
import { parseHash } from "../router";
import { detail, ev, polyfillDialog, renderApp } from "./helpers";

beforeAll(polyfillDialog);
afterEach(() => {
  cleanup();
  window.location.hash = "";
});

describe("router", () => {
  it("parses the panel routes", () => {
    expect(parseHash("")).toEqual({ name: "list" });
    expect(parseHash("#/")).toEqual({ name: "list" });
    expect(parseHash("#/eventos/novo")).toEqual({ name: "new" });
    expect(parseHash("#/eventos/abc")).toEqual({ name: "event", id: "abc" });
    expect(parseHash("#/eventos/abc/editar/")).toEqual({ name: "edit", id: "abc" });
    expect(parseHash("#/nada")).toEqual({ name: "notFound" });
  });
});

describe("events list", () => {
  it("shows each event with status, code, people, date and value", async () => {
    renderApp({ listEvents: vi.fn().mockResolvedValue([ev(), ev({ id: "e2", name: "Firma", status: "drawn", suggestedValueCents: null, eventDate: null })]) });
    const natal = (await screen.findByText("Natal")).closest("a")!;
    expect(natal.getAttribute("href")).toBe("#/eventos/e1");
    expect(within(natal).getByText("Aberto")).toBeTruthy();
    expect(within(natal).getByText("K7XP4M")).toBeTruthy();
    expect(within(natal).getByText("4 pessoas")).toBeTruthy();
    expect(within(natal).getByText("24/12/2026")).toBeTruthy();
    expect(within(natal).getByText(/R\$\s100,00/)).toBeTruthy();
    const firma = screen.getByText("Firma").closest("a")!;
    expect(within(firma).getByText("Sorteado")).toBeTruthy();
    expect(within(firma).getByText("Livre")).toBeTruthy();
  });

  it("shows the empty state", async () => {
    renderApp({ listEvents: vi.fn().mockResolvedValue([]) });
    expect(await screen.findByText("Nenhum amigo secreto ainda")).toBeTruthy();
  });

  it("shows the API error message with a retry", async () => {
    const listEvents = vi.fn().mockRejectedValueOnce(new ApiError("unauthorized", 401)).mockResolvedValue([]);
    renderApp({ listEvents });
    expect((await screen.findByRole("alert")).textContent).toContain("ADMIN_KEY");
    fireEvent.click(screen.getByRole("button", { name: "Tentar de novo" }));
    expect(await screen.findByText("Nenhum amigo secreto ainda")).toBeTruthy();
  });
});

describe("create event", () => {
  it("validates, then sends cents and null date, then opens the event", async () => {
    const createEvent = vi.fn().mockResolvedValue(ev({ id: "new1", name: "Amigos" }));
    renderApp({ createEvent, listEvents: vi.fn().mockResolvedValue([]), getEvent: vi.fn().mockResolvedValue(detail({ event: ev({ id: "new1", name: "Amigos" }) })) }, "#/eventos/novo");

    fireEvent.click(await screen.findByRole("button", { name: "Criar amigo secreto" }));
    expect(await screen.findByText("Dê um nome ao amigo secreto.")).toBeTruthy();
    expect(createEvent).not.toHaveBeenCalled();

    fireEvent.change(screen.getByLabelText("Nome"), { target: { value: "  Amigos  " } });
    fireEvent.change(screen.getByLabelText("Valor sugerido (R$)"), { target: { value: "75,50" } });
    fireEvent.click(screen.getByRole("button", { name: "Criar amigo secreto" }));

    await waitFor(() => expect(createEvent).toHaveBeenCalledWith({ name: "Amigos", eventDate: null, suggestedValueCents: 7550 }));
    await waitFor(() => expect(window.location.hash).toBe("#/eventos/new1"));
  });

  it("rejects an invalid value", async () => {
    const createEvent = vi.fn();
    renderApp({ createEvent }, "#/eventos/novo");
    fireEvent.change(await screen.findByLabelText("Nome"), { target: { value: "X" } });
    fireEvent.change(screen.getByLabelText("Valor sugerido (R$)"), { target: { value: "abc" } });
    fireEvent.click(screen.getByRole("button", { name: "Criar amigo secreto" }));
    expect(await screen.findByText("Valor inválido. Ex.: 50,00")).toBeTruthy();
    expect(createEvent).not.toHaveBeenCalled();
  });
});

describe("event detail", () => {
  it("shows code and link to share", async () => {
    renderApp({ getEvent: vi.fn().mockResolvedValue(detail()) }, "#/eventos/e1");
    expect(await screen.findByText("K7XP4M")).toBeTruthy();
    expect(screen.getByText("https://secreto.puts.koaladevelopments.com/j/K7XP4M")).toBeTruthy();
    expect(screen.getByRole("button", { name: "Copiar código" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Copiar link" })).toBeTruthy();
  });

  it("disables the draw and explains why with too few people", async () => {
    const d = detail();
    d.participants = d.participants.slice(0, 2);
    renderApp({ getEvent: vi.fn().mockResolvedValue(d) }, "#/eventos/e1");
    expect(await screen.findByText("São necessários pelo menos 3 participantes (agora: 2).")).toBeTruthy();
    expect((screen.getByRole("button", { name: "Sortear" }) as HTMLButtonElement).disabled).toBe(true);
  });

  it("names who blocks the draw", async () => {
    // Ana can't draw anyone among 3 people.
    const d = detail({ exclusions: [{ id: "x1", giverId: "p0", receiverId: "p1" }, { id: "x2", giverId: "p0", receiverId: "p2" }] });
    d.participants = d.participants.slice(0, 3);
    renderApp({ getEvent: vi.fn().mockResolvedValue(d) }, "#/eventos/e1");
    expect(await screen.findByText("Ana não pode tirar ninguém por causa das restrições.")).toBeTruthy();
  });

  it("draws after confirming and shows the done state", async () => {
    const draw = vi.fn().mockResolvedValue(ev({ status: "drawn", drawnAt: "2026-12-05T22:00:00Z" }));
    renderApp({ getEvent: vi.fn().mockResolvedValue(detail()), draw }, "#/eventos/e1");
    fireEvent.click(await screen.findByRole("button", { name: "Sortear" }));
    const dialog = await screen.findByRole("dialog", { name: "Sortear agora?" });
    fireEvent.click(within(dialog).getByRole("button", { name: "Sortear" }));
    expect(await screen.findByText("Sorteio feito")).toBeTruthy();
    expect(draw).toHaveBeenCalledTimes(1);
    expect(screen.queryByRole("button", { name: "Remover" })).toBeNull();
    expect(screen.queryByRole("form", { name: "Nova restrição" })).toBeNull();
  });

  it("shows draw_impossible from the server", async () => {
    const draw = vi.fn().mockRejectedValue(new ApiError("draw_impossible", 422, "As restrições não permitem um sorteio válido."));
    renderApp({ getEvent: vi.fn().mockResolvedValue(detail()), draw }, "#/eventos/e1");
    fireEvent.click(await screen.findByRole("button", { name: "Sortear" }));
    fireEvent.click(within(await screen.findByRole("dialog", { name: "Sortear agora?" })).getByRole("button", { name: "Sortear" }));
    expect((await screen.findByText("As restrições não permitem um sorteio válido.")).closest("[role=alert]")).toBeTruthy();
  });

  it("adds a mutual exclusion and removes a pair with both ids", async () => {
    const d = detail({ exclusions: [{ id: "x1", giverId: "p0", receiverId: "p1" }, { id: "x2", giverId: "p1", receiverId: "p0" }] });
    const addExclusion = vi.fn().mockResolvedValue([...d.exclusions, { id: "x3", giverId: "p2", receiverId: "p3" }, { id: "x4", giverId: "p3", receiverId: "p2" }]);
    const deleteExclusion = vi.fn().mockResolvedValue(undefined);
    renderApp({ getEvent: vi.fn().mockResolvedValue(d), addExclusion, deleteExclusion }, "#/eventos/e1");

    expect(await screen.findByText("Ana e Bruno não se tiram")).toBeTruthy();
    const form = screen.getByRole("form", { name: "Nova restrição" });
    fireEvent.click(within(form).getByRole("button", { name: "Adicionar restrição" }));
    expect(await within(form).findByText("Escolha quem não pode tirar.")).toBeTruthy();

    fireEvent.change(within(form).getByLabelText("Quem"), { target: { value: "p2" } });
    fireEvent.change(within(form).getByLabelText("Não pode tirar"), { target: { value: "p3" } });
    fireEvent.click(within(form).getByRole("button", { name: "Adicionar restrição" }));
    await waitFor(() => expect(addExclusion).toHaveBeenCalledWith("e1", { giverId: "p2", receiverId: "p3", mutual: true }));
    expect(await screen.findByText("Carla e Diego não se tiram")).toBeTruthy();

    fireEvent.click(screen.getByRole("button", { name: "Remover restrição: Ana e Bruno não se tiram" }));
    await waitFor(() => expect(deleteExclusion).toHaveBeenCalledTimes(2));
    expect(deleteExclusion.mock.calls.map((c) => c[1]).sort()).toEqual(["x1", "x2"]);
  });

  it("reissues a token and shows it once", async () => {
    const reissueToken = vi.fn().mockResolvedValue("tok_123");
    renderApp({ getEvent: vi.fn().mockResolvedValue(detail()), reissueToken }, "#/eventos/e1");
    fireEvent.click((await screen.findAllByRole("button", { name: "Novo acesso" }))[0]!);
    fireEvent.click(within(await screen.findByRole("dialog", { name: "Gerar novo acesso para Ana?" })).getByRole("button", { name: "Gerar acesso" }));
    expect(await screen.findByText("tok_123")).toBeTruthy();
    expect(screen.getByText("https://secreto.puts.koaladevelopments.com/j/K7XP4M#t=tok_123")).toBeTruthy();
    expect(reissueToken).toHaveBeenCalledWith("e1", "p0");
  });
});
