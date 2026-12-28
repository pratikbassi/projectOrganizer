import { Dialog } from '@/components/Dialog'
import { changedValues, confirmRemoval, ErrorMessage, Field, Form } from '@/components/Form'
import { api } from '@/lib/api'
import { useColumnMutation, type Board, type Column } from '@/lib/projects'

type Props = {
  teamId: number
  board: Board
  onClose: () => void
}

export function ColumnDialog({ teamId, board, onClose }: Props) {
  const create = useColumnMutation(teamId, board.id, (path, values: object) => api('POST', path, values))

  return (
    <Dialog title="Edit columns" onClose={onClose}>
      {() => (
        <>
          <ul className="column-editor">
            {board.columns.map((column, index) => (
              <ColumnRow
                key={column.id}
                teamId={teamId}
                board={board}
                column={column}
                index={index}
                ticketCount={column.ticket_count}
              />
            ))}
          </ul>
          <h3>New column</h3>
          <Form mutation={create} submitLabel="Add column" resetOnSuccess>
            <Field label="Column name" name="name" autoComplete="off" />
          </Form>
        </>
      )}
    </Dialog>
  )
}

type RowProps = {
  teamId: number
  board: Board
  column: Column
  index: number
  ticketCount: number
}

function ColumnRow({ teamId, board, column, index, ticketCount }: RowProps) {
  const save = useColumnMutation(teamId, board.id, (path, values: object) =>
    api('PATCH', `${path}/${column.id}`, changedValues(column, values)),
  )
  const move = useColumnMutation(teamId, board.id, (path, before_id: number | null) =>
    api('PATCH', `${path}/${column.id}`, { before_id }),
  )
  const remove = useColumnMutation(teamId, board.id, (path) => api('DELETE', `${path}/${column.id}`))
  const lastColumn = board.columns.length === 1
  const canDelete = !lastColumn && ticketCount === 0
  const actionError = move.error ?? remove.error
  const nextColumn = board.columns[index + 1]
  const columnAfterNext = board.columns[index + 2]

  const removeColumn = () => {
    if (confirmRemoval(`Delete "${column.name}"? This can't be undone.`)) remove.mutate()
  }

  return (
    <li>
      <Form mutation={save} submitLabel="Save" className="form inline">
        <Field label="Column name" name="name" autoComplete="off" defaultValue={column.name} />
      </Form>
      <div className="actions">
        <button
          type="button"
          className="secondary"
          disabled={index === 0 || move.isPending}
          onClick={() => move.mutate(board.columns[index - 1].id)}
        >
          Move left
        </button>
        <button
          type="button"
          className="secondary"
          disabled={!nextColumn || move.isPending}
          onClick={() => move.mutate(columnAfterNext?.id ?? null)}
        >
          Move right
        </button>
        <button
          type="button"
          className="secondary"
          disabled={!canDelete || remove.isPending}
          onClick={removeColumn}
        >
          Delete
        </button>
      </div>
      {!canDelete && <p className="muted">{deleteHint(lastColumn, ticketCount)}</p>}
      {actionError && <ErrorMessage error={actionError} />}
    </li>
  )
}

function deleteHint(lastColumn: boolean, ticketCount: number) {
  if (lastColumn) return 'A board needs at least one column.'
  if (ticketCount > 0) return 'Move or delete its tickets first.'
}
