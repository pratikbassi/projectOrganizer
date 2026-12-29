import { createConsumer } from '@rails/actioncable'
import { useQueryClient } from '@tanstack/react-query'
import { useEffect } from 'react'
import { commentsKey, projectKey, refreshTicketCount, withCommentCount, type TicketPage } from '@/lib/projects'
import { sessionKey } from '@/lib/session'
import { teamKey, type TeamList } from '@/lib/teams'

/** Keeps every signed-in page current by refetching whatever the server says changed. */
export function useLiveTeams(teamIds: number[]) {
  const queryClient = useQueryClient()
  const teamKeyIds = teamIds.join(',')

  useEffect(() => {
    if (teamIds.length === 0) return

    const refreshSession = () => queryClient.invalidateQueries({ queryKey: sessionKey })
    const connected = new Set<number>()
    const consumer = createConsumer()

    teamIds.forEach((teamId) => {
      consumer.subscriptions.create(
        { channel: 'TeamChannel', team_id: teamId },
        {
          connected() {
            // Anything could have changed while the connection was down.
            if (connected.has(teamId)) {
              refreshSession()
              queryClient.invalidateQueries({ queryKey: teamKey(teamId) })
              queryClient.invalidateQueries({ queryKey: ['projects'] })
              queryClient.invalidateQueries({ queryKey: ['progress'] })
              queryClient.invalidateQueries({ queryKey: ['overlaps'] })
            }
            connected.add(teamId)
          },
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
              queryClient.invalidateQueries({ queryKey: commentsKey(project_id, ticket_id) })
              refreshTicketCount(project_id, ticket_id).then((ticket) => {
                queryClient.setQueriesData<TicketPage>(
                  { queryKey: projectKey(project_id, 'tickets') },
                  (page) => withCommentCount(page, ticket_id, ticket.comments_count),
                )
              })
              return
            }

            if (changed === 'projects' || changed === 'tickets' || changed === 'comments') {
              queryClient.invalidateQueries({ queryKey: project_id ? projectKey(project_id) : ['projects'] })
              queryClient.invalidateQueries({ queryKey: ['progress'] })
            }

            if (changed === 'overlaps' || changed === 'tickets' || changed === 'projects') {
              queryClient.invalidateQueries({ queryKey: ['overlaps'] })
            }

            queryClient.invalidateQueries({ queryKey: teamKey(teamId, changed, ...(project_id ? [project_id] : [])) })
            if (changed === 'memberships') {
              refreshSession()
              queryClient.invalidateQueries({ queryKey: ['projects'] })
            }
          },
        },
      )
    })

    return () => consumer.disconnect()
  }, [queryClient, teamKeyIds])
}
