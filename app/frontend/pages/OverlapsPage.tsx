import { useEffect, useState } from 'react'
import { Link } from 'react-router'
import { confirmRemoval, ErrorMessage } from '@/components/Form'
import { QueryState } from '@/components/QueryState'
import { api } from '@/lib/api'
import {
  loadMoreOverlaps,
  useOverlapMutation,
  useOverlaps,
  type Overlap,
  type OverlapPage,
  type OverlapTicket,
} from '@/lib/overlaps'

export function OverlapsPage() {
  const overlaps = useOverlaps()

  return (
    <>
      <h1>Overlaps</h1>
      <p className="muted">
        Tickets from different teams on the same project that look similar. These are suggestions. Link, merge, or
        dismiss each one.
      </p>
      <QueryState query={overlaps}>{(page) => <OverlapList firstPage={page} />}</QueryState>
    </>
  )
}

function OverlapList({ firstPage }: { firstPage: OverlapPage }) {
  const [more, setMore] = useState<Overlap[]>([])
  const [nextId, setNextId] = useState(firstPage.next_id)
  const [loadingMore, setLoadingMore] = useState(false)
  const [error, setError] = useState<Error | null>(null)
  const overlaps = [...firstPage.overlaps, ...more]
  const firstKey = firstPage.overlaps.map((overlap) => overlap.id).join(',')

  useEffect(() => {
    setMore([])
    setNextId(firstPage.next_id)
  }, [firstKey, firstPage.next_id])
  const dismiss = useOverlapMutation((id) => api('POST', `/overlaps/${id}/dismiss`))
  const link = useOverlapMutation((id) => api('POST', `/overlaps/${id}/link`))
  const merge = useOverlapMutation((id, keep_ticket_id: number) => api('POST', `/overlaps/${id}/merge`, { keep_ticket_id }))
  const actionError = dismiss.error ?? link.error ?? merge.error ?? error

  const showMore = async () => {
    if (!nextId) return
    setLoadingMore(true)
    try {
      const page = await loadMoreOverlaps(nextId)
      setMore((current) => [...current, ...page.overlaps])
      setNextId(page.next_id)
      setError(null)
    } catch (caught) {
      setError(caught instanceof Error ? caught : new Error('Could not load more overlaps'))
    } finally {
      setLoadingMore(false)
    }
  }

  if (overlaps.length === 0) return <p className="muted">No open overlaps.</p>

  return (
    <>
      {actionError && <ErrorMessage error={actionError} />}
      <ul className="list">
        {overlaps.map((overlap) => (
          <li key={overlap.id}>
            <div className="person">
              <TicketLine ticket={overlap.ticket} />
              <TicketLine ticket={overlap.other_ticket} />
              <span className="muted">{overlap.ticket.project_name}</span>
            </div>
            {overlap.can_act ? (
              <div className="actions">
                <button type="button" className="secondary" disabled={link.isPending} onClick={() => link.mutate({ id: overlap.id, values: undefined })}>
                  Link as related
                </button>
                <MergeButton overlap={overlap} pending={merge.isPending} onMerge={(keepId) => merge.mutate({ id: overlap.id, values: keepId })} />
                <button
                  type="button"
                  className="secondary"
                  disabled={dismiss.isPending}
                  onClick={() => confirmRemoval('Dismiss this overlap?') && dismiss.mutate({ id: overlap.id, values: undefined })}
                >
                  Dismiss
                </button>
              </div>
            ) : (
              <span className="muted">You can view this overlap but not change it.</span>
            )}
          </li>
        ))}
      </ul>
      {nextId && (
        <button type="button" className="secondary" disabled={loadingMore} onClick={showMore}>
          Show more
        </button>
      )}
    </>
  )
}

function TicketLine({ ticket }: { ticket: OverlapTicket }) {
  return (
    <span>
      <Link to={`/teams/${ticket.open_team_id}/projects/${ticket.project_id}`}>{ticket.title}</Link>
      {` · ${ticket.team_name}`}
    </span>
  )
}

function MergeButton({
  overlap,
  pending,
  onMerge,
}: {
  overlap: Overlap
  pending: boolean
  onMerge: (keepId: number) => void
}) {
  const mergeInto = (keep: OverlapTicket, absorb: OverlapTicket) => {
    if (confirmRemoval(`Merge "${absorb.title}" into "${keep.title}"? "${absorb.title}" will be deleted.`)) onMerge(keep.id)
  }

  return (
    <>
      <button type="button" className="secondary" disabled={pending} onClick={() => mergeInto(overlap.ticket, overlap.other_ticket)}>
        Merge into first
      </button>
      <button type="button" className="secondary" disabled={pending} onClick={() => mergeInto(overlap.other_ticket, overlap.ticket)}>
        Merge into second
      </button>
    </>
  )
}
