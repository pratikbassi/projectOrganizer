import { confirmRemoval, ErrorMessage, Field, Form } from '@/components/Form'
import { Dialog } from '@/components/Dialog'
import { QueryState } from '@/components/QueryState'
import { api } from '@/lib/api'
import { useSession } from '@/lib/session'
import { useShareMutation, useShares, type Board, type Share } from '@/lib/projects'

type Props = { board: Board; onClose: () => void }

export function ShareDialog({ board, onClose }: Props) {
  const shares = useShares(board.id)
  const { data: session } = useSession()
  const add = useShareMutation(board.id, (path, values: object) => api('POST', path, values))
  const otherTeams =
    session?.teams.filter(
      (team) => team.organization_id === board.team.organization_id && !board.teams.some((shared) => shared.id === team.id),
    ) ?? []

  return (
    <Dialog title="Share project" onClose={onClose}>
      {() => (
        <>
          <QueryState query={shares}>
            {(list) => (
              <ul className="list">
                {list.map((share) => (
                  <ShareRow key={share.id} board={board} share={share} />
                ))}
              </ul>
            )}
          </QueryState>
          <h3>Add a team</h3>
          <Form mutation={add} submitLabel="Share" className="form" resetOnSuccess>
            {otherTeams.length > 0 && (
              <label className="field">
                One of your teams
                <select name="team_id" defaultValue="">
                  <option value="">Choose a team</option>
                  {otherTeams.map((team) => (
                    <option key={team.id} value={team.id}>
                      {team.name}
                    </option>
                  ))}
                </select>
              </label>
            )}
            <Field label="Or another team's exact name in this organization" name="team_name" autoComplete="off" />
            <label className="field">
              Access
              <select name="access" defaultValue="editor">
                <option value="editor">Can edit</option>
                <option value="viewer">Can view</option>
              </select>
            </label>
          </Form>
        </>
      )}
    </Dialog>
  )
}

function ShareRow({ board, share }: { board: Board; share: Share }) {
  const change = useShareMutation(board.id, (path, access: string) => api('PATCH', `${path}/${share.id}`, { access }))
  const remove = useShareMutation(board.id, (path) => api('DELETE', `${path}/${share.id}`))
  const error = change.error ?? remove.error

  return (
    <li>
      <div className="person">
        <strong>{share.name}</strong>
        <span className="muted">{share.owner ? 'Owning team' : share.access === 'editor' ? 'Can edit' : 'Can view'}</span>
      </div>
      {!share.owner && (
        <>
          <select
            aria-label={`Access for ${share.name}`}
            value={share.access}
            disabled={change.isPending}
            onChange={(event) => change.mutate(event.target.value)}
          >
            <option value="editor">Can edit</option>
            <option value="viewer">Can view</option>
          </select>
          <button
            type="button"
            className="secondary"
            disabled={remove.isPending}
            onClick={() => confirmRemoval(`Stop sharing with ${share.name}?`) && remove.mutate(undefined)}
          >
            Remove
          </button>
        </>
      )}
      {error && <ErrorMessage error={error} />}
    </li>
  )
}
