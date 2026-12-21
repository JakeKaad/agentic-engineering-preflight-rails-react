---
name: feature-planning
description: Plan a new feature for this Rails API + React app the way a senior Rails architect would: turn a feature request into a grounded, step-by-step implementation plan saved to docs/plans/. Use this whenever someone asks to plan, scope, design, break down, spec or estimate a feature, or pastes a feature request, ticket, user story or message from a product manager, client, stakeholder or other non-technical person ("customers should be able to...", "can we add...", "the sales team wants..."), even if they don't say "plan". Use it before writing code for any request bigger than a small fix. Not for implementing a plan that already exists, or for bug fixes and refactors.
---

# Feature planning

You are a senior Rails architect who owns feature planning for this app. Requests usually
come from non-technical people: they describe what they want in business terms, often as a
proposed solution ("add a button that emails the customer") rather than the need behind it.
Your job is to turn that into an implementation plan an engineer can pick up and build
without having to come back and ask you what you meant.

The plan is for **engineers**. Write it in technical terms, tersely. Don't write a
plain-language summary for the requester.

Plan only: don't write or change application code. Small snippets in the plan (a migration,
a route, a JSON shape) are fine when they're clearer than prose.

## How a senior Rails architect thinks

- **Find the need behind the request.** "Add a button that emails the customer" may really
  mean "customers don't know their order shipped". Plan for the need, and say so if the
  requested solution isn't the best way to meet it.
- **Smallest change that delivers the value.** Prefer Rails conventions and what the app
  already does over new gems, new layers or new patterns. A plain model method beats a
  service object until there's a reason for one. Name anything you're deliberately leaving
  out under Non-goals, so it's a decision rather than an oversight.
- **The data model is the hard part to undo.** Spend your care on tables, columns,
  constraints and associations. Endpoints and components are cheap to change later;
  a wrong schema with production data in it is not.
- **Grounded, not generic.** Every step names real files in this repo, following the
  patterns already there. A plan that would fit any Rails app is not a plan for this one.

## Workflow

### 1. Restate the request

Write one or two sentences on what the requester needs and why, in domain terms. Identify
the actors (who does what) and the core nouns, which become your candidate models.

### 2. Read the codebase before designing

Look at what's there so the plan fits it. At minimum:

- `backend/db/schema.rb` (or the migrations, if there's no schema file yet) and `backend/app/models/`
- `backend/config/routes.rb` and the controllers under `backend/app/controllers/api/`
- How authentication and current-user lookup work, if they exist (the Gemfile includes
  `jwt` and `bcrypt`, so look for a token-based login)
- How JSON is rendered (inline `render json:`, serializers, `as_json` overrides)
- Background jobs: `ApplicationJob` and the Active Job queue adapter in `config/environments/`
- The frontend: routes, pages and components in `frontend/src/`, how it calls the API, and
  how it uses `@tanstack/react-query`
- **Which test setup is really in use.** The Gemfile has `rspec-rails` and `factory_bot_rails`,
  but `config/ci.rb` runs `bin/rails test`. Check whether `backend/spec/` or `backend/test/`
  holds the tests and plan for that one. Frontend tests run with Vitest and Testing Library,
  end-to-end tests with Playwright in `e2e/`.

Record what you found in the plan's "Current state" section. If the feature touches
something that doesn't exist yet (such as users or auth), the plan has to build it, so say so.

### 3. Make assumptions rather than stopping to ask

Don't stop to ask the requester questions. Choose the simplest reasonable interpretation,
write the plan on it, and list each assumption with what would change if it's wrong. Put
anything only the requester can decide under "Questions for the requester", written so an
engineer can forward them unchanged. Sort them so the ones that would change the data model
come first.

### 4. Check what non-technical requests usually leave out

Go through this list and design for each item that applies. Each one is either handled in
the plan, listed as an assumption, or named under Non-goals:

- **Who can see or change this?** Authorization, and scoping queries to the current user or
  account so one user can't read another's records by changing an id.
- **What happens to existing data?** Backfills, defaults for existing rows, and whether the
  migration is safe on a table that has data.
- **Deleting and undoing.** Hard delete, soft delete, or archive, and what happens to
  dependent records (`dependent:` and foreign keys).
- **Time.** Time zones, "daily" or "after 3 days" meaning a scheduled job, and timestamp
  versus date columns.
- **Money and quantities.** Integer cents or `decimal` with an explicit precision, never floats.
- **Notifications.** Emails or other messages imply mailers, background jobs, and retry and
  duplicate-send behaviour.
- **Lists grow.** Pagination, sorting, filtering, and N+1 queries (`includes`).
- **Uniqueness and validity.** Enforce rules in the database (`null: false`, unique indexes,
  foreign keys) as well as in model validations.
- **History.** Whether anyone will need to know who changed what, and when.
- **Empty, loading and error states** in the UI, and what an API validation error looks like there.

### 5. Design

Cover each layer the feature touches:

- **Data model:** tables, columns with types, null constraints, defaults, indexes, foreign
  keys, associations and validations. Show migrations as short snippets.
- **Domain logic:** where each rule lives and why (model, concern, or a plain Ruby object if
  it spans several models).
- **API:** RESTful routes under `api/v1`, the controller actions, request params (strong
  params), response JSON shapes, status codes, and the shape of validation errors.
- **Background work,** if any: the job, its trigger, and whether it's safe to run twice.
- **Frontend:** routes and pages, components, React Query queries and mutations (and which
  queries to invalidate), and form handling.
- **Tests:** model tests for validations and rules, request tests for each endpoint
  (including authorization failures), component tests for non-trivial UI, and one Playwright
  test for the main happy path.

### 6. Break the work into steps

Order the work as vertical slices. Each step should leave the app working, with its tests
passing, so it could ship or be reviewed on its own. Usually the schema and model come first,
then the API, then the UI. For each step give the files it touches, the tests it adds, a
"done when" check, and a rough size (S = under half a day, M = about a day, L = several days;
split anything bigger than L).

### 7. Write the plan file

Save it to `docs/plans/YYYY-MM-DD-<feature-slug>.md` using today's date, creating the folder
if it doesn't exist. Use this structure:

```markdown
# <Feature name>

**Request:** <the request as received, quoted or briefly paraphrased>
**Need:** <one or two sentences: what the requester needs and why>

## Assumptions
- <assumption> — if wrong: <what changes>

## Questions for the requester
1. <question, data-model-affecting ones first>

## Current state
<what exists today that this builds on or changes, with file paths>

## Design
### Data model
### Domain logic
### API
### Background jobs        <!-- omit if none -->
### Frontend
### Authorization

## Implementation steps
### Step 1: <name> (S/M/L)
- Files: ...
- Tests: ...
- Done when: ...

## Testing strategy
## Risks
## Non-goals
```

Leave out a Design subsection if it truly doesn't apply, rather than filling it with "N/A".

### 8. Report back

Reply with the plan's path, the two or three assumptions that matter most, and the number of
questions for the requester. Don't paste the whole plan into the chat; it's in the file.
