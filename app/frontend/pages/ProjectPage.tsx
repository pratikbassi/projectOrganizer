import { useCallback, useEffect, useMemo, useRef, useState, type PointerEvent as ReactPointerEvent } from 'react'
import { useQueryClient } from '@tanstack/react-query'
import { Link, useParams } from 'react-router'
import { BoardFilters } from '@/components/BoardFilters'
import { ColumnDialog } from '@/components/ColumnDialog'
import { Dialog } from '@/components/Dialog'
import { changedValues, ErrorMessage, Form } from '@/components/Form'
import { ProjectFields } from '@/components/Projects'
import { Loading, QueryState } from '@/components/QueryState'
import { ShareDialog } from '@/components/ShareDialog'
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
  useProjectMutation,
  useParticipants,
  useTickets,
  type Board,
  type Ticket,
  type TicketFilters,
  type TicketPage,
} from '@/lib/projects'

const DRAG_THRESHOLD = 6
const TOUCH_HOLD_MS = 250
const SEARCH_DEBOUNCE_MS = 1000

type OpenDialog = { ticketId: number } | { newIn: number } | null

export function ProjectPage() {
  const { team } = useTeamContext()
  const projectId = Number(useParams().projectId)
  const board = useBoard(projectId)

  return (
    <>
      <Link to={`/teams/${team.id}`} className="back-link">
        Back to {team.name}
      </Link>
      <QueryState query={board}>
        {(project) => (
          <>
            <ProjectHeader board={project} />
            <BoardLoader board={project} />
          </>
        )}
      </QueryState>
    </>
  )
}

function BoardLoader({ board }: { board: Board }) {
  const [filters, setFilters] = useState<TicketFilters>(emptyFilters)
  const [applied, setApplied] = useState<TicketFilters>(emptyFilters)
  const tickets = useTickets(board.id, applied)
  const { data: members } = useParticipants(board.id)
  const loading = filters.query !== applied.query || tickets.isFetching

  useEffect(() => {
    const timeout = window.setTimeout(
      () => setApplied(filters),
      filters.query === applied.query ? 0 : SEARCH_DEBOUNCE_MS,
    )
    return () => window.clearTimeout(timeout)
  }, [filters, applied.query])

  return (
    <>
      <BoardFilters
        filters={filters}
        members={members}
        teams={board.teams}
        matching={tickets.data?.matching ?? 0}
        total={tickets.data?.total ?? 0}
        loading={loading}
        onChange={setFilters}
      />
      {tickets.error && !tickets.data && <ErrorMessage error={tickets.error} />}
      {tickets.data ? (
        <div className="loaded">
          <BoardView key={board.id} board={board} page={tickets.data} applied={applied} />
        </div>
      ) : (
        !tickets.error && <Loading />
      )}
    </>
  )
}

function ProjectHeader({ board }: { board: Board }) {
  const [isEditing, setIsEditing] = useState(false)
  const [isEditingColumns, setIsEditingColumns] = useState(false)
  const [isSharing, setIsSharing] = useState(false)
  const toggleArchived = useProjectMutation(board.id, () =>
    api('POST', `/projects/${board.id}/${board.archived ? 'restore' : 'archive'}`),
  )

  return (
    <header className="project-header">
      <h1>{board.name}</h1>
      {board.archived && <span className="badge">Archived</span>}
      {board.teams.length > 1 && <span className="badge">Shared</span>}
      <div className="actions">
        {board.can_manage && !board.archived && (
          <>
            <button type="button" className="secondary" onClick={() => setIsEditing(true)}>
              Edit project
            </button>
            <button type="button" className="secondary" onClick={() => setIsSharing(true)}>
              Share
            </button>
          </>
        )}
        {board.can_edit && (
          <button type="button" className="secondary" onClick={() => setIsEditingColumns(true)}>
            Edit columns
          </button>
        )}
        {board.can_manage && (
          <button
            type="button"
            className="secondary"
            disabled={toggleArchived.isPending}
            onClick={() => toggleArchived.mutate()}
          >
            {board.archived ? 'Restore project' : 'Archive project'}
          </button>
        )}
      </div>
      {board.description && <p className="muted">{board.description}</p>}
      {board.team.name && <p className="muted">Owned by {board.team.name}</p>}
      {toggleArchived.error && <ErrorMessage error={toggleArchived.error} />}
      {isEditing && <EditProjectDialog project={board} onClose={() => setIsEditing(false)} />}
      {isEditingColumns && <ColumnDialog board={board} onClose={() => setIsEditingColumns(false)} />}
      {isSharing && <ShareDialog board={board} onClose={() => setIsSharing(false)} />}
    </header>
  )
}

function EditProjectDialog({ project, onClose }: { project: Board; onClose: () => void }) {
  const [initial] = useState(project)
  const save = useProjectMutation(project.id, (values: object) =>
    api('PATCH', `/projects/${initial.id}`, changedValues(initial, values)),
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

function BoardView({ board, page, applied }: { board: Board; page: TicketPage; applied: TicketFilters }) {
  const { data: members } = useParticipants(board.id)
  const queryClient = useQueryClient()
  const move = useMoveTicket(board.id, applied)
  const [dialog, setDialog] = useState<OpenDialog>(null)
  const [draggingId, setDraggingId] = useState<number | null>(null)
  const [dropTarget, setDropTarget] = useState<DropTarget | null>(null)
  const [loadingColumn, setLoadingColumn] = useState<number | null>(null)
  const dragged = useRef(false)
  const preview = useRef<HTMLDivElement>(null)
  const closeDialog = () => setDialog(null)
  const filtering = filtersActive(applied)
  const tickets = page.tickets
  const teamNames = useMemo(() => new Map(board.teams.map((team) => [team.id, team.name])), [board.teams])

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

  const startDrag = useCallback(
    (ticketId: number, event: ReactPointerEvent) => {
      if (!board.can_edit || event.button !== 0) return

      dragged.current = false
      const startX = event.clientX
      const startY = event.clientY
      const touch = event.pointerType === 'touch'
      let active = false
      let ready = !touch
      let holdTimer = 0

      const clearHold = () => {
        if (holdTimer) window.clearTimeout(holdTimer)
        holdTimer = 0
      }

      const onMove = (moveEvent: PointerEvent) => {
        const distance = Math.hypot(moveEvent.clientX - startX, moveEvent.clientY - startY)
        if (!ready) {
          if (distance >= DRAG_THRESHOLD) cancel()
          return
        }
        if (!active && distance < DRAG_THRESHOLD) return
        active = true
        dragged.current = true
        if (moveEvent.cancelable) moveEvent.preventDefault()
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
        cleanup()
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
        cleanup()
        setDraggingId(null)
        setDropTarget(null)
      }

      const cleanup = () => {
        clearHold()
        window.removeEventListener('pointermove', onMove)
        window.removeEventListener('pointerup', stop)
        window.removeEventListener('pointercancel', cancel)
      }

      if (touch) {
        holdTimer = window.setTimeout(() => {
          ready = true
          holdTimer = 0
        }, TOUCH_HOLD_MS)
      }

      window.addEventListener('pointermove', onMove, { passive: false })
      window.addEventListener('pointerup', stop)
      window.addEventListener('pointercancel', cancel)
    },
    [board.can_edit, move.mutate, page.next_ids, tickets],
  )

  const openTicket = useCallback((ticketId: number) => {
    if (dragged.current) {
      dragged.current = false
      return
    }
    setDialog({ ticketId })
  }, [])

  const showMore = async (columnId: number) => {
    const columnTickets = ticketsByColumn.get(columnId) ?? []
    const afterId = columnTickets[columnTickets.length - 1]?.id
    if (!afterId) return
    setLoadingColumn(columnId)
    try {
      const next = await loadMoreTickets(board.id, applied, columnId, afterId)
      queryClient.setQueryData<TicketPage>(ticketsKey(board.id, applied), (current) =>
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
                <span className="muted">{filtering ? (page.matching_counts[String(column.id)] ?? 0) : column.ticket_count}</span>
              </h2>
              <ul>
                {columnTickets.map((ticket) => (
                  <TicketCard
                    key={ticket.id}
                    ticket={ticket}
                    assignee={ticket.assignee_id ? names.get(ticket.assignee_id) : undefined}
                    team={board.teams.length > 1 ? teamNames.get(ticket.team_id) : undefined}
                    draggable={board.can_edit}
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
              {board.can_edit && (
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
        <TicketDialog
          board={board}
          ticketId={dialog.ticketId}
          previewTitle={tickets.find((ticket) => ticket.id === dialog.ticketId)?.title}
          onClose={closeDialog}
        />
      )}
      {dialog && 'newIn' in dialog && (
        <NewTicketDialog board={board} columnId={dialog.newIn} onClose={closeDialog} />
      )}
    </>
  )
}
