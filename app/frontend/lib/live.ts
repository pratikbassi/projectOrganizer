import { createConsumer } from '@rails/actioncable'
import { useQueryClient } from '@tanstack/react-query'
import { useEffect } from 'react'
import { sessionKey } from '@/lib/session'
import { teamKey, type TeamList } from '@/lib/teams'

/** Keeps a team's data current while a page is open by refetching whatever the server says changed. */
export function useLiveTeam(teamId: number) {
  const queryClient = useQueryClient()

  useEffect(() => {
    const refreshSession = () => queryClient.invalidateQueries({ queryKey: sessionKey })
    let hasConnected = false

    const consumer = createConsumer()
    consumer.subscriptions.create(
      { channel: 'TeamChannel', team_id: teamId },
      {
        connected() {
          // Anything could have changed while the connection was down.
          if (hasConnected) {
            refreshSession()
            queryClient.invalidateQueries({ queryKey: teamKey(teamId) })
          }
          hasConnected = true
        },
        // The server also closes the connection when someone signs out or leaves the team.
        disconnected: refreshSession,
        rejected: refreshSession,
        received({ changed, project_id }: { changed: TeamList; project_id?: number }) {
          queryClient.invalidateQueries({ queryKey: teamKey(teamId, changed, ...(project_id ? [project_id] : [])) })
          if (changed === 'memberships') refreshSession()
        },
      },
    )

    return () => consumer.disconnect()
  }, [queryClient, teamId])
}
