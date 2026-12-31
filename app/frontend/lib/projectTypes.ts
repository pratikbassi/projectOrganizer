export type ProjectTeam = { id: number; name: string; access: 'editor' | 'viewer'; owner: boolean }
export type Project = {
  id: number
  name: string
  description: string
  archived: boolean
  team_id: number
  team_name: string
  shared: boolean
}
export type Column = { id: number; name: string; ticket_count: number }
export type Board = {
  id: number
  name: string
  description: string
  archived: boolean
  can_edit: boolean
  can_manage: boolean
  team: { id: number; name: string; organization_id: number }
  teams: ProjectTeam[]
  columns: Column[]
}

export const priorities = { low: 'Low', medium: 'Medium', high: 'High' }
export type Priority = keyof typeof priorities

/** What a board shows for each ticket. Descriptions load when a ticket is opened. */
export type Ticket = {
  id: number
  title: string
  column_id: number
  position: number
  assignee_id: number | null
  team_id: number
  priority: Priority
  due_on: string | null
  comments_count: number
  blocked: boolean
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
export type Participant = { user_id: number; name: string; team_ids: number[] }
export type Share = { id: number; team_id: number; name: string; access: 'editor' | 'viewer'; owner: boolean }
export type LinkedTicket = {
  id: number
  title: string
  project_id: number
  project_name: string
  team_id: number
  team_name: string
}
export type TicketLink = {
  id: number
  kind: 'blocks' | 'related'
  direction: 'blocked_by' | 'blocks' | 'related'
  ticket: LinkedTicket | null
}
export type TicketSearchHit = LinkedTicket
export type ProgressProject = {
  id: number
  name: string
  team: { id: number; name: string }
  open_team_id: number
  columns: Column[]
  teams: { id: number; name: string; ticket_count: number }[]
}

export type AssigneeFilter = '' | 'me' | 'unassigned' | `${number}`
export type PriorityFilter = '' | Priority
export type DueFilter = '' | 'overdue' | 'dated' | 'undated'
export type TeamFilter = '' | `${number}`
export type TicketFilters = {
  query: string
  assignee: AssigneeFilter
  team: TeamFilter
  priority: PriorityFilter
  due: DueFilter
}

export type TicketPage = {
  tickets: Ticket[]
  counts: Record<string, number>
  matching: number
  matching_counts: Record<string, number>
  total: number
  next_ids: Record<string, number | null>
}

export type CommentPage = { comments: Comment[]; next_id: number | null }

export const emptyFilters: TicketFilters = { query: '', assignee: '', team: '', priority: '', due: '' }

export function filtersActive(filters: TicketFilters) {
  return Boolean(filters.query.trim() || filters.assignee || filters.team || filters.priority || filters.due)
}

export function filtersKey(filters: TicketFilters) {
  return [filters.query.trim(), filters.assignee, filters.team, filters.priority, filters.due].join('|')
}

export const projectKey = (projectId: number, list?: string, ...rest: (string | number)[]) => [
  'projects',
  projectId,
  ...(list ? [list, ...rest] : []),
]

export function ticketsKey(projectId: number, filters: TicketFilters) {
  return projectKey(projectId, 'tickets', filtersKey(filters))
}

export function commentsKey(projectId: number, ticketId: number) {
  return projectKey(projectId, 'comments', ticketId)
}

export const ticketsPath = (projectId: number) => `/projects/${projectId}/tickets`
export const columnsPath = (projectId: number) => `/projects/${projectId}/columns`
export const commentsPath = (projectId: number, ticketId: number) => `${ticketsPath(projectId)}/${ticketId}/comments`

export function ticketsQuery(filters: TicketFilters, extra: Record<string, string> = {}) {
  const params = new URLSearchParams(extra)
  if (filters.query.trim()) params.set('q', filters.query.trim())
  if (filters.assignee) params.set('assignee', filters.assignee)
  if (filters.team) params.set('team_id', filters.team)
  if (filters.priority) params.set('priority', filters.priority)
  if (filters.due) params.set('due', filters.due)
  const query = params.toString()
  return query ? `?${query}` : ''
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
