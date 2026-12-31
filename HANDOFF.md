# Handoff

Written December 31, 2026. If this file and the code disagree, trust the code.

## Where things stand

Phase 3 is done, and a review pass fixed merge, paging, scan, and privacy problems. Teams belong to organizations. Overlaps are found only between teams in the same organization, and a project can be shared only inside that organization. Similarity is behind a swappable checker. The first checker uses TF-IDF cosine similarity.

The user does not care about Firefox or local system tests. `AGENTS.md` says to spend minimal tokens on testing unless they ask, keep code DRY, and keep it simple.

The user wants work pushed straight to `main`, without pull requests. Standing request: consider performance and scaling, keep code clean and reusable, and report tradeoffs.

## Organizations

- Every team belongs to exactly one organization. People belong to the organizations of their teams, and can be in more than one.
- Sign-up asks for an organization name and creates a new organization. Nobody joins an existing organization by typing its name.
- A new team joins the creator's organization. Someone with teams in several organizations picks one. Someone with no team gets a new organization named after the team.
- Existing teams were placed in "Default organization".
- Sharing looks up a team by exact name, or by id when the current user already belongs to it, and only inside the project's organization. A miss always says the team could not be shared with.
- There is no organization screen, and teams cannot be moved between organizations in the app.

## What Phase 3 does

- Overlaps are suggestions. People link, merge, or dismiss them. A confirmed relationship is stored as a related ticket link.
- Similarity is behind `OverlapSimilarity.current`. The first checker is `TfIdfOverlapSimilarity`. A later checker only needs to implement `matches` and be selected there.
- The TF-IDF checker compares titles first. If title cosine is at least 0.20, it compares descriptions plus comments and flags the pair when content cosine is at least 0.35. Word weights come from the ticket's organization and are cached for an hour.
- Detection compares tickets owned by different teams in the same organization, across active projects, including tickets on projects the other team cannot open. It keeps titles that share a word, compares the 200 closest, and always includes tickets already in an open overlap with the scanned ticket. Tickets that are already linked, or already paired, are skipped.
- Each ticket keeps at most five open overlaps, so one noisy ticket cannot flood the list. Different-project matches rank ahead of same-project matches when scores tie.
- Detection runs in `OverlapScanJob` when a ticket is created or its title, description, team, or comments change. Scanning every active ticket is `OverlapDetector.scan_all`, which still runs immediately.
- `/overlaps` lists open overlaps when the user can open at least one of the two projects and the overlap is in one of their organizations, strongest first, 40 at a time. **Show more** continues from the last score and id. `/overlaps/count` feeds the top bar. If the user cannot open a ticket's project, the API returns that ticket as `null` and still names the responsible team. Dismiss requires edit access on a visible active project. Link and merge require access to both tickets. Viewers can read. An archived project on either side blocks link and merge.
- Linking marks the overlap linked and creates a related ticket link if needed. Dismissing keeps the pair so it is not flagged again. Merging locks both projects and tickets, keeps one ticket, appends the other's title and description, moves comments and links, and deletes the other ticket. A merge that would pass 10,000 characters is refused.
- Overlap changes broadcast `{ changed: "overlaps" }` to teams on both projects. Deleting a ticket does the same for its open overlaps. Project changes also refresh the overlaps list.
- Removing a team from a project moves that team's tickets to the owner and closes overlaps that are no longer between different teams.

## Board behavior to keep

- Tickets and columns use gapped `bigint` positions. A drag or reorder sends `before_id` (`null` means the end).
- Each column loads a page of tickets. **Show more** loads the next page. Search and filters run on the server, including descriptions. A filtered column heading uses the server's match count for that column.
- The ticket list leaves descriptions out. Opening a ticket loads the description and a page of comments.
- Tickets keep `comments_count`. A comment change refreshes that ticket's comments and patches the card count. It must not treat a ticket details cache entry as a ticket page.
- Only a comment's author can edit or delete it.
- A column must be empty before it can be deleted, and a board always keeps at least one column.
- Archived projects are read-only until restored.
- Moves lock the project so two drops cannot take the same position.
- The column field in the ticket dialog, and Move left / Move right in **Edit columns**, are the keyboard paths.

## Known limits

- When more than 200 titles share a word, the least similar titles are not compared. Word weights can be up to an hour old.
- Tickets with no description and no comments are not flagged by the TF-IDF checker, because contents cannot confirm the match.
- Only `a–z` and `0–9` count as words, so titles in other alphabets are not flagged.
- A board loads a page of tickets per column. Very large boards still need a tighter page size or a way to hide old work.
- If two people edit the same field of a ticket, the last save wins.
- Sending real email hasn't been tested, and no provider is recorded in the repository.
- Live updates in production use Solid Cable, which hasn't been tested. Development uses the in-process adapter. Development jobs use the async adapter.
- Team names are not unique. Sharing still needs an exact name, and fails when more than one team in the organization has that name.
- Removing a team from a project moves that team's tickets to the owning team.
- Progress, participants, and team project lists are unbounded.
- Each signed-in page opens one live subscription per team the user belongs to.
- Dismissing an overlap is permanent for everyone who can see it, and there is no undo.
- Load-test titles and descriptions look similar across teams. A full scan can flag many of them. Editing a load-test ticket can flag it again.

## Local data

- Sign in with `test@test.com` / `test`. That password is shorter than the usual 10-character minimum.
- That account owns **Testing Team**, and is also a member of **Test 1**. Both teams are in **Default organization**.
- Alex, Sam, and Jordan (`alex@test.com`, `sam@test.com`, `jordan@test.com`) use the same password. They belong to Testing Team only.
- Pat (`pat@test.com` / `password-12`) belongs to Test 1 only.
- Website is shared with **Test 1**. **Phase 2 shared ticket** is owned by Test 1 and blocked by **Rewrite the homepage hero**. That hero ticket is also related to **Export board CSV** on Internal tools, which Test 1 cannot open.
- **Phase 3 review overlap example** is on Website for both Testing Team and Test 1, and is listed on Overlaps.
- A full TF-IDF rescan of active tickets is slower than a normal request. Until that scan finishes, Overlaps may show only the example pair.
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
