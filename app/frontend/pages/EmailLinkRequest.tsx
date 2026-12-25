import { useMutation } from '@tanstack/react-query'
import { Link } from 'react-router'
import { Card } from '@/components/Card'
import { Field, Form } from '@/components/Form'
import { api } from '@/lib/api'

type Props = { title: string; intro: string; path: string; sentMessage: string }

/** Asks for an email address and sends it a link. */
function EmailLinkRequest({ title, intro, path, sentMessage }: Props) {
  const request = useMutation({
    mutationFn: (values: { email_address: string }) => api('POST', path, values),
  })

  if (request.isSuccess) {
    return (
      <Card title="Check your email">
        <p>{sentMessage}</p>
        <p>
          <Link to="/sign-in">Back to sign in</Link>
        </p>
      </Card>
    )
  }

  return (
    <Card title={title}>
      <p>{intro}</p>
      <Form mutation={request} submitLabel="Send link">
        <Field label="Email address" name="email_address" type="email" autoComplete="email" />
      </Form>
      <p>
        <Link to="/sign-in">Back to sign in</Link>
      </p>
    </Card>
  )
}

export function SignUp() {
  return (
    <EmailLinkRequest
      title="Create an account"
      intro="We'll email you a link to confirm your address and finish signing up."
      path="/sign_up_request"
      sentMessage="We sent you a link to finish signing up. It works for 24 hours."
    />
  )
}

export function ForgotPassword() {
  return (
    <EmailLinkRequest
      title="Reset your password"
      intro="We'll email you a link to choose a new password."
      path="/password_reset"
      sentMessage="If that address has an account, we sent it a reset link. It works for 15 minutes."
    />
  )
}
