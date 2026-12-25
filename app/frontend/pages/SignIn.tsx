import { Link, Navigate } from 'react-router'
import { Card } from '@/components/Card'
import { Field, Form } from '@/components/Form'
import { api } from '@/lib/api'
import { useSession, useSignInMutation, type Session } from '@/lib/session'

export function SignInForm({ emailAddress, onSignedIn }: { emailAddress?: string; onSignedIn: () => void }) {
  const signIn = useSignInMutation((values: object) => api<Session>('POST', '/session', values), onSignedIn)

  return (
    <Form mutation={signIn} submitLabel="Sign in">
      <Field
        label="Email address"
        name="email_address"
        type="email"
        autoComplete="username"
        defaultValue={emailAddress}
        readOnly={!!emailAddress}
      />
      <Field label="Password" name="password" type="password" autoComplete="current-password" />
    </Form>
  )
}

export function SignIn() {
  const { data: session } = useSession()
  if (session?.user) return <Navigate to="/" replace />

  return (
    <Card title="Sign in">
      <SignInForm onSignedIn={() => {}} />
      <p>
        <Link to="/forgot-password">Forgot your password?</Link>
      </p>
      <p>
        New here? <Link to="/sign-up">Create an account</Link>
      </p>
    </Card>
  )
}
