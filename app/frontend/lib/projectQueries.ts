import { useQuery } from '@tanstack/react-query'
import { api } from '@/lib/api'
import {
  commentsKey,
  commentsPath,
  projectKey,
  ticketsKey,
  ticketsPath,
  ticketsQuery,
  type Board,
  type CommentPage,
  type Participant,
  type ProgressProject,
  type Project,
  type Share,
  type TicketDetails,
  type TicketFilters,
  type TicketLink,
  type TicketPage,
  type TicketSearchHit,
} from '@/lib/projectTypes'
import { teamKey } from '@/lib/teams'

export function useProjects(teamId: number, { archived }: { archived: boolean }) {
  return useQuery({
    queryKey: teamKey(teamId, 'projects', archived ? 'archived' : 'active'),
    queryFn: () => api<Project[]>('GET', `/teams/${teamId}/projects${archived ? '?archived=true' : ''}`),
  })
}

export function useBoard(projectId: number) {
  return useQuery({
    queryKey: projectKey(projectId),
    queryFn: () => api<Board>('GET', `/projects/${projectId}`),
  })
}

export function useParticipants(projectId: number) {
  return useQuery({
    queryKey: projectKey(projectId, 'participants'),
    queryFn: () => api<Participant[]>('GET', `/projects/${projectId}/participants`),
  })
}

export function useShares(projectId: number) {
  return useQuery({
    queryKey: projectKey(projectId, 'shares'),
    queryFn: () => api<Share[]>('GET', `/projects/${projectId}/shares`),
  })
}

export function useProgress() {
  return useQuery({
    queryKey: ['progress'],
    queryFn: () => api<ProgressProject[]>('GET', '/progress'),
  })
}

export function useTickets(projectId: number, filters: TicketFilters) {
  return useQuery({
    queryKey: ticketsKey(projectId, filters),
    queryFn: () => api<TicketPage>('GET', `${ticketsPath(projectId)}${ticketsQuery(filters)}`),
    // Keep the current board on screen while a new search or filter loads.
    placeholderData: (previous) => previous,
  })
}

export function useTicket(projectId: number, ticketId: number) {
  return useQuery({
    queryKey: projectKey(projectId, 'tickets', ticketId),
    queryFn: () => api<TicketDetails>('GET', `${ticketsPath(projectId)}/${ticketId}`),
    // Forms start from this data, so opening a ticket again must never show an old copy.
    gcTime: 0,
  })
}

export function useLinks(projectId: number, ticketId: number) {
  return useQuery({
    queryKey: projectKey(projectId, 'links', ticketId),
    queryFn: () => api<TicketLink[]>('GET', `${ticketsPath(projectId)}/${ticketId}/links`),
    gcTime: 0,
  })
}

export function useComments(projectId: number, ticketId: number) {
  return useQuery({
    queryKey: commentsKey(projectId, ticketId),
    queryFn: () => api<CommentPage>('GET', commentsPath(projectId, ticketId)),
    gcTime: 0,
  })
}

export async function loadMoreTickets(
  projectId: number,
  filters: TicketFilters,
  columnId: number,
  afterId: number,
) {
  return api<TicketPage>(
    'GET',
    `${ticketsPath(projectId)}${ticketsQuery(filters, { column_id: String(columnId), after_id: String(afterId) })}`,
  )
}

export async function loadMoreComments(projectId: number, ticketId: number, afterId: number) {
  return api<CommentPage>('GET', `${commentsPath(projectId, ticketId)}?after_id=${afterId}`)
}

export async function refreshTicketCount(projectId: number, ticketId: number) {
  return api<TicketDetails>('GET', `${ticketsPath(projectId)}/${ticketId}`)
}

export async function searchTickets(query: string) {
  return api<TicketSearchHit[]>('GET', `/ticket_searches?q=${encodeURIComponent(query)}`)
}
