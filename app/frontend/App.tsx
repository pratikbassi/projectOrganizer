import { QueryClientProvider } from '@tanstack/react-query'
import { BrowserRouter, Link, Route, Routes } from 'react-router'
import { Card } from '@/components/Card'
import { SignedInLayout } from '@/components/SignedInLayout'
import { TeamLayout } from '@/components/TeamLayout'
import { queryClient } from '@/lib/queryClient'
import { AcceptInvitation } from '@/pages/AcceptInvitation'
import { CompleteSignUp } from '@/pages/CompleteSignUp'
import { ForgotPassword, SignUp } from '@/pages/EmailLinkRequest'
import { Home } from '@/pages/Home'
import { OverlapsPage } from '@/pages/OverlapsPage'
import { ProgressPage } from '@/pages/ProgressPage'
import { ProjectPage } from '@/pages/ProjectPage'
import { ResetPassword } from '@/pages/ResetPassword'
import { SignIn } from '@/pages/SignIn'
import { TeamPage } from '@/pages/TeamPage'

export function App() {
  return (
    <QueryClientProvider client={queryClient}>
      <BrowserRouter>
        <Routes>
          <Route element={<SignedInLayout />}>
            <Route index element={<Home />} />
            <Route path="progress" element={<ProgressPage />} />
            <Route path="overlaps" element={<OverlapsPage />} />
            <Route path="teams/:teamId" element={<TeamLayout />}>
              <Route index element={<TeamPage />} />
              <Route path="projects/:projectId" element={<ProjectPage />} />
            </Route>
          </Route>
          <Route path="sign-in" element={<SignIn />} />
          <Route path="sign-up" element={<SignUp />} />
          <Route path="sign-up/complete" element={<CompleteSignUp />} />
          <Route path="forgot-password" element={<ForgotPassword />} />
          <Route path="reset-password" element={<ResetPassword />} />
          <Route path="invitations/accept" element={<AcceptInvitation />} />
          <Route path="*" element={<NotFound />} />
        </Routes>
      </BrowserRouter>
    </QueryClientProvider>
  )
}

function NotFound() {
  return (
    <Card title="Page not found">
      <p>
        <Link to="/">Go home</Link>
      </p>
    </Card>
  )
}
