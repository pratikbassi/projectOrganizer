import { useMemo, useState } from 'react'
import { Comments } from '@/components/Comments'
import { Dialog } from '@/components/Dialog'
import { MemberOptions, PriorityOptions, TeamOptions } from '@/components/BoardOptions'
import { changedValues, confirmRemoval, ErrorMessage, Field, Form, SelectField, TextAreaField } from '@/components/Form'
import { Loading, QueryState } from '@/components/QueryState'
import { TicketLinks } from '@/components/TicketLinks'
import { api } from '@/lib/api'
import {
  priorities,
  useParticipants,
  useTicket,
  useTicketMutation,
  type Board,
  type Participant,
  type TicketDetails,
} from '@/lib/projects'
import { useSession } from '@/lib/session'

type DialogProps = { board: Board; onClose: () => void }

export function NewTicketDialog({ board, columnId, onClose }: DialogProps & { columnId: number }) {
  const participants = useParticipants(board.id)
  const create = useTicketMutation(board.id, (path, values: object) => api('POST', path, values))
  const teamId = useDefaultTeamId(board)

  return (
    <Dialog title="New ticket" className="ticket-dialog" onClose={onClose}>
      {(close) => (
        <QueryState query={participants}>
          {(members) => (
            <Form mutation={create} submitLabel="Create ticket" onSuccess={close}>
              <TicketFields board={board} members={members} ticket={{ column_id: columnId, team_id: teamId }} />
            </Form>
          )}
        </QueryState>
      )}
    </Dialog>
  )
}

export function TicketDialog({
  board,
  ticketId,
  previewTitle,
  onClose,
}: DialogProps & { ticketId: number; previewTitle?: string }) {
  const participants = useParticipants(board.id)
  const ticket = useTicket(board.id, ticketId)
  const [editing, setEditing] = useState(false)
  const error = participants.error ?? ticket.error
  const ready = participants.data !== undefined && ticket.data !== undefined

  return (
    <Dialog
      title={editing ? 'Edit ticket' : (ticket.data?.title ?? previewTitle ?? 'Ticket')}
      className="ticket-dialog ticket-open"
      onClose={onClose}
    >
      {(close) =>
        error && !ready ? (
          <ErrorMessage error={error} />
        ) : !ready ? (
          <Loading />
        ) : (
          <div className="loaded">
            {editing ? (
              <EditTicket
                board={board}
                members={participants.data}
                ticket={ticket.data}
                onDone={close}
                onCancel={() => setEditing(false)}
              />
            ) : (
              <TicketView
                board={board}
                members={participants.data}
                ticket={ticket.data}
                onEdit={() => setEditing(true)}
              />
            )}
          </div>
        )
      }
    </Dialog>
  )
}

type ViewProps = { board: Board; members: Participant[]; ticket: TicketDetails; onEdit: () => void }

function TicketView({ board, members, ticket, onEdit }: ViewProps) {
  const column = board.columns.find((item) => item.id === ticket.column_id)?.name
  const team = board.teams.find((item) => item.id === ticket.team_id)?.name
  const assignee = members.find((member) => member.user_id === ticket.assignee_id)?.name
  const overdue = ticket.due_on ? isOverdue(ticket.due_on) : false

  return (
    <>
      {board.archived && <p className="muted">This project is archived. Restore it to make changes.</p>}
      {!board.archived && !board.can_edit && <p className="muted">You can view this project but not change it.</p>}
      <div className="ticket-view">
        <div className="ticket-description-block">
          <h3 id="description-heading">Description</h3>
          {ticket.description ? (
            <p className="ticket-description">{ticket.description}</p>
          ) : (
            <p className="muted">No description.</p>
          )}
        </div>
        <dl className="ticket-meta">
          <div>
            <dt>Column</dt>
            <dd>{column}</dd>
          </div>
          <div>
            <dt>Team</dt>
            <dd>{team}</dd>
          </div>
          <div>
            <dt>Assignee</dt>
            <dd>{assignee ?? 'Unassigned'}</dd>
          </div>
          <div>
            <dt>Priority</dt>
            <dd>{priorities[ticket.priority]}</dd>
          </div>
          <div>
            <dt>Due date</dt>
            <dd className={overdue ? 'overdue' : undefined}>
              {ticket.due_on ? `${formatDate(ticket.due_on)}${overdue ? ' · Overdue' : ''}` : 'None'}
            </dd>
          </div>
        </dl>
        {board.can_edit && (
          <button type="button" className="secondary" onClick={onEdit}>
            Edit
          </button>
        )}
      </div>
      <TicketLinks projectId={board.id} ticketId={ticket.id} canEdit={false} />
      <Comments projectId={board.id} ticketId={ticket.id} canEdit={board.can_edit} />
    </>
  )
}

type EditProps = {
  board: Board
  members: Participant[]
  ticket: TicketDetails
  onDone: () => void
  onCancel: () => void
}

function EditTicket({ board, members, ticket, onDone, onCancel }: EditProps) {
  // Live updates can replace `ticket` while someone is typing, but not what their form started with.
  const [initial] = useState(ticket)
  const save = useTicketMutation(board.id, (path, values: object) =>
    api('PATCH', `${path}/${initial.id}`, changedValues(initial, values)),
  )
  const remove = useTicketMutation(board.id, (path) => api('DELETE', `${path}/${initial.id}`))

  const removeTicket = () => {
    if (confirmRemoval(`Delete "${initial.title}"? This can't be undone.`)) remove.mutate(undefined, { onSuccess: onDone })
  }

  return (
    <>
      {board.archived && <p className="muted">This project is archived. Restore it to make changes.</p>}
      {!board.archived && !board.can_edit && <p className="muted">You can view this project but not change it.</p>}
      <fieldset disabled={!board.can_edit}>
        <Form mutation={save} submitLabel="Save ticket" onSuccess={onDone}>
          <TicketFields board={board} members={members} ticket={initial} />
        </Form>
        {remove.error && <ErrorMessage error={remove.error} />}
        <div className="actions">
          <button type="button" className="secondary" onClick={onCancel}>
            Cancel
          </button>
          {board.can_edit && (
            <button type="button" className="secondary" disabled={remove.isPending} onClick={removeTicket}>
              Delete ticket
            </button>
          )}
        </div>
      </fieldset>
      <TicketLinks projectId={board.id} ticketId={ticket.id} canEdit={board.can_edit} />
    </>
  )
}

type FieldsProps = { board: Board; members: Participant[]; ticket: Partial<TicketDetails> }

function TicketFields({ board, members, ticket }: FieldsProps) {
  const [teamId, setTeamId] = useState(ticket.team_id ?? board.team.id)
  const [assigneeId, setAssigneeId] = useState(ticket.assignee_id ? String(ticket.assignee_id) : '')
  const teamMembers = useMemo(
    () => members.filter((member) => member.team_ids.includes(teamId)),
    [members, teamId],
  )

  const changeTeam = (nextTeamId: number) => {
    setTeamId(nextTeamId)
    const stillOnTeam = members.some((member) => member.user_id === Number(assigneeId) && member.team_ids.includes(nextTeamId))
    if (!stillOnTeam) setAssigneeId('')
  }

  return (
    <>
      <Field label="Title" name="title" autoComplete="off" defaultValue={ticket.title} />
      <TextAreaField label="Description" name="description" rows={5} defaultValue={ticket.description} />
      <div className="field-pairs">
        <SelectField label="Column" name="column_id" defaultValue={ticket.column_id}>
          {board.columns.map((column) => (
            <option key={column.id} value={column.id}>
              {column.name}
            </option>
          ))}
        </SelectField>
        <SelectField label="Team" name="team_id" value={teamId} onChange={(event) => changeTeam(Number(event.target.value))}>
          <TeamOptions teams={board.teams} />
        </SelectField>
        <SelectField label="Assignee" name="assignee_id" value={assigneeId} onChange={(event) => setAssigneeId(event.target.value)}>
          <option value="">Unassigned</option>
          <MemberOptions members={teamMembers} />
        </SelectField>
        <SelectField label="Priority" name="priority" defaultValue={ticket.priority ?? 'medium'}>
          <PriorityOptions />
        </SelectField>
        <Field label="Due date" name="due_on" type="date" defaultValue={ticket.due_on ?? ''} />
      </div>
    </>
  )
}

function useDefaultTeamId(board: Board) {
  const { data: session } = useSession()
  const mine = board.teams.filter((team) => session?.teams.some((item) => item.id === team.id))
  return mine.find((team) => team.id === board.team.id)?.id ?? mine[0]?.id ?? board.team.id
}

function formatDate(date: string) {
  return new Date(`${date}T00:00`).toLocaleDateString(undefined, { month: 'short', day: 'numeric', year: 'numeric' })
}

function isOverdue(date: string) {
  const today = new Date()
  const local = `${today.getFullYear()}-${String(today.getMonth() + 1).padStart(2, '0')}-${String(today.getDate()).padStart(2, '0')}`
  return date < local
}
