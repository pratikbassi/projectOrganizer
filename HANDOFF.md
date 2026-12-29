# Handoff

Written December 29, 2026. If this file and the code disagree, trust the code.

## Where things stand

Phase 2 is done. Several teams can share a project, own tickets, link work, and see progress together.

The last `main` commit is:

- `724d427` Share projects across teams with ticket ownership, links, and progress

The user does not care about Firefox or local system tests. `AGENTS.md` says to spend minimal tokens on testing unless they ask, keep code DRY, and keep it simple.

The user wants work pushed straight to `main`, without pull requests. Standing request: consider performance and scaling, keep code clean and reusable, and report tradeoffs.

## Next: Phase 3, overlap detection

- Flag tickets from different teams that look similar or affect the same area
- Notify the teams involved
- Let teams link, merge, or dismiss a flagged overlap
- Review all open overlaps in one place

Overlaps are suggestions. People always decide what to do about them. Ticket links from Phase 2 are the place to record a confirmed relationship.

## What Phase 2 added

- A person can create another team from the top bar. Home lists teams when there is more than one.
- `projects.team_id` is still the owning team. `project_teams` lists every team on the project, including the owner, with `editor` or `viewer` access.
- Team pages list owned and shared projects. Board APIs live under `/api/projects/:project_id`. `Api::Projects::BaseController` loads a project through `Project.accessible_to`. Other projects return "not found".
- Project and share JSON come from `Api::ProjectJson`.
- Owning-team members manage sharing, archive, and project settings. Editors can change tickets, comments, columns, and links. Viewers can read.
- Tickets have a required `team_id`. The assignee must belong to that team. A new ticket defaults to a team the current user belongs to. Cards show the team when a project is shared.
- Tickets can be blocked by or related to another ticket the user can see, including on another project. A linked ticket on a project the viewer cannot open is returned as `null`.
- `/progress` shows column counts and ticket counts by team for projects the user can open.
- Live updates still use `TeamChannel`. The signed-in layout subscribes to every team the user belongs to. Project, ticket, comment, column, and link changes go to every team on the project. Project changes include `project_id`.
- Board search uses `pg_trgm` indexes on ticket title and description. The ticket list builds the filtered query once and reuses it for every column.
- Frontend project types, queries, and mutations live in `projectTypes.ts`, `projectQueries.ts`, and `projectMutations.ts`. `projects.ts` re-exports them.
- Ticket, comment, and column controller tests live under `test/controllers/api/projects`.

## Board behavior to keep

- Tickets and columns use gapped `bigint` positions. A drag or reorder sends `before_id` (`null` means the end).
- Each column loads a page of tickets. **Show more** loads the next page. Search and filters run on the server, including descriptions.
- The ticket list leaves descriptions out. Opening a ticket loads the description and a page of comments.
- Tickets keep `comments_count`. A comment change refreshes that ticket's comments and patches the card count. It must not treat a ticket details cache entry as a ticket page.
- Only a comment's author can edit or delete it.
- A column must be empty before it can be deleted, and a board always keeps at least one column.
- Archived projects are read-only until restored.
- Moves lock the project so two drops cannot take the same position.
- The column field in the ticket dialog, and Move left / Move right in **Edit columns**, are the keyboard paths.

## Known limits

- A board loads a page of tickets per column. Very large boards still need a tighter page size or a way to hide old work.
- If two people edit the same field of a ticket, the last save wins.
- Sending real email hasn't been tested, and no provider is recorded in the repository.
- Live updates in production use Solid Cable, which hasn't been tested. Development uses the in-process adapter.
- Sharing looks up another team by exact name, or by id when the current user already belongs to it. There is no team directory. Team names are not unique.
- Removing a team from a project moves that team's tickets to the owning team.
- Progress, participants, and team project lists are unbounded.
- Each signed-in page opens one live subscription per team the user belongs to.

## Local data

- Sign in with `test@test.com` / `test`. That password is shorter than the usual 10-character minimum.
- That account owns **Testing Team**, and is also a member of **Test 1**.
- Alex, Sam, and Jordan (`alex@test.com`, `sam@test.com`, `jordan@test.com`) use the same password. They belong to Testing Team only.
- Pat (`pat@test.com` / `password-12`) belongs to Test 1 only.
- Website is shared with **Test 1**. **Phase 2 shared ticket** is owned by Test 1 and blocked by **Rewrite the homepage hero**. That hero ticket is also related to **Export board CSV** on Internal tools, which Test 1 cannot open.
- Load-test rows are on every project the test account can open: about 900 tickets on each active project, about 360 on Retired campaign, plus comments and links. Titles look like `Website load To Do 1 homepage`.
- A few archived **Live board …** projects remain from browser checks.

## Working on this machine

- Edit files in `C:\workspace\projectOrganizer`. Ruby, Node, and PostgreSQL run in WSL, where the folder is `/mnt/c/workspace/projectOrganizer`. Do not use `~/projectOrganizer`.
- Start the app with `./start-dev.sh`. It selects the Ruby and Node versions, then runs `bin/dev` on ports 3000 and 3036.
- If RVM or nvm must be selected by hand:

  ```sh
  source /usr/share/rvm/scripts/rvm && rvm use ruby-3.4.13
  source ~/.nvm/nvm.sh && nvm use
  ```

- PowerShell mangles double quotes inside `wsl -e bash -lc '...'`. For anything complicated, put a script in the gitignored `tmp/` folder and run that.
- The development database is migrated.
- `/tmp/ci` in WSL is a scratch clone from debugging CI and can be deleted.
- `gh` isn't installed. The repository is public, so CI results are readable without signing in: `https://api.github.com/repos/pratikbassi/projectOrganizer/commits/<sha>/check-runs`. Logs do need a sign-in.
