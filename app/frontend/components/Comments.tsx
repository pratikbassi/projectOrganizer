import { useState } from 'react'
import { changedValues, ErrorMessage, Form, TextAreaField } from '@/components/Form'
import { QueryState } from '@/components/QueryState'
import { useTeamContext } from '@/components/TeamLayout'
import { api } from '@/lib/api'
import { useCommentMutation, useComments, type Comment } from '@/lib/projects'

type Props = { teamId: number; projectId: number; ticketId: number; archived: boolean }

export function Comments({ teamId, projectId, ticketId, archived }: Props) {
  const comments = useComments(teamId, projectId, ticketId)
  const create = useCommentMutation(teamId, projectId, ticketId, (path, values: object) => api('POST', path, values))

  return (
    <section className="comments" aria-labelledby="comments-heading">
      <h3 id="comments-heading">Comments</h3>
      <QueryState query={comments}>
        {(list) =>
          list.length === 0 ? (
            <p className="muted">No comments yet.</p>
          ) : (
            <ul className="comment-list">
              {list.map((comment) => (
                <CommentItem
                  key={comment.id}
                  teamId={teamId}
                  projectId={projectId}
                  ticketId={ticketId}
                  comment={comment}
                  archived={archived}
                />
              ))}
            </ul>
          )
        }
      </QueryState>
      {!archived && (
        <Form mutation={create} submitLabel="Add comment" resetOnSuccess>
          <TextAreaField label="Comment" name="body" rows={3} />
        </Form>
      )}
    </section>
  )
}

type ItemProps = {
  teamId: number
  projectId: number
  ticketId: number
  comment: Comment
  archived: boolean
}

function CommentItem({ teamId, projectId, ticketId, comment, archived }: ItemProps) {
  const { user } = useTeamContext()
  const [editing, setEditing] = useState(false)
  const mine = comment.user_id === user.id
  const edited = comment.updated_at > comment.created_at

  return (
    <li>
      <div className="comment-meta">
        <strong>{comment.author_name}</strong>
        <span className="muted">
          {formatTime(comment.created_at)}
          {edited ? ' · Edited' : ''}
        </span>
      </div>
      {editing ? (
        <EditComment
          teamId={teamId}
          projectId={projectId}
          ticketId={ticketId}
          comment={comment}
          onDone={() => setEditing(false)}
        />
      ) : (
        <>
          <p className="comment-body">{comment.body}</p>
          {mine && !archived && (
            <CommentActions
              teamId={teamId}
              projectId={projectId}
              ticketId={ticketId}
              comment={comment}
              onEdit={() => setEditing(true)}
            />
          )}
        </>
      )}
    </li>
  )
}

function EditComment({
  teamId,
  projectId,
  ticketId,
  comment,
  onDone,
}: {
  teamId: number
  projectId: number
  ticketId: number
  comment: Comment
  onDone: () => void
}) {
  const [initial] = useState(comment)
  const save = useCommentMutation(teamId, projectId, ticketId, (path, values: object) =>
    api('PATCH', `${path}/${initial.id}`, changedValues(initial, values)),
  )

  return (
    <>
      <Form mutation={save} submitLabel="Save comment" onSuccess={onDone}>
        <TextAreaField label="Comment" name="body" rows={3} defaultValue={initial.body} />
      </Form>
      <button type="button" className="secondary" onClick={onDone}>
        Cancel
      </button>
    </>
  )
}

function CommentActions({
  teamId,
  projectId,
  ticketId,
  comment,
  onEdit,
}: {
  teamId: number
  projectId: number
  ticketId: number
  comment: Comment
  onEdit: () => void
}) {
  const remove = useCommentMutation(teamId, projectId, ticketId, (path) => api('DELETE', `${path}/${comment.id}`))

  const confirmRemoval = () => {
    if (window.confirm("Delete this comment? This can't be undone.")) remove.mutate(undefined)
  }

  return (
    <div className="actions">
      {remove.error && <ErrorMessage error={remove.error} />}
      <button type="button" className="secondary" onClick={onEdit}>
        Edit
      </button>
      <button type="button" className="secondary" disabled={remove.isPending} onClick={confirmRemoval}>
        Delete
      </button>
    </div>
  )
}

function formatTime(value: string) {
  return new Date(value).toLocaleString(undefined, {
    month: 'short',
    day: 'numeric',
    year: 'numeric',
    hour: 'numeric',
    minute: '2-digit',
  })
}
