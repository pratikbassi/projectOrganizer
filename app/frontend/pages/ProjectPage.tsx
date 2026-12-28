import { memo, useMemo, useRef, useState, type PointerEvent as ReactPointerEvent } from 'react'
import { Link, useParams } from 'react-router'
import { ColumnDialog } from '@/components/ColumnDialog'
import { Dialog } from '@/components/Dialog'
import { changedValues, ErrorMessage, Form } from '@/components/Form'
import { ProjectFields } from '@/components/Projects'
import { QueryState } from '@/components/QueryState'
import { useTeamContext } from '@/components/TeamLayout'
import { NewTicketDialog, TicketDialog } from '@/components/TicketDialog'
import { api } from '@/lib/api'
import {
  emptyFilters,
  filtersActive,
  priorities,
  ticketMatches,
  useBoard,
  useMoveTicket,
  useTickets,
  type Board,
  type Ticket,
  type TicketFilters,
} from '@/lib/projects'
import { useMemberships, useTeamMutation } from '@/lib/teams'

const DRAG_THRESHOLD = 6

type DropTarget = { columnId: number; beforeId: number | null }
type OpenDialog = { ticketId: number } | { newIn: number } | null

export function ProjectPage() {
  const { team, user } = useTeamContext()
  const projectId = Number(useParams().projectId)
  const board = useBoard(team.id, projectId)
  const tickets = useTickets(team.id, projectId)

  return (
    <>
      <Link to={`/teams/${team.id}`}>Back to {team.name}</Link>
      <QueryState query={board}>
        {(project) => (
          <>
            <ProjectHeader teamId={team.id} board={project} tickets={tickets.data} />
            <QueryState query={tickets}>
              {(list) => (
                <BoardView key={project.id} teamId={team.id} userId={user.id} board={project} tickets={list} />
              )}
            </QueryState>
          </>
        )}
      </QueryState>
    </>
  )
}

function ProjectHeader({ teamId, board, tickets }: { teamId: number; board: Board; tickets?: Ticket[] }) {
  const [isEditing, setIsEditing] = useState(false)
  const [isEditingColumns, setIsEditingColumns] = useState(false)
  const toggleArchived = useTeamMutation(teamId, 'projects', (path) =>
    api('POST', `${path}/${board.id}/${board.archived ? 'restore' : 'archive'}`),
  )
  const ticketCounts = useMemo(() => {
    const counts = new Map<number, number>()
    for (const ticket of tickets ?? []) counts.set(ticket.column_id, (counts.get(ticket.column_id) ?? 0) + 1)
    return counts
  }, [tickets])

  return (
    <header className="project-header">
      <h1>{board.name}</h1>
      {board.archived && <span className="badge">Archived</span>}
      <div className="actions">
        {!board.archived && (
          <>
            <button type="button" className="secondary" onClick={() => setIsEditing(true)}>
              Edit project
            </button>
            <button type="button" className="secondary" onClick={() => setIsEditingColumns(true)}>
              Edit columns
            </button>
          </>
        )}
        <button
          type="button"
          className="secondary"
          disabled={toggleArchived.isPending}
          onClick={() => toggleArchived.mutate()}
        >
          {board.archived ? 'Restore project' : 'Archive project'}
        </button>
      </div>
      {board.description && <p className="muted">{board.description}</p>}
      {toggleArchived.error && <ErrorMessage error={toggleArchived.error} />}
      {isEditing && <EditProjectDialog teamId={teamId} project={board} onClose={() => setIsEditing(false)} />}
      {isEditingColumns && (
        <ColumnDialog
          teamId={teamId}
          board={board}
          ticketCounts={ticketCounts}
          ticketsLoaded={tickets !== undefined}
          onClose={() => setIsEditingColumns(false)}
        />
      )}
    </header>
  )
}

function EditProjectDialog({ teamId, project, onClose }: { teamId: number; project: Board; onClose: () => void }) {
  const [initial] = useState(project)
  const save = useTeamMutation(teamId, 'projects', (path, values: object) =>
    api('PATCH', `${path}/${initial.id}`, changedValues(initial, values)),
  )

  return (
    <Dialog title="Edit project" onClose={onClose}>
      {(close) => (
        <Form mutation={save} submitLabel="Save project" onSuccess={close}>
          <ProjectFields project={initial} />
        </Form>
      )}
    </Dialog>
  )
}

function BoardView({
  teamId,
  userId,
  board,
  tickets,
}: {
  teamId: number
  userId: number
  board: Board
  tickets: Ticket[]
}) {
  const { data: members } = useMemberships(teamId)
  const move = useMoveTicket(teamId, board.id)
  const [dialog, setDialog] = useState<OpenDialog>(null)
  const [filters, setFilters] = useState<TicketFilters>(emptyFilters)
  const [drag, setDrag] = useState<{ ticketId: number; x: number; y: number } | null>(null)
  const dragged = useRef(false)
  const closeDialog = () => setDialog(null)
  const today = localDate()
  const filtering = filtersActive(filters)

  const names = useMemo(() => new Map(members?.map((member) => [member.user_id, member.name])), [members])
  const visibleTickets = useMemo(
    () => (filtering ? tickets.filter((ticket) => ticketMatches(ticket, filters, { userId, today })) : tickets),
    [tickets, filters, filtering, userId, today],
  )
  const ticketsByColumn = useMemo(() => {
    const groups = new Map<number, Ticket[]>()
    for (const ticket of visibleTickets) {
      const group = groups.get(ticket.column_id)
      if (group) group.push(ticket)
      else groups.set(ticket.column_id, [ticket])
    }
    return groups
  }, [visibleTickets])
  const dropTarget = drag ? dropTargetAt(drag.x, drag.y, drag.ticketId) : null
  const draggedTicket = drag ? tickets.find((ticket) => ticket.id === drag.ticketId) : undefined

  const startDrag = (ticketId: number, event: ReactPointerEvent) => {
    if (board.archived || event.button !== 0) return

    dragged.current = false
    const startX = event.clientX
    const startY = event.clientY
    let active = false

    const onMove = (moveEvent: PointerEvent) => {
      if (!active && Math.hypot(moveEvent.clientX - startX, moveEvent.clientY - startY) < DRAG_THRESHOLD) return
      active = true
      dragged.current = true
      setDrag({ ticketId, x: moveEvent.clientX, y: moveEvent.clientY })
    }

    const stop = (upEvent: PointerEvent) => {
      window.removeEventListener('pointermove', onMove)
      window.removeEventListener('pointerup', stop)
      window.removeEventListener('pointercancel', cancel)
      setDrag(null)
      if (!active) return

      const target = dropTargetAt(upEvent.clientX, upEvent.clientY, ticketId)
      const ticket = tickets.find((item) => item.id === ticketId)
      if (!target || !ticket || alreadyPlaced(tickets, ticket, target)) return
      move.mutate({ id: ticket.id, column_id: target.columnId, before_id: target.beforeId })
    }

    const cancel = () => {
      window.removeEventListener('pointermove', onMove)
      window.removeEventListener('pointerup', stop)
      window.removeEventListener('pointercancel', cancel)
      setDrag(null)
    }

    window.addEventListener('pointermove', onMove)
    window.addEventListener('pointerup', stop)
    window.addEventListener('pointercancel', cancel)
  }

  const openTicket = (ticketId: number) => {
    if (dragged.current) {
      dragged.current = false
      return
    }
    setDialog({ ticketId })
  }

  return (
    <>
      {move.error && <ErrorMessage error={move.error} />}
      <BoardFilters
        filters={filters}
        members={members}
        matching={visibleTickets.length}
        total={tickets.length}
        onChange={setFilters}
      />
      {filtering && visibleTickets.length === 0 && <p className="muted">No tickets match these filters.</p>}
      <div className="board">
        {board.columns.map((column) => {
          const columnTickets = ticketsByColumn.get(column.id) ?? []
          const droppingHere = dropTarget?.columnId === column.id
          return (
            <section
              key={column.id}
              className={droppingHere ? 'column drop-target' : 'column'}
              data-column-id={column.id}
              aria-labelledby={`column-${column.id}`}
            >
              <h2 id={`column-${column.id}`}>
                {column.name} <span className="muted">{columnTickets.length}</span>
              </h2>
              <ul>
                {columnTickets.map((ticket) => (
                  <TicketCard
                    key={ticket.id}
                    ticket={ticket}
                    assignee={ticket.assignee_id ? names.get(ticket.assignee_id) : undefined}
                    draggable={!board.archived}
                    dragging={drag?.ticketId === ticket.id}
                    dropBefore={droppingHere && dropTarget.beforeId === ticket.id}
                    onOpen={openTicket}
                    onPointerDown={startDrag}
                  />
                ))}
              </ul>
              {!board.archived && (
                <button
                  type="button"
                  className="secondary"
                  aria-label={`Add ticket to ${column.name}`}
                  onClick={() => setDialog({ newIn: column.id })}
                >
                  Add ticket
                </button>
              )}
            </section>
          )
        })}
      </div>
      {drag && draggedTicket && (
        <div className="drag-preview" style={{ left: drag.x, top: drag.y }}>
          {draggedTicket.title}
        </div>
      )}
      {dialog && 'ticketId' in dialog && (
        <TicketDialog teamId={teamId} board={board} ticketId={dialog.ticketId} onClose={closeDialog} />
      )}
      {dialog && 'newIn' in dialog && (
        <NewTicketDialog teamId={teamId} board={board} columnId={dialog.newIn} onClose={closeDialog} />
      )}
    </>
  )
}

type CardProps = {
  ticket: Ticket
  assignee?: string
  draggable: boolean
  dragging: boolean
  dropBefore: boolean
  onOpen: (ticketId: number) => void
  onPointerDown: (ticketId: number, event: ReactPointerEvent) => void
}

/** Memoized so that a live update only re-renders the tickets it changed. */
const TicketCard = memo(function TicketCard({
  ticket,
  assignee,
  draggable,
  dragging,
  dropBefore,
  onOpen,
  onPointerDown,
}: CardProps) {
  const className = ['ticket', dragging && 'dragging', dropBefore && 'drop-before'].filter(Boolean).join(' ')

  return (
    <li
      className={className}
      data-ticket-id={ticket.id}
      onPointerDown={draggable ? (event) => onPointerDown(ticket.id, event) : undefined}
    >
      <button type="button" className="secondary" onClick={() => onOpen(ticket.id)}>
        <strong>{ticket.title}</strong>
        <span className="ticket-details">
          <span className={`badge ${ticket.priority}`}>{priorities[ticket.priority]}</span>
          {ticket.due_on && <span>Due {formatDate(ticket.due_on)}</span>}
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

function BoardFilters({
  filters,
  members,
  matching,
  total,
  onChange,
}: {
  filters: TicketFilters
  members?: { user_id: number; name: string }[]
  matching: number
  total: number
  onChange: (filters: TicketFilters) => void
}) {
  const set = (patch: Partial<TicketFilters>) => onChange({ ...filters, ...patch })
  const active = filtersActive(filters)

  return (
    <form className="board-filters" onSubmit={(event) => event.preventDefault()}>
      <label className="field">
        Search
        <input
          type="search"
          value={filters.query}
          autoComplete="off"
          placeholder="Ticket title"
          onChange={(event) => set({ query: event.target.value })}
        />
      </label>
      <label className="field">
        Assignee
        <select value={filters.assignee} onChange={(event) => set({ assignee: event.target.value })}>
          <option value="">Anyone</option>
          <option value="me">Me</option>
          <option value="unassigned">Unassigned</option>
          {members?.map((member) => (
            <option key={member.user_id} value={member.user_id}>
              {member.name}
            </option>
          ))}
        </select>
      </label>
      <label className="field">
        Priority
        <select value={filters.priority} onChange={(event) => set({ priority: event.target.value })}>
          <option value="">Any</option>
          {Object.entries(priorities).map(([value, label]) => (
            <option key={value} value={value}>
              {label}
            </option>
          ))}
        </select>
      </label>
      <label className="field">
        Due
        <select value={filters.due} onChange={(event) => set({ due: event.target.value })}>
          <option value="">Any</option>
          <option value="overdue">Overdue</option>
          <option value="dated">Has a due date</option>
          <option value="undated">No due date</option>
        </select>
      </label>
      {active && (
        <button type="button" className="secondary" onClick={() => onChange(emptyFilters)}>
          Clear filters
        </button>
      )}
      {active && (
        <p className="muted">
          Showing {matching} of {total} {total === 1 ? 'ticket' : 'tickets'}
        </p>
      )}
    </form>
  )
}

/** Reads the date in local time. Without a time, browsers assume UTC and can show the day before. */
function formatDate(date: string) {
  return new Date(`${date}T00:00`).toLocaleDateString(undefined, { month: 'short', day: 'numeric', year: 'numeric' })
}

function localDate() {
  const now = new Date()
  const month = String(now.getMonth() + 1).padStart(2, '0')
  const day = String(now.getDate()).padStart(2, '0')
  return `${now.getFullYear()}-${month}-${day}`
}

function dropTargetAt(x: number, y: number, draggingId: number): DropTarget | null {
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

function alreadyPlaced(tickets: Ticket[], ticket: Ticket, target: DropTarget) {
  if (ticket.column_id !== target.columnId) return false
  const columnTickets = tickets.filter((item) => item.column_id === ticket.column_id)
  const index = columnTickets.findIndex((item) => item.id === ticket.id)
  if (target.beforeId == null) return index === columnTickets.length - 1
  return columnTickets[index + 1]?.id === target.beforeId
}
