# Handoff (temporary)

**Next agent: read this, then delete it and include the deletion in your first commit.** Move anything worth keeping into `README.md`. If this file and the code disagree, trust the code.

Written December 25, 2026, just after commit `4da2f37`.

## Where things stand

- Phase 1 is done through projects, boards and tickets. All five CI jobs passed on `4da2f37`.
- The user wants work pushed straight to `main`, without pull requests.
- The user's standing request: consider performance and scaling, keep code clean and reusable, and report tradeoffs.

## Next: drag tickets between columns and reorder them

This is the next unticked item in the README roadmap. What to know before starting:

- **Tickets have no saved position.** Boards list them by `id`. This feature needs a position column, a backfill for existing tickets, and probably an index to replace `[project_id, id]`.
- **Moving between columns already works** through `PATCH /api/teams/:team_id/projects/:project_id/tickets/:id` with `column_id`. Keep the column field in the edit dialog, since it works by keyboard.
- **Changing one ticket should not rewrite the whole column.** Each changed ticket saved through the model also sends its own live update, so renumbering a column would make every open copy of that board refetch repeatedly.
- **Start in** `app/frontend/pages/ProjectPage.tsx` (board and memoized ticket cards), `app/frontend/lib/projects.ts` (queries and mutations), `app/models/ticket.rb` and `app/controllers/api/teams/tickets_controller.rb`.
- **Mutations wait for a refetch** before the screen changes. Dragging will probably need an optimistic update.

After that: custom columns, comments, then search and filters. Columns are already database rows with a `position`, but nothing edits them yet, and column changes don't send live updates.

## Known limits

- A board loads all of its tickets at once. Projects with thousands of finished tickets will need paging or a way to hide old ones.
- If two people edit the same field of a ticket, the last save wins.
- Sending real email hasn't been tested, and no provider is recorded in the repository.
- Live updates in production use Solid Cable, which hasn't been tested. Development uses the in-process adapter.

## Working on this machine

- Edit files in `C:\workspace\projectOrganizer`. Ruby, Node and PostgreSQL run in WSL, where the folder is `/mnt/c/workspace/projectOrganizer`. There is another copy at `~/projectOrganizer` in WSL. An earlier handoff called it out of date, so don't use it.
- WSL commands need this setup first (Node's default there is 25, not 24):

  ```sh
  source /usr/share/rvm/scripts/rvm && rvm use ruby-3.4.13
  source ~/.nvm/nvm.sh && nvm use
  ```

- PowerShell mangles double quotes inside `wsl -e bash -lc '...'`. For anything complicated, put a script in the gitignored `tmp/` folder and run that.
- The user's `bin/dev` was running on ports 3000 and 3036. The development database is migrated.
- **Browser tests:** `libasound2t64` isn't installed, and installing it needs the user's sudo password. Until then, this works while `/tmp/alsa` exists:

  ```sh
  LD_LIBRARY_PATH=/tmp/alsa/usr/lib/x86_64-linux-gnu bin/rails test:system
  ```

- `/tmp/ci` in WSL is a scratch clone from debugging CI and can be deleted.
- `gh` isn't installed. The repository is public, so CI results are readable without signing in: `https://api.github.com/repos/pratikbassi/projectOrganizer/commits/<sha>/check-runs`. Logs do need a sign-in.
