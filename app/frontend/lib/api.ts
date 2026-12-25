export type FieldErrors = Record<string, string[]>

export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly errors: FieldErrors,
  ) {
    super(errors.base?.[0] ?? 'Something went wrong. Try again.')
  }
}

type Method = 'GET' | 'POST' | 'PATCH' | 'DELETE'

export async function api<T = void>(method: Method, path: string, body?: object): Promise<T> {
  const csrfToken = document.querySelector<HTMLMetaElement>('meta[name=csrf-token]')?.content
  const response = await fetch(`/api${path}`, {
    method,
    headers: {
      Accept: 'application/json',
      ...(body && { 'Content-Type': 'application/json' }),
      ...(csrfToken && { 'X-CSRF-Token': csrfToken }),
    },
    body: body && JSON.stringify(body),
  })

  const text = await response.text()
  const isJson = response.headers.get('Content-Type')?.includes('json')
  const data = text && isJson ? JSON.parse(text) : undefined

  if (!response.ok) throw new ApiError(response.status, data?.errors ?? {})
  return data as T
}
