import { useRef, type ReactNode } from 'react'
import type { UseQueryResult } from '@tanstack/react-query'
import { ErrorMessage } from '@/components/Form'

type Props<Data> = { query: Pick<UseQueryResult<Data>, 'data' | 'error'>; children: (data: Data) => ReactNode }

/** Spinner and label used wherever a query has not returned yet. */
export function Loading() {
  return (
    <div className="loading" role="status">
      <div className="spinner" />
      <p className="muted">Loading…</p>
    </div>
  )
}

/** Shows a query's data once it loads, or its error if it can't. */
export function QueryState<Data>({ query, children }: Props<Data>) {
  const animate = useRef(query.data === undefined)

  if (query.data !== undefined) {
    const content = children(query.data)
    return animate.current ? <div className="loaded">{content}</div> : content
  }
  if (query.error) return <ErrorMessage error={query.error} />
  return <Loading />
}
