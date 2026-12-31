import { useMutation, useQuery, useQueryClient, type QueryClient } from '@tanstack/react-query'
import { api } from '@/lib/api'

export type Role = 'owner' | 'member'
export type User = { id: number; name: string; email_address: string }
export type Team = { id: number; name: string; role: Role; organization_id: number; organization_name: string }
export type Session = { user: User | null; teams: Team[] }

export const sessionKey = ['session']

export function useSession() {
  return useQuery({ queryKey: sessionKey, queryFn: () => api<Session>('GET', '/session') })
}

/** Cached data belongs to whoever was signed in, so only the session itself is kept. */
function forgetCachedData(queryClient: QueryClient) {
  queryClient.removeQueries({ predicate: (query) => query.queryKey[0] !== sessionKey[0] })
}

/** For requests that sign someone in. They all respond with the new session. */
export function useSignInMutation<Values extends object>(
  request: (values: Values) => Promise<Session>,
  onSignedIn: (session: Session) => void,
) {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: request,
    onSuccess: (session) => {
      forgetCachedData(queryClient)
      queryClient.setQueryData(sessionKey, session)
      onSignedIn(session)
    },
  })
}

export function useSignOut() {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: () => api('DELETE', '/session'),
    onSuccess: () => {
      forgetCachedData(queryClient)
      queryClient.setQueryData<Session>(sessionKey, { user: null, teams: [] })
    },
  })
}
