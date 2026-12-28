# Handoff

Written December 28, 2026. If this file and the code disagree, trust the code.

## Where things stand

Phase 1 is done.

Ticket dragging:

- Ticket `position`, backfill, and indexes
- Move API: `PATCH` with `column_id` and `before_id`
- Board drag and drop with an optimistic update

Column customization:

- Column `position` is a `bigint` with the same gaps as tickets
- Columns API: create, rename, reorder with `before_id`, and delete
- **Edit columns** on the board: add, rename, move left or right, delete
- A column must be empty before it can be deleted, and a board always keeps at least one column
- Column changes broadcast `{ changed: "projects", project_id }` so open boards refetch

Comments:

- Comments belong to a ticket and an author
- Comments API: list, create, edit, and delete
- Only the author can edit or delete a comment
- Tickets keep `comments_count`, so the board can show a count without loading comments
- Opening a ticket loads its comments
- Opening a ticket loads a page of comments
- A comment change broadcasts `{ changed: "comments", project_id, ticket_id }` so open pages refresh that thread and the card count

Search and filters:

- The board can search ticket titles and descriptions, and filter by assignee, priority, and due date
- Matching runs on the server
- Each column loads a page of tickets, with **Show more** for the rest
- Column delete uses `ticket_count` from the project

The user does not care about Firefox or local system tests. `AGENTS.md` says to spend minimal tokens on testing unless they ask.

The user wants work pushed straight to `main`, without pull requests. Standing request: consider performance and scaling, keep code clean and reusable, and report tradeoffs.

## Next: Phase 2, multi-team projects

Phase 1 is complete. The README's next work is Phase 2:

- Support multiple teams, with people able to belong to more than one
- Share a project across teams
- Show which team owns each ticket
- Mark tickets as blocked by or related to another team's work
- See progress across teams in one view
- Control who can view and edit each project

## Ticket order

- Tickets have a `bigint` `position` with gaps of `1_048_576`. Boards list by `column_id`, `position`, `id`.
- A drag sends `column_id` and `before_id` (`null` means the end of the column). Changing column in the edit dialog still appends.
- A move usually writes one ticket. If a gap is used up, that column is spread out with `update_columns`, then the moved ticket saves once.
- Moves lock the project so two drops cannot take the same position.
- Keep the column field in the edit dialog. It is the keyboard path.

## Column order

- Columns use the same gapped `bigint` positions. Boards list them by `position`, `id`.
- A reorder sends `before_id` (`null` means the end of the board). A new column is added at the end.
- A move usually writes one column. If a gap is used up, the board's columns are spread out with `update_columns`, then the moved column saves once.
- Moves lock the project so two reorders cannot take the same position.
- Move left and Move right in **Edit columns** are the keyboard path.

## Known limits

- A board loads a page of tickets per column. Very large boards still need a tighter page size or a way to hide old work.
- Search includes descriptions. The board list still leaves descriptions out.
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
