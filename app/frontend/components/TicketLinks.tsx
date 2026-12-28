import { useEffect, useState } from 'react'
import { confirmRemoval, ErrorMessage } from '@/components/Form'
import { QueryState } from '@/components/QueryState'
import { api } from '@/lib/api'
import { searchTickets, useLinkMutation, useLinks, type TicketLink, type TicketSearchHit } from '@/lib/projects'

type Props = { projectId: number; ticketId: number; canEdit: boolean }

export function TicketLinks({ projectId, ticketId, canEdit }: Props) {
  const links = useLinks(projectId, ticketId)

  return (
    <section className="comments" aria-labelledby="links-heading">
      <h3 id="links-heading">Links</h3>
      <QueryState query={links}>{(list) => <LinkList projectId={projectId} ticketId={ticketId} links={list} canEdit={canEdit} />}</QueryState>
      {canEdit && <AddLink projectId={projectId} ticketId={ticketId} />}
    </section>
  )
}

function LinkList({
  projectId,
  ticketId,
  links,
  canEdit,
}: {
  projectId: number
  ticketId: number
  links: TicketLink[]
  canEdit: boolean
}) {
  const remove = useLinkMutation(projectId, ticketId, (path, id: number) => api('DELETE', `${path}/${id}`))

  if (links.length === 0) return <p className="muted">No linked tickets.</p>

  return (
    <>
      {remove.error && <ErrorMessage error={remove.error} />}
      <ul className="comment-list">
        {links.map((link) => (
          <li key={link.id}>
            <div className="comment-meta">
              <strong>{labelFor(link.direction)}</strong>
              <span>
                {link.ticket
                  ? `${link.ticket.title} · ${link.ticket.project_name} · ${link.ticket.team_name}`
                  : "A ticket you can't open"}
              </span>
            </div>
            {canEdit && (
              <button
                type="button"
                className="secondary"
                disabled={remove.isPending}
                onClick={() => confirmRemoval('Remove this link?') && remove.mutate(link.id)}
              >
                Remove
              </button>
            )}
          </li>
        ))}
      </ul>
    </>
  )
}

function AddLink({ projectId, ticketId }: { projectId: number; ticketId: number }) {
  const [query, setQuery] = useState('')
  const [hits, setHits] = useState<TicketSearchHit[]>([])
  const [kind, setKind] = useState<'blocked_by' | 'blocks' | 'related'>('blocked_by')
  const [error, setError] = useState<Error | null>(null)
  const add = useLinkMutation(
    projectId,
    ticketId,
    (path, values: { linked_ticket_id: number; kind: string; direction: string }) => api('POST', path, values),
  )

  useEffect(() => {
    const value = query.trim()
    if (value.length < 2) {
      setHits([])
      return
    }

    const timeout = window.setTimeout(() => {
      searchTickets(value)
        .then((results) => {
          setHits(results.filter((hit) => hit.id !== ticketId))
          setError(null)
        })
        .catch((caught) => setError(caught instanceof Error ? caught : new Error('Search failed')))
    }, 200)

    return () => window.clearTimeout(timeout)
  }, [query, ticketId])

  return (
    <div className="form">
      <label className="field">
        Link type
        <select value={kind} onChange={(event) => setKind(event.target.value as typeof kind)}>
          <option value="blocked_by">Blocked by</option>
          <option value="blocks">Blocks</option>
          <option value="related">Related to</option>
        </select>
      </label>
      <label className="field">
        Find a ticket
        <input
          type="search"
          value={query}
          autoComplete="off"
          placeholder="Title"
          onChange={(event) => setQuery(event.target.value)}
        />
      </label>
      {(error || add.error) && <ErrorMessage error={error ?? add.error!} />}
      {hits.length > 0 && (
        <ul className="list">
          {hits.map((hit) => (
            <li key={hit.id}>
              <div className="person">
                <strong>{hit.title}</strong>
                <span className="muted">
                  {hit.project_name} · {hit.team_name}
                </span>
              </div>
              <button
                type="button"
                className="secondary"
                disabled={add.isPending}
                onClick={() =>
                  add.mutate(
                    {
                      linked_ticket_id: hit.id,
                      kind: kind === 'related' ? 'related' : 'blocks',
                      direction: kind === 'blocks' ? 'blocks' : 'blocked_by',
                    },
                    {
                      onSuccess: () => {
                        setQuery('')
                        setHits([])
                      },
                    },
                  )
                }
              >
                Add
              </button>
            </li>
          ))}
        </ul>
      )}
    </div>
  )
}

function labelFor(direction: TicketLink['direction']) {
  if (direction === 'blocked_by') return 'Blocked by'
  if (direction === 'blocks') return 'Blocks'
  return 'Related to'
}
