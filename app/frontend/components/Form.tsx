import { createContext, useContext, useId, type InputHTMLAttributes, type ReactNode } from 'react'
import { ApiError, type FieldErrors } from '@/lib/api'

const ErrorsContext = createContext<FieldErrors>({})

type FormProps<Values> = {
  mutation: {
    mutate: (values: Values, options?: { onSuccess: () => void }) => void
    isPending: boolean
    error: Error | null
  }
  submitLabel: string
  className?: string
  resetOnSuccess?: boolean
  children: ReactNode
}

/** Submits its named fields through a mutation and shows any errors the server returns. */
export function Form<Values extends object>({
  mutation,
  submitLabel,
  className = 'form',
  resetOnSuccess = false,
  children,
}: FormProps<Values>) {
  const errors = mutation.error instanceof ApiError ? mutation.error.errors : {}
  const showsFieldError = Object.keys(errors).some((field) => field !== 'base')

  return (
    <form
      className={className}
      noValidate
      onSubmit={(event) => {
        event.preventDefault()
        const form = event.currentTarget
        mutation.mutate(Object.fromEntries(new FormData(form)) as Values, {
          onSuccess: () => resetOnSuccess && form.reset(),
        })
      }}
    >
      <ErrorsContext value={errors}>{children}</ErrorsContext>
      {mutation.error && (errors.base || !showsFieldError) && <ErrorMessage error={mutation.error} />}
      <button type="submit" disabled={mutation.isPending}>
        {submitLabel}
      </button>
    </form>
  )
}

type FieldProps = InputHTMLAttributes<HTMLInputElement> & { label: string; name: string; hint?: string }

export function Field({ label, name, hint, ...input }: FieldProps) {
  const id = useId()
  const errors = useContext(ErrorsContext)[name]
  const note = errors ? `${label} ${errors[0]}` : hint

  return (
    <div className="field">
      <label htmlFor={id}>{label}</label>
      <input id={id} name={name} aria-invalid={!!errors} aria-describedby={note ? `${id}-note` : undefined} {...input} />
      {note && (
        <p id={`${id}-note`} className={errors ? 'error' : 'muted'}>
          {note}
        </p>
      )}
    </div>
  )
}

export function NewPasswordField({ label = 'Password' }: { label?: string }) {
  return <Field label={label} name="password" type="password" autoComplete="new-password" hint="At least 10 characters" />
}

export function ErrorMessage({ error }: { error: Error }) {
  return (
    <p className="error" role="alert">
      {error.message}
    </p>
  )
}
