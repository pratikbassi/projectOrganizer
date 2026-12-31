import type { UseQueryResult } from '@tanstack/react-query'
import type { ReactNode } from 'react'
import { ErrorMessage } from '@/components/Form'

type Props<Data> = { query: Pick<UseQueryResult<Data>, 'data' | 'error'>; children: (data: Data) => ReactNode }

/** Shows a query's data once it loads, or its error if it can't. */
export function QueryState<Data>({ query, children }: Props<Data>) {
  if (query.data !== undefined) return children(query.data)
  if (query.error) return <ErrorMessage error={query.error} />
  return <p className="muted">Loading…</p>
}
