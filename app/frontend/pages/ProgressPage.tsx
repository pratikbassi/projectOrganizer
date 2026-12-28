import { Link } from 'react-router'
import { QueryState } from '@/components/QueryState'
import { useProgress } from '@/lib/projects'

export function ProgressPage() {
  const progress = useProgress()

  return (
    <>
      <h1>Progress</h1>
      <QueryState query={progress}>
        {(projects) =>
          projects.length === 0 ? (
            <p className="muted">No projects to show yet.</p>
          ) : (
            <ul className="list">
              {projects.map((project) => (
                <li key={project.id}>
                  <div className="person">
                    <Link to={`/teams/${project.open_team_id}/projects/${project.id}`}>{project.name}</Link>
                    <span className="muted">{project.team.name}</span>
                    <span className="muted">
                      {project.columns.map((column) => `${column.name} ${column.ticket_count}`).join(' · ')}
                    </span>
                    {project.teams.length > 1 && (
                      <span className="muted">
                        {project.teams.map((team) => `${team.name} ${team.ticket_count}`).join(' · ')}
                      </span>
                    )}
                  </div>
                </li>
              ))}
            </ul>
          )
        }
      </QueryState>
    </>
  )
}
