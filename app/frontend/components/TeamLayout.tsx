import { Navigate, Outlet, useOutletContext, useParams } from 'react-router'
import { useLiveTeam } from '@/lib/live'
import { useSession, type Team, type User } from '@/lib/session'

type TeamContext = { team: Team; user: User }

/** Wraps every page that belongs to a team, sharing one live connection between them. */
export function TeamLayout() {
  const teamId = Number(useParams().teamId)
  const { data: session } = useSession()
  const team = session?.teams.find(({ id }) => id === teamId)

  if (!session?.user || !team) return <Navigate to="/" replace />
  return <LiveTeam key={team.id} team={team} user={session.user} />
}

function LiveTeam(context: TeamContext) {
  useLiveTeam(context.team.id)
  return <Outlet context={context} />
}

export const useTeamContext = () => useOutletContext<TeamContext>()
