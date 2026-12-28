import { createConsumer } from '@rails/actioncable'
import { useQueryClient } from '@tanstack/react-query'
import { useEffect } from 'react'
import { commentsKey, refreshTicketCount, type TicketPage } from '@/lib/projects'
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
        received({
          changed,
          project_id,
          ticket_id,
        }: {
          changed: TeamList
          project_id?: number
          ticket_id?: number
        }) {
          if (changed === 'comments' && project_id && ticket_id) {
            queryClient.invalidateQueries({ queryKey: commentsKey(teamId, project_id, ticket_id) })
            refreshTicketCount(teamId, project_id, ticket_id).then((ticket) => {
              queryClient.setQueriesData<TicketPage>(
                { queryKey: teamKey(teamId, 'tickets', project_id) },
                (page) =>
                  page && {
                    ...page,
                    tickets: page.tickets.map((item) =>
                      item.id === ticket_id ? { ...item, comments_count: ticket.comments_count } : item,
                    ),
                  },
              )
            })
            return
          }

          queryClient.invalidateQueries({ queryKey: teamKey(teamId, changed, ...(project_id ? [project_id] : [])) })
          if (changed === 'memberships') {
            refreshSession()
            queryClient.invalidateQueries({ queryKey: teamKey(teamId, 'tickets') })
          }
        },
      },
    )

    return () => consumer.disconnect()
  }, [queryClient, teamId])
}
