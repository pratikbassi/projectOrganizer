import { useQuery } from '@tanstack/react-query'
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
  assignee_id: number | null
  priority: Priority
  due_on: string | null
}
export type TicketDetails = Ticket & { description: string }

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
