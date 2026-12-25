import { memo, useMemo, useState } from 'react'
import { Link, useParams } from 'react-router'
import { Dialog } from '@/components/Dialog'
import { changedValues, ErrorMessage, Form } from '@/components/Form'
import { ProjectFields } from '@/components/Projects'
import { QueryState } from '@/components/QueryState'
import { useTeamContext } from '@/components/TeamLayout'
import { NewTicketDialog, TicketDialog } from '@/components/TicketDialog'
import { api } from '@/lib/api'
import { priorities, useBoard, useTickets, type Board, type Project, type Ticket } from '@/lib/projects'
import { useMemberships, useTeamMutation } from '@/lib/teams'

export function ProjectPage() {
  const { team } = useTeamContext()
  const projectId = Number(useParams().projectId)
  const board = useBoard(team.id, projectId)
  const tickets = useTickets(team.id, projectId)

  return (
    <>
      <Link to={`/teams/${team.id}`}>Back to {team.name}</Link>
      <QueryState query={board}>
        {(project) => (
          <>
            <ProjectHeader teamId={team.id} project={project} />
            <QueryState query={tickets}>
              {(list) => <BoardView key={project.id} teamId={team.id} board={project} tickets={list} />}
            </QueryState>
          </>
        )}
      </QueryState>
    </>
  )
}

function ProjectHeader({ teamId, project }: { teamId: number; project: Project }) {
  const [isEditing, setIsEditing] = useState(false)
  const toggleArchived = useTeamMutation(teamId, 'projects', (path) =>
    api('POST', `${path}/${project.id}/${project.archived ? 'restore' : 'archive'}`),
  )

  return (
    <header className="project-header">
      <h1>{project.name}</h1>
      {project.archived && <span className="badge">Archived</span>}
      <div className="actions">
        {!project.archived && (
          <button type="button" className="secondary" onClick={() => setIsEditing(true)}>
            Edit project
          </button>
        )}
        <button
          type="button"
          className="secondary"
          disabled={toggleArchived.isPending}
          onClick={() => toggleArchived.mutate()}
        >
          {project.archived ? 'Restore project' : 'Archive project'}
        </button>
      </div>
      {project.description && <p className="muted">{project.description}</p>}
      {toggleArchived.error && <ErrorMessage error={toggleArchived.error} />}
      {isEditing && <EditProjectDialog teamId={teamId} project={project} onClose={() => setIsEditing(false)} />}
    </header>
  )
}

function EditProjectDialog({ teamId, project, onClose }: { teamId: number; project: Project; onClose: () => void }) {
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

type OpenDialog = { ticketId: number } | { newIn: number } | null

function BoardView({ teamId, board, tickets }: { teamId: number; board: Board; tickets: Ticket[] }) {
  const { data: members } = useMemberships(teamId)
  const [dialog, setDialog] = useState<OpenDialog>(null)
  const closeDialog = () => setDialog(null)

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

  return (
    <>
      <div className="board">
        {board.columns.map((column) => {
          const columnTickets = ticketsByColumn.get(column.id) ?? []
          return (
            <section key={column.id} className="column" aria-labelledby={`column-${column.id}`}>
              <h2 id={`column-${column.id}`}>
                {column.name} <span className="muted">{columnTickets.length}</span>
              </h2>
              <ul>
                {columnTickets.map((ticket) => (
                  <TicketCard
                    key={ticket.id}
                    ticket={ticket}
                    assignee={ticket.assignee_id ? names.get(ticket.assignee_id) : undefined}
                    onOpen={setDialog}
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
      {dialog && 'ticketId' in dialog && (
        <TicketDialog teamId={teamId} board={board} ticketId={dialog.ticketId} onClose={closeDialog} />
      )}
      {dialog && 'newIn' in dialog && (
        <NewTicketDialog teamId={teamId} board={board} columnId={dialog.newIn} onClose={closeDialog} />
      )}
    </>
  )
}

type CardProps = { ticket: Ticket; assignee?: string; onOpen: (dialog: OpenDialog) => void }

/** Memoized so that a live update only re-renders the tickets it changed. */
const TicketCard = memo(function TicketCard({ ticket, assignee, onOpen }: CardProps) {
  return (
    <li className="ticket">
      <button type="button" className="secondary" onClick={() => onOpen({ ticketId: ticket.id })}>
        <strong>{ticket.title}</strong>
        <span className="ticket-details">
          <span className={`badge ${ticket.priority}`}>{priorities[ticket.priority]}</span>
          {ticket.due_on && <span>Due {formatDate(ticket.due_on)}</span>}
          <span>{assignee ?? 'Unassigned'}</span>
        </span>
      </button>
    </li>
  )
})

/** Reads the date in local time. Without a time, browsers assume UTC and can show the day before. */
function formatDate(date: string) {
  return new Date(`${date}T00:00`).toLocaleDateString(undefined, { month: 'short', day: 'numeric', year: 'numeric' })
}
