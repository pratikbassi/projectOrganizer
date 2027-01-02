import { Link, Navigate, useNavigate } from 'react-router'
import { CreateTeamFields } from '@/components/CreateTeamFields'
import { Form } from '@/components/Form'
import { useSession } from '@/lib/session'
import { useCreateTeam } from '@/lib/teams'

/** Opens the only team, lists several, or offers to create one for people who have left all of theirs. */
export function Home() {
  const navigate = useNavigate()
  const { data: session } = useSession()
  const createTeam = useCreateTeam((team) => navigate(`/teams/${team.id}`))
  const teams = session?.teams ?? []

  if (teams.length === 1) return <Navigate to={`/teams/${teams[0].id}`} replace />

  if (teams.length > 1) {
    return (
      <div className="dashboard">
        <section>
          <h1>Your teams</h1>
          <ul className="list">
            {teams.map((team) => (
              <li key={team.id}>
                <Link to={`/teams/${team.id}`}>{team.name}</Link>
              </li>
            ))}
          </ul>
        </section>
        <section>
          <CreateTeamForm mutation={createTeam} />
        </section>
      </div>
    )
  }

  return (
    <section>
      <h1>Create a team</h1>
      <p>You're not on a team yet. Create one, or ask a teammate to invite you.</p>
      <Form mutation={createTeam} submitLabel="Create team">
        <CreateTeamFields />
      </Form>
    </section>
  )
}

function CreateTeamForm({
  mutation,
}: {
  mutation: { mutate: (values: { name: string }, options?: { onSuccess: () => void }) => void; isPending: boolean; error: Error | null }
}) {
  return (
    <>
      <h2>Create a team</h2>
      <Form mutation={mutation} submitLabel="Create team">
        <CreateTeamFields />
      </Form>
    </>
  )
}
