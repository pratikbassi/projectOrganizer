import { Field, SelectField } from '@/components/Form'
import { useSession } from '@/lib/session'

/** Team name, plus an organization picker when the person belongs to more than one. */
export function CreateTeamFields() {
  const { data: session } = useSession()
  const organizations = [
    ...new Map((session?.teams ?? []).map((team) => [team.organization_id, team.organization_name])).entries(),
  ]

  return (
    <>
      <Field label="Team name" name="name" autoComplete="off" />
      {organizations.length > 1 && (
        <SelectField label="Organization" name="organization_id" defaultValue={String(organizations[0][0])}>
          {organizations.map(([id, name]) => (
            <option key={id} value={id}>
              {name}
            </option>
          ))}
        </SelectField>
      )}
    </>
  )
}
