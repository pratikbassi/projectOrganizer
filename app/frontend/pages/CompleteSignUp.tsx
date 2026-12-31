import { useQuery } from '@tanstack/react-query'
import { Link, useNavigate, useSearchParams } from 'react-router'
import { Card } from '@/components/Card'
import { Field, Form, NewPasswordField } from '@/components/Form'
import { QueryState } from '@/components/QueryState'
import { api } from '@/lib/api'
import { useSignInMutation, type Session } from '@/lib/session'

export function CompleteSignUp() {
  const token = useSearchParams()[0].get('token') ?? ''
  const navigate = useNavigate()
  const link = useQuery({
    queryKey: ['sign-up', token],
    queryFn: () => api<{ email_address: string }>('GET', `/sign_up?${new URLSearchParams({ token })}`),
  })
  const signUp = useSignInMutation(
    (values: object) => api<Session>('POST', '/sign_up', { ...values, token }),
    () => navigate('/', { replace: true }),
  )

  return (
    <Card title="Finish signing up">
      <QueryState query={link}>
        {({ email_address }) => (
          <Form mutation={signUp} submitLabel="Create account">
            <Field
              label="Email address"
              name="email_address"
              type="email"
              autoComplete="username"
              defaultValue={email_address}
              readOnly
            />
            <Field label="Your name" name="name" autoComplete="name" />
            <Field label="Organization name" name="organization_name" autoComplete="organization" />
            <Field label="Team name" name="team_name" autoComplete="off" />
            <NewPasswordField />
          </Form>
        )}
      </QueryState>
      {link.isError && (
        <p>
          <Link to="/sign-up">Get a new link</Link>
        </p>
      )}
    </Card>
  )
}
