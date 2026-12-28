import { useEffect, useMemo, useRef, useState, type PointerEvent as ReactPointerEvent } from 'react'
import { useQueryClient } from '@tanstack/react-query'
import { Link, useParams } from 'react-router'
import { BoardFilters } from '@/components/BoardFilters'
import { ColumnDialog } from '@/components/ColumnDialog'
import { Dialog } from '@/components/Dialog'
import { changedValues, confirmRemoval, ErrorMessage, Form } from '@/components/Form'
import { ProjectFields } from '@/components/Projects'
import { QueryState } from '@/components/QueryState'
import { useTeamContext } from '@/components/TeamLayout'
import { TicketCard } from '@/components/TicketCard'
import { NewTicketDialog, TicketDialog } from '@/components/TicketDialog'
import { api } from '@/lib/api'
import { alreadyPlaced, dropTargetAt, resolveDrop, sameDrop, type DropTarget } from '@/lib/boardDrag'
import {
  emptyFilters,
  filtersActive,
  loadMoreTickets,
  ticketsKey,
  useBoard,
  useMoveTicket,
  useTickets,
  type Board,
  type Ticket,
  type TicketFilters,
  type TicketPage,
} from '@/lib/projects'
import { useMemberships, useTeamMutation } from '@/lib/teams'

const DRAG_THRESHOLD = 6

type OpenDialog = { ticketId: number } | { newIn: number } | null

export function ProjectPage() {
  const { team } = useTeamContext()
  const projectId = Number(useParams().projectId)
  const board = useBoard(team.id, projectId)

  return (
    <>
      <Link to={`/teams/${team.id}`}>Back to {team.name}</Link>
      <QueryState query={board}>
        {(project) => (
          <>
            <ProjectHeader teamId={team.id} board={project} />
            <BoardLoader teamId={team.id} board={project} />
          </>
        )}
      </QueryState>
    </>
  )
}

function BoardLoader({ teamId, board }: { teamId: number; board: Board }) {
  const [filters, setFilters] = useState<TicketFilters>(emptyFilters)
  const [applied, setApplied] = useState<TicketFilters>(emptyFilters)
  const tickets = useTickets(teamId, board.id, applied)

  useEffect(() => {
    const timeout = window.setTimeout(() => setApplied(filters), filters.query === applied.query ? 0 : 200)
    return () => window.clearTimeout(timeout)
  }, [filters, applied.query])

  return (
    <QueryState query={tickets}>
      {(page) => (
        <BoardView
          key={board.id}
          teamId={teamId}
          board={board}
          page={page}
          filters={filters}
          applied={applied}
          onFilters={setFilters}
        />
      )}
    </QueryState>
  )
}

function ProjectHeader({ teamId, board }: { teamId: number; board: Board }) {
  const [isEditing, setIsEditing] = useState(false)
  const [isEditingColumns, setIsEditingColumns] = useState(false)
  const toggleArchived = useTeamMutation(teamId, 'projects', (path) =>
    api('POST', `${path}/${board.id}/${board.archived ? 'restore' : 'archive'}`),
  )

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
      {isEditingColumns && <ColumnDialog teamId={teamId} board={board} onClose={() => setIsEditingColumns(false)} />}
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
  board,
  page,
  filters,
  applied,
  onFilters,
}: {
  teamId: number
  board: Board
  page: TicketPage
  filters: TicketFilters
  applied: TicketFilters
  onFilters: (filters: TicketFilters) => void
}) {
  const { data: members } = useMemberships(teamId)
  const queryClient = useQueryClient()
  const move = useMoveTicket(teamId, board.id, applied)
  const [dialog, setDialog] = useState<OpenDialog>(null)
  const [draggingId, setDraggingId] = useState<number | null>(null)
  const [dropTarget, setDropTarget] = useState<DropTarget | null>(null)
  const [loadingColumn, setLoadingColumn] = useState<number | null>(null)
  const dragged = useRef(false)
  const preview = useRef<HTMLDivElement>(null)
  const closeDialog = () => setDialog(null)
  const filtering = filtersActive(applied)
  const tickets = page.tickets

  const names = useMemo(() => new Map(members?.map((member) => [member.user_id, member.name])), [members])
  const ticketsByColumn = useMemo(() => {
    const groups = new Map<number, Ticket[]>()
    for (const ticket of tickets) {
      const group = groups.get(ticket.column_id)
      if (group) group.push(ticket)
      else groups.set(ticket.column_id, [ticket])
    }
    return groups
  }, [tickets])
  const draggedTicket = draggingId ? tickets.find((ticket) => ticket.id === draggingId) : undefined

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
      setDraggingId(ticketId)
      requestAnimationFrame(() => {
        if (!preview.current) return
        preview.current.style.left = `${moveEvent.clientX}px`
        preview.current.style.top = `${moveEvent.clientY}px`
      })
      const next = dropTargetAt(moveEvent.clientX, moveEvent.clientY, ticketId)
      setDropTarget((current) => (sameDrop(current, next) ? current : next))
    }

    const stop = (upEvent: PointerEvent) => {
      window.removeEventListener('pointermove', onMove)
      window.removeEventListener('pointerup', stop)
      window.removeEventListener('pointercancel', cancel)
      setDraggingId(null)
      setDropTarget(null)
      if (!active) return

      const visual = dropTargetAt(upEvent.clientX, upEvent.clientY, ticketId)
      const ticket = tickets.find((item) => item.id === ticketId)
      if (!visual || !ticket) return
      const nextId = page.next_ids[String(visual.columnId)]
      const target = resolveDrop(visual, nextId)
      if (alreadyPlaced(tickets, ticket, target, page.next_ids[String(ticket.column_id)])) return
      move.mutate({ id: ticket.id, column_id: target.columnId, before_id: target.beforeId })
    }

    const cancel = () => {
      window.removeEventListener('pointermove', onMove)
      window.removeEventListener('pointerup', stop)
      window.removeEventListener('pointercancel', cancel)
      setDraggingId(null)
      setDropTarget(null)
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

  const showMore = async (columnId: number) => {
    const columnTickets = ticketsByColumn.get(columnId) ?? []
    const afterId = columnTickets[columnTickets.length - 1]?.id
    if (!afterId) return
    setLoadingColumn(columnId)
    try {
      const next = await loadMoreTickets(teamId, board.id, applied, columnId, afterId)
      queryClient.setQueryData<TicketPage>(ticketsKey(teamId, board.id, applied), (current) =>
        current && {
          ...current,
          tickets: [...current.tickets, ...next.tickets],
          next_ids: { ...current.next_ids, [columnId]: next.next_ids[String(columnId)] ?? null },
        },
      )
    } finally {
      setLoadingColumn(null)
    }
  }

  return (
    <>
      {move.error && <ErrorMessage error={move.error} />}
      <BoardFilters
        filters={filters}
        members={members}
        matching={page.matching}
        total={page.total}
        onChange={onFilters}
      />
      {filtering && page.matching === 0 && <p className="muted">No tickets match these filters.</p>}
      <div className="board">
        {board.columns.map((column) => {
          const columnTickets = ticketsByColumn.get(column.id) ?? []
          const droppingHere = dropTarget?.columnId === column.id
          const nextId = page.next_ids[String(column.id)]
          return (
            <section
              key={column.id}
              className={droppingHere ? 'column drop-target' : 'column'}
              data-column-id={column.id}
              aria-labelledby={`column-${column.id}`}
            >
              <h2 id={`column-${column.id}`}>
                {column.name}{' '}
                <span className="muted">{filtering ? columnTickets.length : column.ticket_count}</span>
              </h2>
              <ul>
                {columnTickets.map((ticket) => (
                  <TicketCard
                    key={ticket.id}
                    ticket={ticket}
                    assignee={ticket.assignee_id ? names.get(ticket.assignee_id) : undefined}
                    draggable={!board.archived}
                    dragging={draggingId === ticket.id}
                    dropBefore={droppingHere && dropTarget.beforeId === ticket.id}
                    onOpen={openTicket}
                    onPointerDown={startDrag}
                  />
                ))}
              </ul>
              {nextId != null && (
                <button
                  type="button"
                  className="secondary"
                  disabled={loadingColumn === column.id}
                  onClick={() => showMore(column.id)}
                >
                  Show more
                </button>
              )}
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
      {draggingId && draggedTicket && (
        <div ref={preview} className="drag-preview">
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
