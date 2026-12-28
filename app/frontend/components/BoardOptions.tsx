import { priorities } from '@/lib/projects'

export function PriorityOptions() {
  return Object.entries(priorities).map(([value, label]) => (
    <option key={value} value={value}>
      {label}
    </option>
  ))
}

export function MemberOptions({ members }: { members: { user_id: number; name: string }[] }) {
  return members.map((member) => (
    <option key={member.user_id} value={member.user_id}>
      {member.name}
    </option>
  ))
}

export function TeamOptions({ teams }: { teams: { id: number; name: string }[] }) {
  return teams.map((team) => (
    <option key={team.id} value={team.id}>
      {team.name}
    </option>
  ))
}
