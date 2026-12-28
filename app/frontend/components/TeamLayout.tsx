import { Navigate, Outlet, useOutletContext, useParams } from 'react-router'
import { useSession, type Team, type User } from '@/lib/session'

type TeamContext = { team: Team; user: User }

/** Wraps every page that belongs to a team. */
export function TeamLayout() {
  const teamId = Number(useParams().teamId)
  const { data: session } = useSession()
  const team = session?.teams.find(({ id }) => id === teamId)

  if (!session?.user || !team) return <Navigate to="/" replace />
  return <Outlet context={{ team, user: session.user }} />
}

export const useTeamContext = () => useOutletContext<TeamContext>()
