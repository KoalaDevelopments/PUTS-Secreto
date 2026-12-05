import { describe, expect, it, vi } from "vitest";
import { act, renderHook, waitFor } from "@testing-library/react";
import type { ReactNode } from "react";
import { QueryClient } from "@tanstack/react-query";
import { CoreProvider } from "../CoreProvider";
import type { AdminApi } from "../api/admin";
import { ApiError } from "../api/errors";
import type { AdminEventDetailResponse, Event } from "../api/contract";
import { useEvent, useEvents, useCreateEvent, useDeleteEvent } from "./events";
import { useAddExclusion, useDeleteExclusion } from "./exclusions";
import { useDraw } from "./draw";

const event = (over: Partial<Event> = {}): Event => ({
  id: "e1", name: "Natal", code: "ABC234", eventDate: null, suggestedValueCents: null, currency: "BRL",
  status: "open", participantCount: 3, createdAt: "2026-12-05T00:00:00Z", drawnAt: null,
  joinUrl: "https://secreto.puts.koaladevelopments.com/j/ABC234", ...over,
});
const detail = (): AdminEventDetailResponse => ({
  event: event(),
  participants: ["a", "b", "c"].map((id) => ({ id, name: id, joinedAt: "", wishlistCount: 0 })),
  exclusions: [{ id: "x1", giverId: "a", receiverId: "b" }, { id: "x2", giverId: "b", receiverId: "a" }],
});

function setup(over: Partial<AdminApi>) {
  const api = over as AdminApi;
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  const wrapper = ({ children }: { children: ReactNode }) => <CoreProvider api={api} client={client}>{children}</CoreProvider>;
  return { client, wrapper };
}

describe("hooks", () => {
  it("useEvents + useCreateEvent prepends the new event", async () => {
    const created = event({ id: "e2", name: "Novo" });
    const { wrapper } = setup({ listEvents: vi.fn().mockResolvedValueOnce([event()]).mockResolvedValue([created, event()]), createEvent: vi.fn().mockResolvedValue(created) });
    const { result } = renderHook(() => ({ list: useEvents(), create: useCreateEvent() }), { wrapper });
    await waitFor(() => expect(result.current.list.data).toHaveLength(1));
    await act(() => result.current.create.mutateAsync({ name: "Novo" }));
    await waitFor(() => expect(result.current.list.data?.map((e) => e.id)).toEqual(["e2", "e1"]));
  });

  it("exposes a typed ApiError", async () => {
    const { wrapper } = setup({ getEvent: vi.fn().mockRejectedValue(new ApiError("not_found", 404)) });
    const { result } = renderHook(() => useEvent("nope"), { wrapper });
    await waitFor(() => expect(result.current.isError).toBe(true));
    expect(result.current.error?.code).toBe("not_found");
  });

  it("useEvent stays idle without an id", () => {
    const getEvent = vi.fn();
    const { wrapper } = setup({ getEvent });
    const { result } = renderHook(() => useEvent(undefined), { wrapper });
    expect(result.current.fetchStatus).toBe("idle");
    expect(getEvent).not.toHaveBeenCalled();
  });

  it("exclusions update the detail cache", async () => {
    const added = [...detail().exclusions, { id: "x3", giverId: "c", receiverId: "a" }];
    const deleteExclusion = vi.fn().mockResolvedValue(undefined);
    const { wrapper } = setup({ getEvent: vi.fn().mockResolvedValue(detail()), addExclusion: vi.fn().mockResolvedValue(added), deleteExclusion });
    const { result } = renderHook(() => ({ d: useEvent("e1"), add: useAddExclusion("e1"), del: useDeleteExclusion("e1") }), { wrapper });
    await waitFor(() => expect(result.current.d.data).toBeDefined());
    await act(() => result.current.add.mutateAsync({ giverId: "c", receiverId: "a", mutual: false }));
    await waitFor(() => expect(result.current.d.data?.exclusions.map((x) => x.id)).toEqual(["x1", "x2", "x3"]));
    await act(() => result.current.del.mutateAsync(["x1", "x2"]));
    expect(deleteExclusion).toHaveBeenCalledTimes(2);
    await waitFor(() => expect(result.current.d.data?.exclusions.map((x) => x.id)).toEqual(["x3"]));
  });

  it("useDraw marks the event drawn, and surfaces draw_impossible", async () => {
    const draw = vi.fn()
      .mockRejectedValueOnce(new ApiError("draw_impossible", 422, "Restrições impedem o sorteio"))
      .mockResolvedValueOnce(event({ status: "drawn", drawnAt: "2026-12-05T01:00:00Z" }));
    const { wrapper } = setup({ getEvent: vi.fn().mockResolvedValue(detail()), draw });
    const { result } = renderHook(() => ({ d: useEvent("e1"), draw: useDraw("e1") }), { wrapper });
    await waitFor(() => expect(result.current.d.data).toBeDefined());
    await act(async () => { await result.current.draw.mutateAsync().catch(() => {}); });
    await waitFor(() => expect(result.current.draw.error?.code).toBe("draw_impossible"));
    expect(result.current.draw.error?.message).toBe("Restrições impedem o sorteio");
    await act(() => result.current.draw.mutateAsync());
    await waitFor(() => expect(result.current.d.data?.event.status).toBe("drawn"));
  });

  it("useDeleteEvent removes it from the list", async () => {
    const { wrapper } = setup({ listEvents: vi.fn().mockResolvedValue([event(), event({ id: "e2" })]), deleteEvent: vi.fn().mockResolvedValue(undefined) });
    const { result } = renderHook(() => ({ list: useEvents(), del: useDeleteEvent() }), { wrapper });
    await waitFor(() => expect(result.current.list.data).toHaveLength(2));
    await act(() => result.current.del.mutateAsync("e1"));
    await waitFor(() => expect(result.current.list.data?.map((e) => e.id)).toEqual(["e2"]));
  });
});
