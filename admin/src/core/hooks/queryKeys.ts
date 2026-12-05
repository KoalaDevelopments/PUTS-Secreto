export const queryKeys = {
  events: ["admin", "events"] as const,
  event: (eventId: string) => ["admin", "events", eventId] as const,
};
