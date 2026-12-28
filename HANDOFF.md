# Handoff

Written December 27, 2026. If this file and the code disagree, trust the code.

## Where things stand

Phase 1 is done through dragging tickets:

- Ticket `position`, backfill, and indexes
- Move API: `PATCH` with `column_id` and `before_id`
- Board drag and drop with an optimistic update
- README roadmap and status
- `AGENTS.md`

`bin/ci` passed on this tree. The user does not care about Firefox or local system tests. `AGENTS.md` says to spend minimal tokens on testing unless they ask.

The user wants work pushed straight to `main`, without pull requests. Standing request: consider performance and scaling, keep code clean and reusable, and report tradeoffs.

## Next: customize a board's columns

This is the next unticked README item. What to know before starting:

- Columns are already rows with a `name` and `position`. New projects get To Do, In Progress, and Done.
- Nothing edits columns yet. There is no columns controller. `ProjectsController#show` returns `{ id, name }` in position order.
- `Column` does not include `BroadcastsTeamChanges`. Ticket live updates name the project, so a column change should do the same or the board query needs to refetch with the ticket list.
- Tickets belong to a column. Decide what happens to tickets when a column is deleted, and keep at least one column on the board.
- Reordering columns should follow the ticket rule: change as few rows as possible, and do not fire one live update per rewritten row.
- Archived projects are read-only.
- Start in `app/models/column.rb`, `app/models/project.rb`, `app/controllers/api/teams/projects_controller.rb`, `app/frontend/pages/ProjectPage.tsx`, and `app/frontend/lib/projects.ts`.

After that: comments, then search and filters.

## Ticket order

- Tickets have a `bigint` `position` with gaps of `1_048_576`. Boards list by `column_id`, `position`, `id`.
- A drag sends `column_id` and `before_id` (`null` means the end of the column). Changing column in the edit dialog still appends.
- A move usually writes one ticket. If a gap is used up, that column is spread out with `update_columns`, then the moved ticket saves once.
- Moves lock the project so two drops cannot take the same position.
- Keep the column field in the edit dialog. It is the keyboard path.

## Known limits

- A board loads all of its tickets at once. Projects with thousands of finished tickets will need paging or a way to hide old ones.
- If two people edit the same field of a ticket, the last save wins.
- Sending real email hasn't been tested, and no provider is recorded in the repository.
- Live updates in production use Solid Cable, which hasn't been tested. Development uses the in-process adapter.

## Local data

- Sign in with `test@test.com` / `test`. That password is shorter than the usual 10-character minimum.
- That account owns **Testing Team**, with sample projects and tickets, and is also a member of **Test 1**.
- Alex, Sam, and Jordan (`alex@test.com`, `sam@test.com`, `jordan@test.com`) use the same password.

## Working on this machine

- Edit files in `C:\workspace\projectOrganizer`. Ruby, Node, and PostgreSQL run in WSL, where the folder is `/mnt/c/workspace/projectOrganizer`. Do not use `~/projectOrganizer`.
- WSL commands need this setup first:

  ```sh
  source /usr/share/rvm/scripts/rvm && rvm use ruby-3.4.13
  source ~/.nvm/nvm.sh && nvm use
  ```

- PowerShell mangles double quotes inside `wsl -e bash -lc '...'`. For anything complicated, put a script in the gitignored `tmp/` folder and run that.
- `bin/dev` was started on ports 3000 and 3036. The development database is migrated.
- `/tmp/ci` in WSL is a scratch clone from debugging CI and can be deleted.
- `gh` isn't installed. The repository is public, so CI results are readable without signing in: `https://api.github.com/repos/pratikbassi/projectOrganizer/commits/<sha>/check-runs`. Logs do need a sign-in.
