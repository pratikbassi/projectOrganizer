import { useState } from 'react'
import { Dialog } from '@/components/Dialog'
import { confirmRemoval, ErrorMessage, Field, Form } from '@/components/Form'
import { Projects } from '@/components/Projects'
import { QueryState } from '@/components/QueryState'
import { useTeamContext } from '@/components/TeamLayout'
import { api } from '@/lib/api'
import type { Role, Team, User } from '@/lib/session'
import { useInvitations, useMemberships, useTeamMutation, type Membership } from '@/lib/teams'

export function TeamPage() {
  const { team, user } = useTeamContext()

  return (
    <>
      <h1>{team.name}</h1>
      <div className="dashboard">
        <Projects teamId={team.id} />
        <Members team={team} user={user} />
      </div>
    </>
  )
}

function Members({ team, user }: { team: Team; user: User }) {
  const memberships = useMemberships(team.id)
  const changeRole = useTeamMutation(team.id, 'memberships', (path, { id, role }: { id: number; role: Role }) =>
    api('PATCH', `${path}/${id}`, { role }),
  )
  const remove = useTeamMutation(team.id, 'memberships', (path, { id }: Membership) => api('DELETE', `${path}/${id}`))
  const error = changeRole.error ?? remove.error
  const isOwner = team.role === 'owner'
  const [inviting, setInviting] = useState(false)
  const [editingId, setEditingId] = useState<number | null>(null)

  const removeMember = (member: Membership) => {
    const question = member.user_id === user.id ? `Leave ${team.name}?` : `Remove ${member.name} from ${team.name}?`
    if (confirmRemoval(question)) remove.mutate(member, { onSuccess: () => setEditingId(null) })
  }

  return (
    <section aria-labelledby="members-heading">
      <div className="section-header">
        <h2 id="members-heading">Members</h2>
        {isOwner && (
          <button type="button" className="secondary" onClick={() => setInviting(true)}>
            Invitations
          </button>
        )}
      </div>
      {error && <ErrorMessage error={error} />}
      <QueryState query={memberships}>
        {(members) => {
          const editing = members.find((member) => member.id === editingId)
          return (
            <>
              <ul className="list member-list">
                {members.map((member) => {
                  const canManage = isOwner || member.user_id === user.id
                  return (
                    <li key={member.id}>
                      <div className="person">
                        <strong>{member.name}</strong>
                        <span className="muted">{member.email_address}</span>
                        <span className="muted">{member.role === 'owner' ? 'Owner' : 'Member'}</span>
                      </div>
                      {canManage && (
                        <button
                          type="button"
                          className="secondary icon-button"
                          aria-label={`Edit ${member.name}`}
                          onClick={() => setEditingId(member.id)}
                        >
                          Edit
                        </button>
                      )}
                    </li>
                  )
                })}
              </ul>
              {editing && (
                <Dialog title={editing.name} onClose={() => setEditingId(null)}>
                  {() => (
                    <div className="member-edit">
                      {isOwner ? (
                        <label className="field">
                          Role
                          <select
                            aria-label={`Role for ${editing.name}`}
                            value={editing.role}
                            disabled={changeRole.isPending}
                            onChange={(event) => changeRole.mutate({ id: editing.id, role: event.target.value as Role })}
                          >
                            <RoleOptions />
                          </select>
                        </label>
                      ) : (
                        <p className="muted">{editing.role === 'owner' ? 'Owner' : 'Member'}</p>
                      )}
                      <button
                        type="button"
                        className="danger"
                        disabled={remove.isPending}
                        onClick={() => removeMember(editing)}
                      >
                        {editing.user_id === user.id ? 'Leave' : 'Remove'}
                      </button>
                    </div>
                  )}
                </Dialog>
              )}
            </>
          )
        }}
      </QueryState>
      {inviting && <Invitations team={team} onClose={() => setInviting(false)} />}
    </section>
  )
}

function Invitations({ team, onClose }: { team: Team; onClose: () => void }) {
  const invitations = useInvitations(team.id)
  const invite = useTeamMutation(team.id, 'invitations', (path, values: object) => api('POST', path, values))
  const resend = useTeamMutation(team.id, 'invitations', (path, id: number) => api('POST', `${path}/${id}/resend`))
  const cancel = useTeamMutation(team.id, 'invitations', (path, id: number) => api('DELETE', `${path}/${id}`))
  const error = resend.error ?? cancel.error

  return (
    <Dialog title="Invitations" onClose={onClose}>
      {() => (
        <>
          <Form mutation={invite} submitLabel="Send invitation" resetOnSuccess>
            <Field label="Email address" name="email_address" type="email" autoComplete="off" />
            <label className="field">
              Role
              <select name="role" defaultValue="member">
                <RoleOptions />
              </select>
            </label>
          </Form>
          {error && <ErrorMessage error={error} />}
          <QueryState query={invitations}>
            {(pending) =>
              pending.length === 0 ? (
                <p className="muted">No pending invitations.</p>
              ) : (
                <ul className="list">
                  {pending.map((invitation) => (
                    <li key={invitation.id}>
                      <div className="person">
                        <strong>{invitation.email_address}</strong>
                        <span className="muted">
                          {invitation.expired ? 'Expired' : `Sent ${new Date(invitation.sent_at).toLocaleDateString()}`}
                        </span>
                      </div>
                      <span>{invitation.role === 'owner' ? 'Owner' : 'Member'}</span>
                      <button
                        type="button"
                        className="secondary"
                        disabled={resend.isPending}
                        onClick={() => resend.mutate(invitation.id)}
                      >
                        Resend
                      </button>
                      <button
                        type="button"
                        className="secondary"
                        disabled={cancel.isPending}
                        onClick={() => cancel.mutate(invitation.id)}
                      >
                        Cancel
                      </button>
                    </li>
                  ))}
                </ul>
              )
            }
          </QueryState>
        </>
      )}
    </Dialog>
  )
}

function RoleOptions() {
  return (
    <>
      <option value="member">Member</option>
      <option value="owner">Owner</option>
    </>
  )
}
