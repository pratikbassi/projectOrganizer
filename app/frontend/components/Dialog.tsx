import { useEffect, useId, useRef, type ReactNode } from 'react'

type Props = { title: string; onClose: () => void; children: (close: () => void) => ReactNode }

/**
 * A modal that's open for as long as it's rendered. Its contents should call `close` rather
 * than unmount it, so that the browser returns focus to whatever opened it.
 */
export function Dialog({ title, onClose, children }: Props) {
  const ref = useRef<HTMLDialogElement>(null)
  const titleId = useId()
  const close = () => ref.current?.close()

  useEffect(() => {
    if (!ref.current?.open) ref.current?.showModal()
  }, [])

  return (
    <dialog ref={ref} aria-labelledby={titleId} onClose={onClose}>
      <h2 id={titleId}>{title}</h2>
      {children(close)}
      {/* Last, so that the first field gets focus when the dialog opens. */}
      <button type="button" className="secondary close" onClick={close}>
        Close
      </button>
    </dialog>
  )
}
