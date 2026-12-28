import { useMutation, useQueryClient } from '@tanstack/react-query'
import { api } from '@/lib/api'
import { refreshTicketCount } from '@/lib/projectQueries'
import {
  columnsPath,
  commentsKey,
  commentsPath,
  placeTicket,
  projectKey,
  ticketsKey,
  ticketsPath,
  withCommentCount,
  type TicketFilters,
  type TicketMove,
  type TicketPage,
} from '@/lib/projectTypes'
import { useRefreshingMutation } from '@/lib/teams'

/** Runs a change to a board resource, then refreshes the matching list. */
export function useBoardMutation<Values = void>(
  projectId: number,
  list: 'tickets' | 'board' | 'comments',
  request: (values: Values) => Promise<unknown>,
  rest: (string | number)[] = [],
) {
  const queryKey = list === 'board' ? projectKey(projectId) : projectKey(projectId, list, ...rest)
  return useRefreshingMutation(queryKey, request)
}

export function useTicketMutation<Values = void>(
  projectId: number,
  request: (path: string, values: Values) => Promise<unknown>,
) {
  return useBoardMutation(projectId, 'tickets', (values: Values) => request(ticketsPath(projectId), values))
}

export function useCommentMutation<Values = void>(
  projectId: number,
  ticketId: number,
  request: (path: string, values: Values) => Promise<unknown>,
) {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: (values: Values) => request(commentsPath(projectId, ticketId), values),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: commentsKey(projectId, ticketId) })
      const ticket = await refreshTicketCount(projectId, ticketId)
      queryClient.setQueriesData<TicketPage>({ queryKey: projectKey(projectId, 'tickets') }, (page) =>
        withCommentCount(page, ticketId, ticket.comments_count),
      )
    },
  })
}

export function useColumnMutation<Values = void>(
  projectId: number,
  request: (path: string, values: Values) => Promise<unknown>,
) {
  return useBoardMutation(projectId, 'board', (values: Values) => request(columnsPath(projectId), values))
}

export function useShareMutation<Values = void>(
  projectId: number,
  request: (path: string, values: Values) => Promise<unknown>,
) {
  return useProjectMutation(projectId, (values: Values) => request(`/projects/${projectId}/shares`, values))
}

/** Refreshes the board and every team list that might show this project. */
export function useProjectMutation<Values = void>(projectId: number, request: (values: Values) => Promise<unknown>) {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: request,
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: projectKey(projectId) })
      await queryClient.invalidateQueries({ queryKey: ['teams'] })
      await queryClient.invalidateQueries({ queryKey: ['progress'] })
    },
  })
}

export function useLinkMutation<Values = void>(
  projectId: number,
  ticketId: number,
  request: (path: string, values: Values) => Promise<unknown>,
) {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: (values: Values) => request(`${ticketsPath(projectId)}/${ticketId}/links`, values),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: projectKey(projectId, 'links', ticketId) })
      await queryClient.invalidateQueries({ queryKey: projectKey(projectId, 'tickets') })
    },
  })
}

/** Moves a ticket on the board immediately, then confirms the new place with the server. */
export function useMoveTicket(projectId: number, filters: TicketFilters) {
  const queryClient = useQueryClient()
  const queryKey = ticketsKey(projectId, filters)

  return useMutation({
    mutationFn: ({ id, column_id, before_id }: TicketMove) =>
      api('PATCH', `${ticketsPath(projectId)}/${id}`, { column_id, before_id }),
    onMutate: async (move) => {
      await queryClient.cancelQueries({ queryKey })
      const previous = queryClient.getQueryData<TicketPage>(queryKey)
      queryClient.setQueryData<TicketPage>(queryKey, (page) =>
        page && { ...page, tickets: placeTicket(page.tickets, move) },
      )
      return { previous }
    },
    onError: (_error, _move, context) => {
      if (context?.previous) queryClient.setQueryData(queryKey, context.previous)
    },
    onSettled: () => queryClient.invalidateQueries({ queryKey: projectKey(projectId, 'tickets') }),
  })
}
