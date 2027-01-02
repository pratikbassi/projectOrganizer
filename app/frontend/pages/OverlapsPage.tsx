import { Link } from 'react-router'
import { confirmRemoval, ErrorMessage } from '@/components/Form'
import { QueryState } from '@/components/QueryState'
import { api } from '@/lib/api'
import {
  useOverlapMutation,
  useOverlaps,
  type Overlap,
  type OverlapSide,
  type OverlapTicket,
} from '@/lib/overlaps'

export function OverlapsPage() {
  const overlaps = useOverlaps()

  return (
    <>
      <h1>Overlaps</h1>
      <p className="muted">
        Similar tickets from different teams. These are suggestions: link, merge, or dismiss each one. Hidden tickets still
        name the responsible team.
      </p>
      <QueryState query={overlaps}>
        {(data) => (
          <section className="dashboard-panel">
            <OverlapList
              overlaps={data.pages.flatMap((page) => page.overlaps)}
              hasMore={overlaps.hasNextPage}
              loadingMore={overlaps.isFetchingNextPage}
              error={overlaps.isFetchNextPageError ? overlaps.error : null}
              onMore={() => overlaps.fetchNextPage()}
            />
          </section>
        )}
      </QueryState>
    </>
  )
}

function OverlapList({
  overlaps,
  hasMore,
  loadingMore,
  error,
  onMore,
}: {
  overlaps: Overlap[]
  hasMore: boolean
  loadingMore: boolean
  error: Error | null
  onMore: () => void
}) {
  const dismiss = useOverlapMutation((id) => api('POST', `/overlaps/${id}/dismiss`))
  const link = useOverlapMutation((id) => api('POST', `/overlaps/${id}/link`))
  const merge = useOverlapMutation((id, keep_ticket_id: number) => api('POST', `/overlaps/${id}/merge`, { keep_ticket_id }))
  const actionError = dismiss.error ?? link.error ?? merge.error ?? error

  if (overlaps.length === 0) return <p className="muted">No open overlaps.</p>

  return (
    <>
      {actionError && <ErrorMessage error={actionError} />}
      <ul className="list card-grid">
        {overlaps.map((overlap) => (
          <li key={overlap.id}>
            <div className="person">
              <TicketLine side={overlap.ticket} />
              <TicketLine side={overlap.other_ticket} />
            </div>
            {overlap.can_dismiss || overlap.can_resolve ? (
              <div className="actions">
                {overlap.can_resolve && (
                  <>
                    <button type="button" className="secondary" disabled={link.isPending} onClick={() => link.mutate({ id: overlap.id, values: undefined })}>
                      Link as related
                    </button>
                    <MergeButton overlap={overlap} pending={merge.isPending} onMerge={(keepId) => merge.mutate({ id: overlap.id, values: keepId })} />
                  </>
                )}
                {overlap.can_dismiss && (
                  <button
                    type="button"
                    className="secondary"
                    disabled={dismiss.isPending}
                    onClick={() => confirmRemoval('Dismiss this overlap?') && dismiss.mutate({ id: overlap.id, values: undefined })}
                  >
                    Dismiss
                  </button>
                )}
              </div>
            ) : (
              <span className="muted">You can view this overlap but not change it.</span>
            )}
          </li>
        ))}
      </ul>
      {hasMore && (
        <button type="button" className="secondary" disabled={loadingMore} onClick={onMore}>
          Show more
        </button>
      )}
    </>
  )
}

function TicketLine({ side }: { side: OverlapSide }) {
  if (!side.ticket) {
    return (
      <span>
        A ticket you can't open · {side.team_name}
      </span>
    )
  }

  return (
    <span>
      <Link to={`/teams/${side.ticket.open_team_id}/projects/${side.ticket.project_id}`}>{side.ticket.title}</Link>
      {` · ${side.ticket.project_name} · ${side.team_name}`}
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
  const first = overlap.ticket.ticket
  const second = overlap.other_ticket.ticket
  if (!first || !second) return null

  const mergeInto = (keep: OverlapTicket, absorb: OverlapTicket) => {
    if (confirmRemoval(`Merge "${absorb.title}" into "${keep.title}"? "${absorb.title}" will be deleted.`)) onMerge(keep.id)
  }

  return (
    <>
      <button type="button" className="secondary" disabled={pending} onClick={() => mergeInto(first, second)}>
        Keep “{first.title}” · {overlap.ticket.team_name}
      </button>
      <button type="button" className="secondary" disabled={pending} onClick={() => mergeInto(second, first)}>
        Keep “{second.title}” · {overlap.other_ticket.team_name}
      </button>
    </>
  )
}
