# Project Organizer

A simple, Jira-style web application for planning and tracking work on a kanban board.

Teams can plan and track work on a kanban board, share a project with other teams, see progress together, and review overlapping work before it becomes duplicated effort.

## Goals

- **Simple first.** A new user should understand the board without training.
- **Clear at a glance.** Anyone can see what is being worked on, by whom, and what is next.
- **Fast as it grows.** Boards should stay responsive as projects and tickets accumulate.
- **Ready for more teams.** Every project belongs to a team from day one, so multi-team support extends the product rather than reworking it.

## Tech Stack

| Layer        | Technology                                  |
| ------------ | ------------------------------------------- |
| Frontend     | React and TypeScript, built with Vite       |
| Backend      | Ruby on Rails, serving a JSON API           |
| Database     | PostgreSQL                                  |
| Live updates | Action Cable (WebSockets)                   |

## Core Concepts

| Concept | Description                                                         |
| ------- | ------------------------------------------------------------------- |
| Organization | The boundary around a set of teams. Overlaps are found only inside one organization, and a project can be shared only with teams in the owning team's organization |
| Team    | A group of people who work together and own projects. Every team belongs to one organization |
| Owner   | A team member who can also invite people, remove them, and change roles |
| Project | A body of work owned by a team, with its own board. It can be shared with other teams in the same organization. Archiving makes it read-only until it's restored |
| Board   | The kanban view of a project's tickets                              |
| Column  | A stage of work, such as To Do, In Progress, or Done                |
| Ticket  | A single piece of work that moves across the board. On a shared project, each ticket belongs to one of the teams on that project |

## Roadmap

### Phase 1: Single-Team Projects

The initial release. One team can plan and track its work from start to finish.

- [x] Sign up by email, sign in, and reset a forgotten password
- [x] Belong to a team, with owner and member roles
- [x] Invite people to a team by email
- [x] See teammates' changes live, without reloading (every feature below will do this too)
- [x] Create, edit, and archive projects
- [x] View each project as a kanban board
- [x] Create, edit, and delete tickets
- [x] Give tickets a title, description, assignee, priority, and due date
- [x] Drag tickets between columns and reorder them within a column
- [x] Customize a board's columns
- [x] Comment on tickets
- [x] Search and filter tickets

### Phase 2: Multi-Team Projects

Several teams can work toward a shared outcome.

- [x] Support multiple teams, with people able to belong to more than one
- [x] Share a project across teams
- [x] Show which team owns each ticket
- [x] Mark tickets as blocked by or related to another team's work
- [x] See progress across teams in one view
- [x] Control who can view and edit each project

### Phase 3: Overlap Detection

Teams find out early when they may be doing the same or conflicting work.

- [x] Flag tickets from different teams that look similar or affect the same area
- [x] Notify the teams involved
- [x] Let teams link, merge, or dismiss a flagged overlap
- [x] Review all open overlaps in one place

Overlaps are suggestions. People always decide what to do about them.

## Out of Scope for Phase 1

These are left out deliberately to keep the first release small:

- Overlap detection
- Sprints, story points, and burndown charts
- Time tracking
- Custom workflows and automation rules
- Third-party integrations
- Native mobile apps

## Getting Started

You need Ruby, Node, and PostgreSQL. The Ruby and Node versions are in `.ruby-version` and `.nvmrc`. With RVM and nvm, select them in each new terminal:

```sh
rvm use ruby-3.4.13
nvm use
```

Create a PostgreSQL role for your user (first time only):

```sh
sudo -u postgres createuser --createdb "$USER"
```

Install dependencies, prepare the database, and start the app:

```sh
bin/setup
```

After the first run, start the app with `bin/dev`. On this WSL checkout, `./start-dev.sh` selects the Ruby and Node versions and then runs `bin/dev`. Restart it whenever gems are added or updated.

### Create your first account

1. Open http://localhost:3000 and choose **Create an account**.
2. Enter your email address. In development, emails aren't delivered, so open http://localhost:3000/letter_opener to read them.
3. Follow the link in the email to choose your name, organization name, team name, and password.

You're the owner of the new team, so you can invite other people from its page. Their invitations show up in the same inbox. **Create team** in the top bar adds another team. If you belong to more than one team, Home lists them.

### Create your first project

1. On the team page, name the project and choose **Create project**. Any team member can do this.
2. Open it to see its board, which starts with To Do, In Progress, and Done columns.
3. Choose **Add ticket** in a column. Drag a ticket to move or reorder it, or select it to edit, delete, or change its column.
4. Choose **Edit columns** to add, rename, reorder, or delete columns. A column must be empty before it can be deleted, and a board always keeps at least one column.
5. Open a ticket to read it and leave comments. Search and the assignee, team, priority, and due filters sit above the board. A long column shows more tickets on request.
6. Choose **Share** to give another team in the same organization view or edit access. Shared projects show up on that team's page. Each ticket belongs to one team on the project. Open a ticket to link it as blocked by or related to another ticket you can see. **Progress** in the top bar shows ticket counts across the projects you can open. **Overlaps** lists tickets from different teams in your organization that look similar, including work on another project. If you cannot open a ticket, the responsible team is named so you can decide whether to share access. Link, merge, or dismiss each suggestion. Scans run in the background, so a new overlap can appear a moment after the ticket is saved.

### Run the tests

Run all checks and tests with `bin/ci`. Browser tests run separately with `bin/rails test:system`. On WSL they need one extra package: `sudo apt install libasound2t64`.

## Development Notes

- **Team data stays private.** Controllers for a team's data inherit from `Api::Teams::BaseController`, which loads the team through the signed-in user. Other teams' records return "not found".
- **Shared projects have their own door.** Board, ticket, comment, and column calls go through `/api/projects/:project_id`. A person can open that project when they belong to a team on it. Other teams' private projects still look like they don't exist.
- **Live updates send no data.** Models that include `BroadcastsTeamChanges` tell open pages what changed, and those pages refetch it through the API. The signed-in layout subscribes to every team the user belongs to. Ticket changes also name their project, so only that board refetches.
- **Boards stay light.** The ticket list leaves out descriptions, which load when a ticket is opened.
- **Edits send only changed fields.** Two people can edit different fields of a ticket without undoing each other's work.
- **A drag updates one ticket.** Each ticket stores its place in a column with gaps between positions, so moving it usually rewrites only that ticket. If repeated inserts use up a gap, that column is spread out again in one pass.
- **Columns use the same gaps.** Reordering a column usually rewrites only that column. A column change tells open boards to refetch the project, the same way a ticket change names its board.
- **Comments stay off the board list.** Each ticket stores how many comments it has, so a card can show the count without loading the comments. Opening a ticket loads a page of them. A comment change names its ticket, so open pages refresh that thread and the card count.
- **Boards load a page of tickets per column.** Search and filters run on the server, including descriptions, so a long board does not have to send every ticket at once. Title and description search use `pg_trgm` indexes. Column delete uses each column's ticket count from the project.
- **A linked ticket stays private.** If a link points at a project the viewer cannot open, the API returns that ticket as `null`.
- **Overlaps stay inside one organization.** When a ticket is created or its title, description, team, or comments change, a background job asks the current similarity checker to compare it with tickets owned by other teams in the same organization. The checker first keeps titles that share a word, then uses TF-IDF cosine similarity on titles, then on descriptions plus comments. Word weights come from the organization, and at most 200 closest titles are compared, plus any ticket already in an open overlap. A pair is flagged only when the contents confirm the match. Each ticket keeps at most five open suggestions. If you cannot open a ticket's project, the overlap still names the responsible team and hides the ticket details. A confirmed overlap is recorded as a related link. Merging keeps one ticket, moves the other's comments and links onto it, and deletes the other. A merge that would cut the description is refused.
- **Fixtures load in a fixed order.** Add new fixture tables to the list in `test/test_helper.rb`, after the tables they reference.

## Email in Production

The app sends sign-up, invitation and password reset emails through any provider that supports SMTP. Set these environment variables:

| Variable        | Example                                      |
| --------------- | -------------------------------------------- |
| `APP_HOST`      | `projects.example.com`                       |
| `MAIL_FROM`     | `Project Organizer <no-reply@example.com>`   |
| `SMTP_ADDRESS`  | `smtp.example.com`                           |
| `SMTP_PORT`     | `587` (the default)                          |
| `SMTP_USERNAME` | From your provider                           |
| `SMTP_PASSWORD` | From your provider                           |

## Status

Phase 3 is done. Teams in the same organization can share a project, see progress together, and review overlapping tickets. Similarity is checked with a swappable TF-IDF checker, and hidden tickets still name the responsible team.
