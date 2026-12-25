import type { ReactNode } from 'react'

/** A small centered page, used for signing in and similar steps. */
export function Card({ title, children }: { title: string; children: ReactNode }) {
  return (
    <main className="card">
      <p className="brand">Project Organizer</p>
      <h1>{title}</h1>
      {children}
    </main>
  )
}
