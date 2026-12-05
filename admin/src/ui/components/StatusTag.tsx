import type { EventStatus } from "@core";
import { Tag } from "../kodev";

export function StatusTag({ status }: { status: EventStatus }) {
  return status === "drawn" ? <Tag tone="success">Sorteado</Tag> : <Tag>Aberto</Tag>;
}
