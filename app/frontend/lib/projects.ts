import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { api } from '@/lib/api'
import { teamKey, useRefreshingMutation } from '@/lib/teams'

export type Project = { id: number; name: string; description: string; archived: boolean }
export type Column = { id: number; name: string }
export type Board = Project & { columns: Column[] }

export const priorities = { low: 'Low', medium: 'Medium', high: 'High' }
export type Priority = keyof typeof priorities

/** What a board shows for each ticket. Descriptions load when a ticket is opened. */
export type Ticket = {
  id: number
  title: string
  column_id: number
  position: number
  assignee_id: number | null
  priority: Priority
  due_on: string | null
}
export type TicketDetails = Ticket & { description: string }
export type TicketMove = { id: number; column_id: number; before_id: number | null }

export function useProjects(teamId: number, { archived }: { archived: boolean }) {
  return useQuery({
    queryKey: teamKey(teamId, 'projects', archived ? 'archived' : 'active'),
    queryFn: () => api<Project[]>('GET', `/teams/${teamId}/projects${archived ? '?archived=true' : ''}`),
  })
}

export function useBoard(teamId: number, projectId: number) {
  return useQuery({
    queryKey: teamKey(teamId, 'projects', projectId),
    queryFn: () => api<Board>('GET', `/teams/${teamId}/projects/${projectId}`),
  })
}

const ticketsPath = (teamId: number, projectId: number) => `/teams/${teamId}/projects/${projectId}/tickets`
const columnsPath = (teamId: number, projectId: number) => `/teams/${teamId}/projects/${projectId}/columns`

export function useTickets(teamId: number, projectId: number) {
  return useQuery({
    queryKey: teamKey(teamId, 'tickets', projectId),
    queryFn: () => api<Ticket[]>('GET', ticketsPath(teamId, projectId)),
  })
}

export function useTicket(teamId: number, projectId: number, ticketId: number) {
  return useQuery({
    queryKey: teamKey(teamId, 'tickets', projectId, ticketId),
    queryFn: () => api<TicketDetails>('GET', `${ticketsPath(teamId, projectId)}/${ticketId}`),
    // Forms start from this data, so opening a ticket again must never show an old copy.
    gcTime: 0,
  })
}

/** Runs a change to a board's tickets, then refreshes that board. */
export function useTicketMutation<Values = void>(
  teamId: number,
  projectId: number,
  request: (path: string, values: Values) => Promise<unknown>,
) {
  return useRefreshingMutation(teamKey(teamId, 'tickets', projectId), (values: Values) =>
    request(ticketsPath(teamId, projectId), values),
  )
}

/** Runs a change to a board's columns, then refreshes that board. */
export function useColumnMutation<Values = void>(
  teamId: number,
  projectId: number,
  request: (path: string, values: Values) => Promise<unknown>,
) {
  return useRefreshingMutation(teamKey(teamId, 'projects', projectId), (values: Values) =>
    request(columnsPath(teamId, projectId), values),
  )
}

/** Moves a ticket on the board immediately, then confirms the new place with the server. */
export function useMoveTicket(teamId: number, projectId: number) {
  const queryClient = useQueryClient()
  const queryKey = teamKey(teamId, 'tickets', projectId)

  return useMutation({
    mutationFn: ({ id, column_id, before_id }: TicketMove) =>
      api('PATCH', `${ticketsPath(teamId, projectId)}/${id}`, { column_id, before_id }),
    onMutate: async (move) => {
      await queryClient.cancelQueries({ queryKey })
      const previous = queryClient.getQueryData<Ticket[]>(queryKey)
      queryClient.setQueryData<Ticket[]>(queryKey, (tickets) => tickets && placeTicket(tickets, move))
      return { previous }
    },
    onError: (_error, _move, context) => {
      if (context?.previous) queryClient.setQueryData(queryKey, context.previous)
    },
    onSettled: () => queryClient.invalidateQueries({ queryKey }),
  })
}

/** Reorders a board list so a ticket sits in front of `before_id`, or at the end of its column. */
export function placeTicket(tickets: Ticket[], { id, column_id, before_id }: TicketMove) {
  const ticket = tickets.find((item) => item.id === id)
  if (!ticket) return tickets

  const moved = { ...ticket, column_id }
  const rest = tickets.filter((item) => item.id !== id)
  if (before_id == null) {
    const lastIndex = rest.reduce((found, item, index) => (item.column_id === column_id ? index : found), -1)
    return [...rest.slice(0, lastIndex + 1), moved, ...rest.slice(lastIndex + 1)]
  }

  const index = rest.findIndex((item) => item.id === before_id)
  if (index < 0) return tickets
  return [...rest.slice(0, index), moved, ...rest.slice(index)]
}
