# Handoff

Written December 29, 2026. If this file and the code disagree, trust the code.

## Where things stand

Phase 3 is done. Teams can share a project, see progress together, and review overlapping tickets in one place.

The last `main` commit before this work is:
- `3d5795a` Bring the handoff and README up to date with Phase 2.

The user does not care about Firefox or local system tests. `AGENTS.md` says to spend minimal tokens on testing unless they ask, keep code DRY, and keep it simple.

The user wants work pushed straight to `main`, without pull requests. Standing request: consider performance and scaling, keep code clean and reusable, and report tradeoffs.

## What Phase 3 added

- Overlaps are suggestions. People link, merge, or dismiss them. A confirmed relationship is stored as a related ticket link.
- Detection compares ticket titles on the same project with `pg_trgm` similarity of at least 0.45. Only tickets owned by different teams are compared. Tickets that are already linked, or already paired, are skipped.
- Each ticket keeps at most five open overlaps, so one noisy title cannot flood the list.
- Detection runs when a ticket is created or its title or team changes. Scanning every ticket is `OverlapDetector.scan_all`.
- `/overlaps` lists open overlaps the user can see, strongest first, 40 at a time. The top bar shows the open count. Editors on an active project can link, merge, or dismiss. Viewers can read.
- Linking marks the overlap linked and creates a related ticket link if needed. Dismissing keeps the pair so it is not flagged again. Merging keeps one ticket, appends the other's title and description, moves comments and links, and deletes the other ticket.
- Overlap changes broadcast `{ changed: "overlaps" }` to every team on the project. Ticket and project changes also refresh the overlaps list.
- Removing a team from a project moves that team's tickets to the owner and closes overlaps that are no longer between different teams.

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

- Overlap detection looks at titles on one project. Similar work on two projects is not flagged, even when both teams can open both projects.
- A board loads a page of tickets per column. Very large boards still need a tighter page size or a way to hide old work.
- If two people edit the same field of a ticket, the last save wins.
- Sending real email hasn't been tested, and no provider is recorded in the repository.
- Live updates in production use Solid Cable, which hasn't been tested. Development uses the in-process adapter.
- Sharing looks up another team by exact name, or by id when the current user already belongs to it. There is no team directory. Team names are not unique.
- Removing a team from a project moves that team's tickets to the owning team.
- Progress, participants, team project lists, and overlap scans of every ticket are unbounded.
- Each signed-in page opens one live subscription per team the user belongs to.
- Load-test titles such as `Website load To Do 1 homepage` look similar across teams. A full scan flags many of them. Those load-test overlaps were removed from the local database after the scan. Editing a load-test ticket can flag it again.

## Local data

- Sign in with `test@test.com` / `test`. That password is shorter than the usual 10-character minimum.
- That account owns **Testing Team**, and is also a member of **Test 1**.
- Alex, Sam, and Jordan (`alex@test.com`, `sam@test.com`, `jordan@test.com`) use the same password. They belong to Testing Team only.
- Pat (`pat@test.com` / `password-12`) belongs to Test 1 only.
- Website is shared with **Test 1**. **Phase 2 shared ticket** is owned by Test 1 and blocked by **Rewrite the homepage hero**. That hero ticket is also related to **Export board CSV** on Internal tools, which Test 1 cannot open.
- **Phase 3 review overlap example** is on Website for both Testing Team and Test 1, and is listed on Overlaps.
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
