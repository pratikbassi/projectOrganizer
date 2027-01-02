import { memo, type PointerEvent as ReactPointerEvent } from 'react'
import { priorities, type Ticket } from '@/lib/projects'

type Props = {
  ticket: Ticket
  assignee?: string
  team?: string
  draggable: boolean
  dragging: boolean
  dropBefore: boolean
  onOpen: (ticketId: number) => void
  onPointerDown: (ticketId: number, event: ReactPointerEvent) => void
}

/** Memoized so that a live update only re-renders the tickets it changed. */
export const TicketCard = memo(function TicketCard({
  ticket,
  assignee,
  team,
  draggable,
  dragging,
  dropBefore,
  onOpen,
  onPointerDown,
}: Props) {
  const className = ['ticket', dragging && 'dragging', dropBefore && 'drop-before'].filter(Boolean).join(' ')
  const overdue = ticket.due_on ? isOverdue(ticket.due_on) : false

  return (
    <li
      className={className}
      data-ticket-id={ticket.id}
      onPointerDown={draggable ? (event) => onPointerDown(ticket.id, event) : undefined}
    >
      <button type="button" onClick={() => onOpen(ticket.id)}>
        <strong>{ticket.title}</strong>
        <span className="ticket-details">
          <span className={`badge ${ticket.priority}`}>{priorities[ticket.priority]}</span>
          {ticket.blocked && <span className="badge high">Blocked</span>}
          {team && <span>{team}</span>}
          {ticket.due_on && (
            <span className={overdue ? 'overdue' : undefined}>
              Due {formatDate(ticket.due_on)}
              {overdue ? ' · Overdue' : ''}
            </span>
          )}
          <span>{assignee ?? 'Unassigned'}</span>
          {ticket.comments_count > 0 && (
            <span>
              {ticket.comments_count} {ticket.comments_count === 1 ? 'comment' : 'comments'}
            </span>
          )}
        </span>
      </button>
    </li>
  )
})

/** Reads the date in local time. Without a time, browsers assume UTC and can show the day before. */
function formatDate(date: string) {
  return new Date(`${date}T00:00`).toLocaleDateString(undefined, { month: 'short', day: 'numeric', year: 'numeric' })
}

function isOverdue(date: string) {
  const today = new Date()
  const local = `${today.getFullYear()}-${String(today.getMonth() + 1).padStart(2, '0')}-${String(today.getDate()).padStart(2, '0')}`
  return date < local
}
