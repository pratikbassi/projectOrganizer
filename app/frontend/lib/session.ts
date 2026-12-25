import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { api } from '@/lib/api'

export type Role = 'owner' | 'member'
export type User = { id: number; name: string; email_address: string }
export type Team = { id: number; name: string; role: Role }
export type Session = { user: User | null; teams: Team[] }

export const sessionKey = ['session']

export function useSession() {
  return useQuery({ queryKey: sessionKey, queryFn: () => api<Session>('GET', '/session') })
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
      queryClient.removeQueries({ queryKey: ['teams'] })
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
      queryClient.removeQueries({ queryKey: ['teams'] })
      queryClient.setQueryData<Session>(sessionKey, { user: null, teams: [] })
    },
  })
}
