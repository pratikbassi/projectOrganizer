import {
  createContext,
  useContext,
  useId,
  type InputHTMLAttributes,
  type ReactNode,
  type SelectHTMLAttributes,
  type TextareaHTMLAttributes,
} from 'react'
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
  onSuccess?: () => void
  children: ReactNode
}

/** Submits its named fields through a mutation and shows any errors the server returns. */
export function Form<Values extends object>({
  mutation,
  submitLabel,
  className = 'form',
  resetOnSuccess = false,
  onSuccess,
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
          onSuccess: () => {
            if (resetOnSuccess) form.reset()
            onSuccess?.()
          },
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

/**
 * The submitted values that differ from what the form started with. Sending only these keeps
 * one person's edit from undoing a teammate's change to another field.
 */
export function changedValues(initial: object, values: object) {
  const before = new Map(Object.entries(initial))
  return Object.fromEntries(Object.entries(values).filter(([name, value]) => value !== String(before.get(name) ?? '')))
}

type LabelProps = { label: string; name: string; hint?: string }
type ControlProps = { id: string; name: string; 'aria-invalid': boolean; 'aria-describedby'?: string }

/** Labels a control and describes it with its error or hint. */
function LabeledControl({ label, name, hint, children }: LabelProps & { children: (props: ControlProps) => ReactNode }) {
  const id = useId()
  const errors = useContext(ErrorsContext)[name]
  const note = errors ? `${label} ${errors[0]}` : hint

  return (
    <div className="field">
      <label htmlFor={id}>{label}</label>
      {children({ id, name, 'aria-invalid': !!errors, 'aria-describedby': note ? `${id}-note` : undefined })}
      {note && (
        <p id={`${id}-note`} className={errors ? 'error' : 'muted'}>
          {note}
        </p>
      )}
    </div>
  )
}

export function Field({ label, name, hint, ...input }: InputHTMLAttributes<HTMLInputElement> & LabelProps) {
  return (
    <LabeledControl label={label} name={name} hint={hint}>
      {(control) => <input {...control} {...input} />}
    </LabeledControl>
  )
}

export function TextAreaField({ label, name, hint, ...input }: TextareaHTMLAttributes<HTMLTextAreaElement> & LabelProps) {
  return (
    <LabeledControl label={label} name={name} hint={hint}>
      {(control) => <textarea {...control} {...input} />}
    </LabeledControl>
  )
}

export function SelectField({ label, name, hint, ...input }: SelectHTMLAttributes<HTMLSelectElement> & LabelProps) {
  return (
    <LabeledControl label={label} name={name} hint={hint}>
      {(control) => <select {...control} {...input} />}
    </LabeledControl>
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

export function confirmRemoval(question: string) {
  return window.confirm(question)
}
