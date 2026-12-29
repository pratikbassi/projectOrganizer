import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { api } from '@/lib/api'

export type OverlapTicket = {
  id: number
  title: string
  project_id: number
  project_name: string
  open_team_id: number
}

export type OverlapSide = {
  team_id: number
  team_name: string
  ticket: OverlapTicket | null
}

export type Overlap = {
  id: number
  score: number
  can_dismiss: boolean
  can_resolve: boolean
  ticket: OverlapSide
  other_ticket: OverlapSide
}

export type OverlapPage = { overlaps: Overlap[]; next_id: number | null; open_count: number }

export const overlapsKey = ['overlaps']

export function useOverlaps() {
  return useQuery({
    queryKey: overlapsKey,
    queryFn: () => api<OverlapPage>('GET', '/overlaps'),
  })
}

export function useOverlapCount() {
  return useQuery({
    queryKey: [...overlapsKey, 'count'],
    queryFn: () => api<OverlapPage>('GET', '/overlaps?limit=1'),
  })
}

export async function loadMoreOverlaps(afterId: number) {
  return api<OverlapPage>('GET', `/overlaps?after_id=${afterId}`)
}

export function useOverlapMutation<Values = void>(request: (id: number, values: Values) => Promise<unknown>) {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: ({ id, values }: { id: number; values: Values }) => request(id, values),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: overlapsKey })
      await queryClient.invalidateQueries({ queryKey: ['projects'] })
      await queryClient.invalidateQueries({ queryKey: ['progress'] })
    },
  })
}
