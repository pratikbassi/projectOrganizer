import type { Ticket } from '@/lib/projects'

export type DropTarget = { columnId: number; beforeId: number | null }

export function dropTargetAt(x: number, y: number, draggingId: number): DropTarget | null {
  const column = document.elementFromPoint(x, y)?.closest<HTMLElement>('[data-column-id]')
  if (!column) return null

  const columnId = Number(column.dataset.columnId)
  const cards = [...column.querySelectorAll<HTMLElement>('[data-ticket-id]')].filter(
    (card) => Number(card.dataset.ticketId) !== draggingId,
  )
  for (const card of cards) {
    const rect = card.getBoundingClientRect()
    if (y <= rect.top + rect.height / 2) return { columnId, beforeId: Number(card.dataset.ticketId) }
  }
  return { columnId, beforeId: null }
}

/** A drop at the visual end sits in front of the next unloaded ticket, or at the end of the column. */
export function resolveDrop(target: DropTarget, nextId: number | null | undefined): DropTarget {
  if (target.beforeId != null) return target
  return { columnId: target.columnId, beforeId: nextId ?? null }
}

export function alreadyPlaced(
  tickets: Ticket[],
  ticket: Ticket,
  target: DropTarget,
  nextId: number | null | undefined,
) {
  if (ticket.column_id !== target.columnId) return false
  const columnTickets = tickets.filter((item) => item.column_id === ticket.column_id)
  const index = columnTickets.findIndex((item) => item.id === ticket.id)
  if (target.beforeId == null) return index === columnTickets.length - 1 && nextId == null
  if (columnTickets[index + 1]?.id === target.beforeId) return true
  return index === columnTickets.length - 1 && target.beforeId === nextId
}

export function sameDrop(left: DropTarget | null, right: DropTarget | null) {
  return left?.columnId === right?.columnId && left?.beforeId === right?.beforeId
}
