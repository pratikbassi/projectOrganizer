import { Navigate, useParams } from 'react-router'
import { ErrorMessage, Field, Form } from '@/components/Form'
import { QueryState } from '@/components/QueryState'
import { api } from '@/lib/api'
import { useLiveTeam } from '@/lib/live'
import { useSession, type Role, type Team, type User } from '@/lib/session'
import { useInvitations, useMemberships, useTeamMutation, type Membership } from '@/lib/teams'

export function TeamPage() {
  const teamId = Number(useParams().teamId)
  const { data: session } = useSession()
  const team = session?.teams.find(({ id }) => id === teamId)

  if (!session?.user || !team) return <Navigate to="/" replace />
  return <TeamDetails key={team.id} team={team} user={session.user} />
}

function TeamDetails({ team, user }: { team: Team; user: User }) {
  useLiveTeam(team.id)

  return (
    <>
      <h1>{team.name}</h1>
      <Members team={team} user={user} />
      {team.role === 'owner' && <Invitations team={team} />}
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

  const confirmRemoval = (member: Membership) => {
    const question = member.user_id === user.id ? `Leave ${team.name}?` : `Remove ${member.name} from ${team.name}?`
    if (window.confirm(question)) remove.mutate(member)
  }

  return (
    <section aria-labelledby="members-heading">
      <h2 id="members-heading">Members</h2>
      {error && <ErrorMessage error={error} />}
      <QueryState query={memberships}>
        {(members) => (
          <ul className="list">
            {members.map((member) => (
              <li key={member.id}>
                <div className="person">
                  <strong>{member.name}</strong>
                  <span className="muted">{member.email_address}</span>
                </div>
                {isOwner ? (
                  <select
                    aria-label={`Role for ${member.name}`}
                    value={member.role}
                    disabled={changeRole.isPending}
                    onChange={(event) => changeRole.mutate({ id: member.id, role: event.target.value as Role })}
                  >
                    <RoleOptions />
                  </select>
                ) : (
                  <span>{member.role === 'owner' ? 'Owner' : 'Member'}</span>
                )}
                {(isOwner || member.user_id === user.id) && (
                  <button
                    type="button"
                    className="secondary"
                    disabled={remove.isPending}
                    onClick={() => confirmRemoval(member)}
                  >
                    {member.user_id === user.id ? 'Leave' : 'Remove'}
                  </button>
                )}
              </li>
            ))}
          </ul>
        )}
      </QueryState>
    </section>
  )
}

function Invitations({ team }: { team: Team }) {
  const invitations = useInvitations(team.id)
  const invite = useTeamMutation(team.id, 'invitations', (path, values: object) => api('POST', path, values))
  const resend = useTeamMutation(team.id, 'invitations', (path, id: number) => api('POST', `${path}/${id}/resend`))
  const cancel = useTeamMutation(team.id, 'invitations', (path, id: number) => api('DELETE', `${path}/${id}`))
  const error = resend.error ?? cancel.error

  return (
    <section aria-labelledby="invitations-heading">
      <h2 id="invitations-heading">Invitations</h2>
      <Form mutation={invite} submitLabel="Send invitation" className="form inline" resetOnSuccess>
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
    </section>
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
