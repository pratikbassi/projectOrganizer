# Handoff

Written December 27, 2026. If this file and the code disagree, trust the code.

## Where things stand

Phase 1 is done through customizing a board's columns.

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
- README roadmap and status

The user does not care about Firefox or local system tests. `AGENTS.md` says to spend minimal tokens on testing unless they ask.

The user wants work pushed straight to `main`, without pull requests. Standing request: consider performance and scaling, keep code clean and reusable, and report tradeoffs.

## Next: comment on tickets

This is the next unticked README item. After that: search and filters.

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
