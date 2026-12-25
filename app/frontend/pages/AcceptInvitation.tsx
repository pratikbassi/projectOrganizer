import { useQuery } from '@tanstack/react-query'
import { useNavigate, useSearchParams } from 'react-router'
import { Card } from '@/components/Card'
import { Field, Form, NewPasswordField } from '@/components/Form'
import { QueryState } from '@/components/QueryState'
import { api } from '@/lib/api'
import { useSession, useSignInMutation, useSignOut, type Session } from '@/lib/session'
import { SignInForm } from '@/pages/SignIn'

type InvitationLink = { email_address: string; team_name: string; has_account: boolean }

export function AcceptInvitation() {
  const token = useSearchParams()[0].get('token') ?? ''
  const link = useQuery({
    queryKey: ['invitation', token],
    queryFn: () => api<InvitationLink>('GET', `/invitation_acceptance?${new URLSearchParams({ token })}`),
  })

  return (
    <Card title={link.data ? `Join ${link.data.team_name}` : 'Accept your invitation'}>
      <QueryState query={link}>{(invitation) => <Acceptance token={token} invitation={invitation} />}</QueryState>
    </Card>
  )
}

function Acceptance({ token, invitation }: { token: string; invitation: InvitationLink }) {
  const navigate = useNavigate()
  const session = useSession()
  const signOut = useSignOut()
  const accept = useSignInMutation(
    (values: object) => api<Session>('POST', '/invitation_acceptance', { ...values, token }),
    // The team they just joined is the newest one.
    ({ teams }) => navigate(`/teams/${teams.at(-1)?.id}`, { replace: true }),
  )

  return (
    <QueryState query={session}>
      {({ user }) => {
        if (user && user.email_address !== invitation.email_address) {
          return (
            <>
              <p>
                This invitation is for {invitation.email_address}, but you're signed in as {user.email_address}.
              </p>
              <button type="button" onClick={() => signOut.mutate()} disabled={signOut.isPending}>
                Sign out
              </button>
            </>
          )
        }

        if (user) {
          return (
            <Form mutation={accept} submitLabel="Join team">
              <p>You're signed in as {user.email_address}.</p>
            </Form>
          )
        }

        if (invitation.has_account) {
          return (
            <>
              <p>Sign in to join.</p>
              <SignInForm emailAddress={invitation.email_address} onSignedIn={() => accept.mutate({})} />
            </>
          )
        }

        return (
          <Form mutation={accept} submitLabel="Create account and join">
            <Field
              label="Email address"
              name="email_address"
              type="email"
              autoComplete="username"
              defaultValue={invitation.email_address}
              readOnly
            />
            <Field label="Your name" name="name" autoComplete="name" />
            <NewPasswordField />
          </Form>
        )
      }}
    </QueryState>
  )
}
