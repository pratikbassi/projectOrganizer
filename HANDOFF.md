# Handoff

Last updated: December 25, 2026

## Where things stand

The Rails + React skeleton is set up at `C:\workspace\projectOrganizer` (`/mnt/c/workspace/projectOrganizer` in WSL). Phase 1, step 1 (accounts and teams) is on `main`. Work goes straight to `main`, without pull requests.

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

## Phase 1 steps

1. Accounts and teams: email sign-up, sign-in, password reset, email invitations, roles, live updates. **Done.**
2. Projects: create, edit and archive.
3. Board and tickets.
4. Drag and drop.
5. Custom columns.
6. Comments.
7. Search and filters.

## Not verified

- **Sending real email.** No provider has been chosen. The settings are in `README.md`.
- **Live updates in production.** They use Solid Cable there, and an in-process adapter in development and tests.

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
| Accounts are created only after an email address is confirmed | Nobody can register someone else's address | Sign-up takes two steps |
| Live updates say what changed, and the browser refetches it | Small messages, and permissions are checked in one place | One extra request per open page for each change |
| Test fixtures load in a fixed order | Tests run without a PostgreSQL superuser | New fixture tables must be added to `test/test_helper.rb` |
| System tests use Firefox | Capybara 3.40 can't reset sessions in Chrome 159 | Chrome isn't tested automatically |

## Changes to the WSL environment

- Ruby 3.4.13 installed through RVM, and Node 24 through nvm. Defaults are unchanged.
- Rails 8.1.4.1 also installed under Ruby 3.4.7.
- `foreman` installed under Ruby 3.4.13. `bin/dev` uses it to run both servers.

## Next

Start step 2, projects. New team data should include `BroadcastsTeamChanges` to update live, and new team controllers should inherit from `Api::Teams::BaseController`, which hides other teams' data.
