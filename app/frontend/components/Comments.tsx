import { createContext, useContext, useState } from 'react'
import { useQueryClient } from '@tanstack/react-query'
import { changedValues, confirmRemoval, ErrorMessage, Form, TextAreaField } from '@/components/Form'
import { QueryState } from '@/components/QueryState'
import { useTeamContext } from '@/components/TeamLayout'
import { api } from '@/lib/api'
import {
  commentsKey,
  loadMoreComments,
  useCommentMutation,
  useComments,
  type Comment,
  type CommentPage,
} from '@/lib/projects'

type CommentsContextValue = { teamId: number; projectId: number; ticketId: number; archived: boolean }
const CommentsContext = createContext<CommentsContextValue | null>(null)

function useCommentsContext() {
  const value = useContext(CommentsContext)
  if (!value) throw new Error('Comments context is missing')
  return value
}

type Props = CommentsContextValue

export function Comments(props: Props) {
  const comments = useComments(props.teamId, props.projectId, props.ticketId)
  const create = useCommentMutation(props.teamId, props.projectId, props.ticketId, (path, values: object) =>
    api('POST', path, values),
  )

  return (
    <CommentsContext value={props}>
      <section className="comments" aria-labelledby="comments-heading">
        <h3 id="comments-heading">Comments</h3>
        <QueryState query={comments}>{(page) => <CommentList page={page} />}</QueryState>
        {!props.archived && (
          <Form mutation={create} submitLabel="Add comment" resetOnSuccess>
            <TextAreaField label="Comment" name="body" rows={3} />
          </Form>
        )}
      </section>
    </CommentsContext>
  )
}

function CommentList({ page }: { page: CommentPage }) {
  const { teamId, projectId, ticketId } = useCommentsContext()
  const queryClient = useQueryClient()
  const [loadingMore, setLoadingMore] = useState(false)

  const showMore = async () => {
    if (page.next_id == null) return
    setLoadingMore(true)
    try {
      const next = await loadMoreComments(teamId, projectId, ticketId, page.comments[page.comments.length - 1].id)
      queryClient.setQueryData<CommentPage>(commentsKey(teamId, projectId, ticketId), (current) =>
        current && { comments: [...current.comments, ...next.comments], next_id: next.next_id },
      )
    } finally {
      setLoadingMore(false)
    }
  }

  if (page.comments.length === 0) return <p className="muted">No comments yet.</p>

  return (
    <>
      <ul className="comment-list">
        {page.comments.map((comment) => (
          <CommentItem key={comment.id} comment={comment} />
        ))}
      </ul>
      {page.next_id != null && (
        <button type="button" className="secondary" disabled={loadingMore} onClick={showMore}>
          Show more comments
        </button>
      )}
    </>
  )
}

function CommentItem({ comment }: { comment: Comment }) {
  const { archived } = useCommentsContext()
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
        <EditComment comment={comment} onDone={() => setEditing(false)} />
      ) : (
        <>
          <p className="comment-body">{comment.body}</p>
          {mine && !archived && <CommentActions comment={comment} onEdit={() => setEditing(true)} />}
        </>
      )}
    </li>
  )
}

function EditComment({ comment, onDone }: { comment: Comment; onDone: () => void }) {
  const { teamId, projectId, ticketId } = useCommentsContext()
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

function CommentActions({ comment, onEdit }: { comment: Comment; onEdit: () => void }) {
  const { teamId, projectId, ticketId } = useCommentsContext()
  const remove = useCommentMutation(teamId, projectId, ticketId, (path) => api('DELETE', `${path}/${comment.id}`))

  return (
    <div className="actions">
      {remove.error && <ErrorMessage error={remove.error} />}
      <button type="button" className="secondary" onClick={onEdit}>
        Edit
      </button>
      <button
        type="button"
        className="secondary"
        disabled={remove.isPending}
        onClick={() => confirmRemoval("Delete this comment? This can't be undone.") && remove.mutate(undefined)}
      >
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
