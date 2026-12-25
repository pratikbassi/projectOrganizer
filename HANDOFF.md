# Handoff

Last updated: December 24, 2026

## Where things stand

The Rails + React skeleton is set up at `C:\workspace\projectOrganizer` (`/mnt/c/workspace/projectOrganizer` in WSL). No Phase 1 features have been started. The root page is a placeholder that shows a "Project Organizer" heading.

The skeleton is the first commit on `main`.

An older copy may still exist in WSL at `~/projectOrganizer`. It is out of date, so work from this folder.

## Pick up here

The PostgreSQL role and databases are set up. To start the app:

```sh
cd /mnt/c/workspace/projectOrganizer
rvm use ruby-3.4.13
nvm use
bin/dev
```

Then open http://localhost:3000. Your WSL defaults are still Ruby 3.4.7 and Node 25, so select the versions in each new shell.

## Verified

- `bin/ci` passed: setup, Ruby lint, TypeScript, gem audit, Brakeman, the one Rails test, and seeds.
- The production Vite build succeeded.
- `bin/dev` serves Rails on port 3000, and the heading renders in Chrome.
- Frontend hot reload works from `/mnt/c`. `bin/dev` turns on polling there, because file change events don't arrive.

## Not verified

- **The GitHub Actions workflow.** Check its first run on GitHub. Node setup and a typecheck job were added to the Rails default.

## Decisions

| Decision | Reason | Tradeoff |
| -------- | ------ | -------- |
| One Rails app serving React through Vite | One repo and one origin, no CORS | Frontend and backend deploy together |
| Project lives on the Windows drive | Keeps it in the main workspace folder | Slower from WSL: a one-test run takes about 7s, against 0.6s on the WSL filesystem |
| TypeScript | Catches errors as the frontend grows | Slightly more setup |
| Ruby 3.4.13 | 3.4.7 has a critical vulnerability (CVE-2026-132825) | Differs from the WSL default |
| Node 24 LTS | Node 25 is not an LTS release | Differs from the WSL default |
| Removed `image_processing` | Unused, and the version Rails selected has critical advisories | Needed again if image resizing is added |
| Skipped Hotwire, Jbuilder, Action Mailbox, Action Text, Docker, and Kamal | Not needed yet | Deployment is still undecided |

## Changes to the WSL environment

- Ruby 3.4.13 installed through RVM, and Node 24 through nvm. Defaults are unchanged.
- Rails 8.1.4.1 also installed under Ruby 3.4.7.
- `foreman` installed under Ruby 3.4.13. `bin/dev` uses it to run both servers.

## After that

Start Phase 1 from the roadmap in `README.md`. Teams and projects are a sensible first step, because every project belongs to a team and boards and tickets build on both.
