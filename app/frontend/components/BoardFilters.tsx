import { MemberOptions, PriorityOptions } from '@/components/BoardOptions'
import {
  emptyFilters,
  filtersActive,
  type AssigneeFilter,
  type DueFilter,
  type PriorityFilter,
  type TicketFilters,
} from '@/lib/projects'

type Props = {
  filters: TicketFilters
  members?: { user_id: number; name: string }[]
  matching: number
  total: number
  onChange: (filters: TicketFilters) => void
}

export function BoardFilters({ filters, members, matching, total, onChange }: Props) {
  const set = (patch: Partial<TicketFilters>) => onChange({ ...filters, ...patch })
  const active = filtersActive(filters)

  return (
    <form className="board-filters" onSubmit={(event) => event.preventDefault()}>
      <label className="field">
        Search
        <input
          type="search"
          value={filters.query}
          autoComplete="off"
          placeholder="Title or description"
          onChange={(event) => set({ query: event.target.value })}
        />
      </label>
      <label className="field">
        Assignee
        <select
          value={filters.assignee}
          onChange={(event) => set({ assignee: event.target.value as AssigneeFilter })}
        >
          <option value="">Anyone</option>
          <option value="me">Me</option>
          <option value="unassigned">Unassigned</option>
          {members && <MemberOptions members={members} />}
        </select>
      </label>
      <label className="field">
        Priority
        <select
          value={filters.priority}
          onChange={(event) => set({ priority: event.target.value as PriorityFilter })}
        >
          <option value="">Any</option>
          <PriorityOptions />
        </select>
      </label>
      <label className="field">
        Due
        <select value={filters.due} onChange={(event) => set({ due: event.target.value as DueFilter })}>
          <option value="">Any</option>
          <option value="overdue">Overdue</option>
          <option value="dated">Has a due date</option>
          <option value="undated">No due date</option>
        </select>
      </label>
      {active && (
        <button type="button" className="secondary" onClick={() => onChange(emptyFilters)}>
          Clear filters
        </button>
      )}
      {active && (
        <p className="muted">
          Showing {matching} of {total} {total === 1 ? 'ticket' : 'tickets'}
        </p>
      )}
    </form>
  )
}
