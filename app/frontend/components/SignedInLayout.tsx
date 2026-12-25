import { Link, Navigate, NavLink, Outlet } from 'react-router'
import { QueryState } from '@/components/QueryState'
import { useSession, useSignOut } from '@/lib/session'

export function SignedInLayout() {
  const session = useSession()
  const signOut = useSignOut()

  return (
    <QueryState query={session}>
      {({ user, teams }) =>
        user ? (
          <>
            <header className="top-bar">
              <Link to="/" className="brand">
                Project Organizer
              </Link>
              {teams.length > 1 && (
                <nav aria-label="Teams">
                  {teams.map((team) => (
                    <NavLink key={team.id} to={`/teams/${team.id}`}>
                      {team.name}
                    </NavLink>
                  ))}
                </nav>
              )}
              <span className="account">{user.name}</span>
              <button type="button" className="secondary" onClick={() => signOut.mutate()} disabled={signOut.isPending}>
                Sign out
              </button>
            </header>
            <main className="page">
              <Outlet />
            </main>
          </>
        ) : (
          <Navigate to="/sign-in" replace />
        )
      }
    </QueryState>
  )
}
