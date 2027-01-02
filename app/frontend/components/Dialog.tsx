import { useEffect, useId, useRef, type ReactNode } from 'react'

type Props = { title: string; onClose: () => void; className?: string; children: (close: () => void) => ReactNode }

/**
 * A modal that's open for as long as it's rendered. Its contents should call `close` rather
 * than unmount it, so that the browser returns focus to whatever opened it.
 */
export function Dialog({ title, onClose, className, children }: Props) {
  const ref = useRef<HTMLDialogElement>(null)
  const titleId = useId()
  const backdropPointer = useRef(false)
  const close = () => ref.current?.close()

  useEffect(() => {
    if (!ref.current?.open) ref.current?.showModal()
  }, [])

  return (
    <dialog
      ref={ref}
      className={className}
      aria-labelledby={titleId}
      onClose={onClose}
      onPointerDown={(event) => {
        backdropPointer.current = event.target === event.currentTarget
      }}
      onClick={(event) => {
        if (backdropPointer.current && event.target === event.currentTarget) close()
      }}
    >
      <h2 id={titleId}>{title}</h2>
      <div className="dialog-body">{children(close)}</div>
      {/* Last, so that the first field gets focus when the dialog opens. */}
      <button type="button" className="close" aria-label="Close" onClick={close}>
        ×
      </button>
    </dialog>
  )
}
