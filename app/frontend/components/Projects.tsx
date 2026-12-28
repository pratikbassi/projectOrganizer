import { useState } from 'react'
import { Link } from 'react-router'
import { Field, Form, TextAreaField } from '@/components/Form'
import { QueryState } from '@/components/QueryState'
import { api } from '@/lib/api'
import { useProjects, type Project } from '@/lib/projects'
import { useTeamMutation } from '@/lib/teams'

export function Projects({ teamId }: { teamId: number }) {
  const create = useTeamMutation(teamId, 'projects', (path, values: object) => api('POST', path, values))
  const [showsArchived, setShowsArchived] = useState(false)

  return (
    <section aria-labelledby="projects-heading">
      <h2 id="projects-heading">Projects</h2>
      <ProjectList teamId={teamId} archived={false} />
      <details onToggle={(event) => setShowsArchived(event.currentTarget.open)}>
        <summary>Archived projects</summary>
        {showsArchived && <ProjectList teamId={teamId} archived />}
      </details>
      <h3>New project</h3>
      <Form mutation={create} submitLabel="Create project" resetOnSuccess>
        <ProjectFields />
      </Form>
    </section>
  )
}

export function ProjectFields({ project }: { project?: Pick<Project, 'name' | 'description'> }) {
  return (
    <>
      <Field label="Project name" name="name" autoComplete="off" defaultValue={project?.name} />
      <TextAreaField label="Description" name="description" rows={2} defaultValue={project?.description} />
    </>
  )
}

function ProjectList({ teamId, archived }: { teamId: number; archived: boolean }) {
  const projects = useProjects(teamId, { archived })

  return (
    <QueryState query={projects}>
      {(list) =>
        list.length === 0 ? (
          <p className="muted">{archived ? 'No archived projects.' : 'No projects yet. Create the first one below.'}</p>
        ) : (
          <ul className="list">
            {list.map((project) => (
              <li key={project.id}>
                <div className="person">
                  <Link to={`/teams/${teamId}/projects/${project.id}`}>{project.name}</Link>
                  {project.shared && <span className="muted">Shared from {project.team_name}</span>}
                  {project.description && <span className="muted">{project.description}</span>}
                </div>
              </li>
            ))}
          </ul>
        )
      }
    </QueryState>
  )
}
