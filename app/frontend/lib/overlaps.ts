import { useInfiniteQuery, useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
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

export type OverlapCursor = { score: number; id: number }
export type OverlapPage = { overlaps: Overlap[]; next_cursor: OverlapCursor | null }

export const overlapsKey = ['overlaps']

function overlapsPath(cursor: OverlapCursor | null) {
  if (!cursor) return '/overlaps'
  return `/overlaps?${new URLSearchParams({ after_score: String(cursor.score), after_id: String(cursor.id) })}`
}

export function useOverlaps() {
  return useInfiniteQuery({
    queryKey: [...overlapsKey, 'list'],
    queryFn: ({ pageParam }) => api<OverlapPage>('GET', overlapsPath(pageParam)),
    initialPageParam: null as OverlapCursor | null,
    getNextPageParam: (page) => page.next_cursor,
  })
}

export function useOverlapCount() {
  return useQuery({
    queryKey: [...overlapsKey, 'count'],
    queryFn: () => api<{ open_count: number }>('GET', '/overlaps/count'),
  })
}

export function useOverlapMutation<Values = void>(request: (id: number, values: Values) => Promise<unknown>) {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: ({ id, values }: { id: number; values: Values }) => request(id, values),
    onSettled: async () => {
      await queryClient.invalidateQueries({ queryKey: overlapsKey })
      await queryClient.invalidateQueries({ queryKey: ['projects'] })
      await queryClient.invalidateQueries({ queryKey: ['progress'] })
    },
  })
}
