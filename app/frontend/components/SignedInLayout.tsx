import { useState, type ReactNode } from 'react'
import { Link, Navigate, NavLink, Outlet, useNavigate } from 'react-router'
import { CreateTeamFields } from '@/components/CreateTeamFields'
import { Dialog } from '@/components/Dialog'
import { Form } from '@/components/Form'
import { QueryState } from '@/components/QueryState'
import { useLiveTeams } from '@/lib/live'
import { useOverlapCount } from '@/lib/overlaps'
import { useSession, useSignOut, type Team, type User } from '@/lib/session'
import { useCreateTeam } from '@/lib/teams'

export function SignedInLayout() {
  const session = useSession()

  return (
    <QueryState query={session}>
      {({ user, teams }) => (user ? <SignedInApp user={user} teams={teams} /> : <Navigate to="/sign-in" replace />)}
    </QueryState>
  )
}

function SignedInApp({ user, teams }: { user: User; teams: Team[] }) {
  const signOut = useSignOut()
  const navigate = useNavigate()
  const [menuOpen, setMenuOpen] = useState(false)
  const [creatingTeam, setCreatingTeam] = useState(false)
  const createTeam = useCreateTeam((team) => {
    setCreatingTeam(false)
    navigate(`/teams/${team.id}`)
  })
  const overlapCount = useOverlapCount().data?.open_count ?? 0

  const closeMenu = () => setMenuOpen(false)

  return (
    <LiveTeams teamIds={teams.map((team) => team.id)}>
      <header className="top-bar">
        <Link to="/" className="brand">
          Project Organizer
        </Link>
        <button
          type="button"
          className="secondary menu-toggle"
          aria-expanded={menuOpen}
          aria-controls="app-menu"
          onClick={() => setMenuOpen((open) => !open)}
        >
          Menu
        </button>
        <div id="app-menu" className={menuOpen ? 'nav-panel open' : 'nav-panel'} onClick={closeMenu}>
          <nav aria-label="Teams">
            {teams.map((team) => (
              <NavLink key={team.id} to={`/teams/${team.id}`}>
                {team.name}
              </NavLink>
            ))}
            <NavLink to="/progress">Progress</NavLink>
            <NavLink to="/overlaps">{overlapCount > 0 ? `Overlaps (${overlapCount})` : 'Overlaps'}</NavLink>
          </nav>
          <div className="account-actions">
            <button
              type="button"
              className="secondary"
              onClick={() => {
                closeMenu()
                setCreatingTeam(true)
              }}
            >
              Create team
            </button>
            <span className="account">{user.name}</span>
            <button type="button" className="secondary" onClick={() => signOut.mutate()} disabled={signOut.isPending}>
              Sign out
            </button>
          </div>
        </div>
      </header>
      <main className="page">
        <Outlet />
      </main>
      {creatingTeam && (
        <Dialog title="Create team" onClose={() => setCreatingTeam(false)}>
          {(close) => (
            <Form mutation={createTeam} submitLabel="Create team" onSuccess={close}>
              <CreateTeamFields />
            </Form>
          )}
        </Dialog>
      )}
    </LiveTeams>
  )
}

function LiveTeams({ teamIds, children }: { teamIds: number[]; children: ReactNode }) {
  useLiveTeams(teamIds)
  return children
}
