import { useState } from 'react'
import { Comments } from '@/components/Comments'
import { Dialog } from '@/components/Dialog'
import { changedValues, ErrorMessage, Field, Form, SelectField, TextAreaField } from '@/components/Form'
import { QueryState } from '@/components/QueryState'
import { api } from '@/lib/api'
import { priorities, useTicket, useTicketMutation, type Board, type TicketDetails } from '@/lib/projects'
import { useMemberships, type Membership } from '@/lib/teams'

type DialogProps = { teamId: number; board: Board; onClose: () => void }

export function NewTicketDialog({ teamId, board, columnId, onClose }: DialogProps & { columnId: number }) {
  const memberships = useMemberships(teamId)
  const create = useTicketMutation(teamId, board.id, (path, values: object) => api('POST', path, values))

  return (
    <Dialog title="New ticket" onClose={onClose}>
      {(close) => (
        <QueryState query={memberships}>
          {(members) => (
            <Form mutation={create} submitLabel="Create ticket" onSuccess={close}>
              <TicketFields board={board} members={members} ticket={{ column_id: columnId }} />
            </Form>
          )}
        </QueryState>
      )}
    </Dialog>
  )
}

export function TicketDialog({ teamId, board, ticketId, onClose }: DialogProps & { ticketId: number }) {
  const memberships = useMemberships(teamId)
  const ticket = useTicket(teamId, board.id, ticketId)

  return (
    <Dialog title={board.archived ? 'Ticket' : 'Edit ticket'} onClose={onClose}>
      {(close) => (
        <QueryState query={memberships}>
          {(members) => (
            <QueryState query={ticket}>
              {(details) => (
                <EditTicket teamId={teamId} board={board} members={members} ticket={details} onDone={close} />
              )}
            </QueryState>
          )}
        </QueryState>
      )}
    </Dialog>
  )
}

type EditProps = { teamId: number; board: Board; members: Membership[]; ticket: TicketDetails; onDone: () => void }

function EditTicket({ teamId, board, members, ticket, onDone }: EditProps) {
  // Live updates can replace `ticket` while someone is typing, but not what their form started with.
  const [initial] = useState(ticket)
  const save = useTicketMutation(teamId, board.id, (path, values: object) =>
    api('PATCH', `${path}/${initial.id}`, changedValues(initial, values)),
  )
  const remove = useTicketMutation(teamId, board.id, (path) => api('DELETE', `${path}/${initial.id}`))

  const confirmRemoval = () => {
    if (window.confirm(`Delete "${initial.title}"? This can't be undone.`)) remove.mutate(undefined, { onSuccess: onDone })
  }

  return (
    <>
      {board.archived && <p className="muted">This project is archived. Restore it to make changes.</p>}
      <fieldset disabled={board.archived}>
        <Form mutation={save} submitLabel="Save ticket" onSuccess={onDone}>
          <TicketFields board={board} members={members} ticket={initial} />
        </Form>
        {remove.error && <ErrorMessage error={remove.error} />}
        <button type="button" className="secondary" disabled={remove.isPending} onClick={confirmRemoval}>
          Delete ticket
        </button>
      </fieldset>
      <Comments teamId={teamId} projectId={board.id} ticketId={ticket.id} archived={board.archived} />
    </>
  )
}

type FieldsProps = { board: Board; members: Membership[]; ticket: Partial<TicketDetails> }

function TicketFields({ board, members, ticket }: FieldsProps) {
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
        <SelectField label="Assignee" name="assignee_id" defaultValue={ticket.assignee_id ?? ''}>
          <option value="">Unassigned</option>
          {members.map((member) => (
            <option key={member.user_id} value={member.user_id}>
              {member.name}
            </option>
          ))}
        </SelectField>
        <SelectField label="Priority" name="priority" defaultValue={ticket.priority ?? 'medium'}>
          {Object.entries(priorities).map(([value, label]) => (
            <option key={value} value={value}>
              {label}
            </option>
          ))}
        </SelectField>
        <Field label="Due date" name="due_on" type="date" defaultValue={ticket.due_on ?? ''} />
      </div>
    </>
  )
}
