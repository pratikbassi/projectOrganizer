import { useState } from 'react'
import { MemberOptions, PriorityOptions, TeamOptions } from '@/components/BoardOptions'
import {
  emptyFilters,
  filtersActive,
  type AssigneeFilter,
  type DueFilter,
  type PriorityFilter,
  type TeamFilter,
  type TicketFilters,
} from '@/lib/projects'

type Props = {
  filters: TicketFilters
  members?: { user_id: number; name: string }[]
  teams?: { id: number; name: string }[]
  matching: number
  total: number
  loading: boolean
  onChange: (filters: TicketFilters) => void
}

export function BoardFilters({ filters, members, teams, matching, total, loading, onChange }: Props) {
  const [open, setOpen] = useState(false)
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
      <div className="filter-more">
        <button
          type="button"
          className="secondary filter-toggle"
          aria-expanded={open}
          aria-controls="board-filter-fields"
          onClick={() => setOpen((current) => !current)}
        >
          Filters
        </button>
        <div id="board-filter-fields" className={open ? 'filter-fields open' : 'filter-fields'}>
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
          {teams && teams.length > 1 && (
            <label className="field">
              Team
              <select value={filters.team} onChange={(event) => set({ team: event.target.value as TeamFilter })}>
                <option value="">Any team</option>
                <TeamOptions teams={teams} />
              </select>
            </label>
          )}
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
        </div>
      </div>
      <button
        type="button"
        className="secondary clear-filters"
        disabled={!active}
        onClick={() => onChange(emptyFilters)}
      >
        Clear filters
      </button>
      <p className="muted board-status" role="status">
        Showing {matching} of {total} {total === 1 ? 'ticket' : 'tickets'}
        {loading && <span className="spinner" aria-hidden="true" />}
      </p>
    </form>
  )
}
