import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { api } from '@/lib/api'
import { teamKey, useRefreshingMutation } from '@/lib/teams'

export type Project = { id: number; name: string; description: string; archived: boolean }
export type Column = { id: number; name: string; ticket_count: number }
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
  comments_count: number
}
export type TicketDetails = Ticket & { description: string }
export type TicketMove = { id: number; column_id: number; before_id: number | null }
export type Comment = {
  id: number
  body: string
  user_id: number
  author_name: string
  created_at: string
  updated_at: string
}

export type AssigneeFilter = '' | 'me' | 'unassigned' | `${number}`
export type PriorityFilter = '' | Priority
export type DueFilter = '' | 'overdue' | 'dated' | 'undated'
export type TicketFilters = {
  query: string
  assignee: AssigneeFilter
  priority: PriorityFilter
  due: DueFilter
}

export type TicketPage = {
  tickets: Ticket[]
  counts: Record<string, number>
  matching: number
  total: number
  next_ids: Record<string, number | null>
}

export type CommentPage = { comments: Comment[]; next_id: number | null }

export const emptyFilters: TicketFilters = { query: '', assignee: '', priority: '', due: '' }

export function filtersActive(filters: TicketFilters) {
  return Boolean(filters.query.trim() || filters.assignee || filters.priority || filters.due)
}

export function filtersKey(filters: TicketFilters) {
  return [filters.query.trim(), filters.assignee, filters.priority, filters.due].join('|')
}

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

export function ticketsQuery(filters: TicketFilters, extra: Record<string, string> = {}) {
  const params = new URLSearchParams(extra)
  if (filters.query.trim()) params.set('q', filters.query.trim())
  if (filters.assignee) params.set('assignee', filters.assignee)
  if (filters.priority) params.set('priority', filters.priority)
  if (filters.due) params.set('due', filters.due)
  const query = params.toString()
  return query ? `?${query}` : ''
}

export function ticketsKey(teamId: number, projectId: number, filters: TicketFilters) {
  return teamKey(teamId, 'tickets', projectId, filtersKey(filters))
}

export function useTickets(teamId: number, projectId: number, filters: TicketFilters) {
  return useQuery({
    queryKey: ticketsKey(teamId, projectId, filters),
    queryFn: () => api<TicketPage>('GET', `${ticketsPath(teamId, projectId)}${ticketsQuery(filters)}`),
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

const commentsPath = (teamId: number, projectId: number, ticketId: number) =>
  `${ticketsPath(teamId, projectId)}/${ticketId}/comments`

export function commentsKey(teamId: number, projectId: number, ticketId: number) {
  return teamKey(teamId, 'comments', projectId, ticketId)
}

export function useComments(teamId: number, projectId: number, ticketId: number) {
  return useQuery({
    queryKey: commentsKey(teamId, projectId, ticketId),
    queryFn: () => api<CommentPage>('GET', commentsPath(teamId, projectId, ticketId)),
    gcTime: 0,
  })
}

/** Runs a change to a board resource, then refreshes the matching list. */
export function useBoardMutation<Values = void>(
  teamId: number,
  projectId: number,
  list: 'tickets' | 'projects' | 'comments',
  request: (values: Values) => Promise<unknown>,
  rest: (string | number)[] = [],
) {
  return useRefreshingMutation(teamKey(teamId, list, projectId, ...rest), request)
}

export function useTicketMutation<Values = void>(
  teamId: number,
  projectId: number,
  request: (path: string, values: Values) => Promise<unknown>,
) {
  return useBoardMutation(teamId, projectId, 'tickets', (values: Values) =>
    request(ticketsPath(teamId, projectId), values),
  )
}

export function useCommentMutation<Values = void>(
  teamId: number,
  projectId: number,
  ticketId: number,
  request: (path: string, values: Values) => Promise<unknown>,
) {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: (values: Values) => request(commentsPath(teamId, projectId, ticketId), values),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: commentsKey(teamId, projectId, ticketId) })
      const ticket = await refreshTicketCount(teamId, projectId, ticketId)
      queryClient.setQueriesData<TicketPage>({ queryKey: teamKey(teamId, 'tickets', projectId) }, (page) =>
        withCommentCount(page, ticketId, ticket.comments_count),
      )
    },
  })
}

export function useColumnMutation<Values = void>(
  teamId: number,
  projectId: number,
  request: (path: string, values: Values) => Promise<unknown>,
) {
  return useBoardMutation(teamId, projectId, 'projects', (values: Values) =>
    request(columnsPath(teamId, projectId), values),
  )
}

/** Moves a ticket on the board immediately, then confirms the new place with the server. */
export function useMoveTicket(teamId: number, projectId: number, filters: TicketFilters) {
  const queryClient = useQueryClient()
  const queryKey = ticketsKey(teamId, projectId, filters)

  return useMutation({
    mutationFn: ({ id, column_id, before_id }: TicketMove) =>
      api('PATCH', `${ticketsPath(teamId, projectId)}/${id}`, { column_id, before_id }),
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
    onSettled: () => queryClient.invalidateQueries({ queryKey: teamKey(teamId, 'tickets', projectId) }),
  })
}

export async function loadMoreTickets(
  teamId: number,
  projectId: number,
  filters: TicketFilters,
  columnId: number,
  afterId: number,
) {
  return api<TicketPage>(
    'GET',
    `${ticketsPath(teamId, projectId)}${ticketsQuery(filters, { column_id: String(columnId), after_id: String(afterId) })}`,
  )
}

export async function loadMoreComments(teamId: number, projectId: number, ticketId: number, afterId: number) {
  return api<CommentPage>('GET', `${commentsPath(teamId, projectId, ticketId)}?after_id=${afterId}`)
}

export async function refreshTicketCount(teamId: number, projectId: number, ticketId: number) {
  return api<TicketDetails>('GET', `${ticketsPath(teamId, projectId)}/${ticketId}`)
}

/** Updates a ticket's comment count on a board page. Other cached ticket records are left alone. */
export function withCommentCount(page: TicketPage | undefined, ticketId: number, commentsCount: number) {
  if (!page?.tickets) return page
  return {
    ...page,
    tickets: page.tickets.map((item) => (item.id === ticketId ? { ...item, comments_count: commentsCount } : item)),
  }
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
