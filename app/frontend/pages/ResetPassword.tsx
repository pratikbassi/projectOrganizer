import { Link, useNavigate, useSearchParams } from 'react-router'
import { Card } from '@/components/Card'
import { Form, NewPasswordField } from '@/components/Form'
import { api } from '@/lib/api'
import { useSignInMutation, type Session } from '@/lib/session'

export function ResetPassword() {
  const token = useSearchParams()[0].get('token') ?? ''
  const navigate = useNavigate()
  const reset = useSignInMutation(
    (values: object) => api<Session>('PATCH', '/password_reset', { ...values, token }),
    () => navigate('/', { replace: true }),
  )

  return (
    <Card title="Choose a new password">
      <p>You'll be signed out on all your other devices.</p>
      <Form mutation={reset} submitLabel="Save password">
        <NewPasswordField label="New password" />
      </Form>
      <p>
        <Link to="/forgot-password">Get a new link</Link>
      </p>
    </Card>
  )
}
