import { useMutation, useQuery, useQueryClient, type QueryKey } from '@tanstack/react-query'
import { api } from '@/lib/api'
import { sessionKey, type Role, type Team } from '@/lib/session'

export type Membership = { id: number; user_id: number; role: Role; name: string; email_address: string }
export type Invitation = { id: number; email_address: string; role: Role; sent_at: string; expired: boolean }

/** Lists that can change live. The names match the ones the server broadcasts. */
export type TeamList = 'memberships' | 'invitations' | 'projects' | 'tickets' | 'comments' | 'overlaps'

/** Invalidating a key also covers every longer key that starts with it. */
export const teamKey = (teamId: number, list?: TeamList, ...rest: (string | number)[]) => [
  'teams',
  teamId,
  ...(list ? [list, ...rest] : []),
]

export function useMemberships(teamId: number) {
  return useQuery({
    queryKey: teamKey(teamId, 'memberships'),
    queryFn: () => api<Membership[]>('GET', `/teams/${teamId}/memberships`),
  })
}

export function useInvitations(teamId: number) {
  return useQuery({
    queryKey: teamKey(teamId, 'invitations'),
    queryFn: () => api<Invitation[]>('GET', `/teams/${teamId}/invitations`),
  })
}

export function useCreateTeam(onCreated: (team: Team) => void) {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: (values: { name: string; organization_id?: string }) => api<Team>('POST', '/teams', values),
    onSuccess: async (team) => {
      await queryClient.invalidateQueries({ queryKey: sessionKey })
      onCreated(team)
    },
  })
}

/** Runs a change, then refreshes the data under a key. */
export function useRefreshingMutation<Values = void>(queryKey: QueryKey, request: (values: Values) => Promise<unknown>) {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: request,
    onSuccess: () => queryClient.invalidateQueries({ queryKey }),
  })
}

/** Runs a change to one of a team's lists, then refreshes that list. */
export function useTeamMutation<Values = void>(
  teamId: number,
  list: Exclude<TeamList, 'tickets' | 'comments'>,
  request: (path: string, values: Values) => Promise<unknown>,
) {
  return useRefreshingMutation(teamKey(teamId, list), (values: Values) => request(`/teams/${teamId}/${list}`, values))
}
