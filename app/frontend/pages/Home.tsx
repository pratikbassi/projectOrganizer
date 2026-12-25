import { Navigate, useNavigate } from 'react-router'
import { Field, Form } from '@/components/Form'
import { useSession } from '@/lib/session'
import { useCreateTeam } from '@/lib/teams'

/** Opens the first team, or offers to create one for people who have left all of theirs. */
export function Home() {
  const navigate = useNavigate()
  const { data: session } = useSession()
  const createTeam = useCreateTeam((team) => navigate(`/teams/${team.id}`))
  const team = session?.teams[0]

  if (team) return <Navigate to={`/teams/${team.id}`} replace />

  return (
    <section>
      <h1>Create a team</h1>
      <p>You're not on a team yet. Create one, or ask a teammate to invite you.</p>
      <Form mutation={createTeam} submitLabel="Create team">
        <Field label="Team name" name="name" autoComplete="organization" />
      </Form>
    </section>
  )
}
