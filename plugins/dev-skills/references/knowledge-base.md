# The knowledge base

Every dev-skills skill reads and writes one knowledge base. It holds what was
researched, planned, and learned, so that work on one service knows what was
already found or fixed in another.

Skills reach this file as `../../references/knowledge-base.md` from their own
base directory, and the index script as `../../scripts/reindex.sh`.

## Where it lives

A knowledge base is a `docs/` folder next to the repositories it is about,
never a folder inside one of them. Call it the docs root below. A user may have
several — one for work, one for private projects — and a session may move
between them. The knowledge base belongs to the **task**, not to the folder
Claude was started in: decide it for every task, again when the conversation
moves on to another one.

**The registry.** `~/.claude/dev-skills.json` lists the user's knowledge bases
and the folders each one covers. It lives outside every project:

```json
{
  "knowledgeBases": [
    { "path": "~/work/docs", "covers": ["~/work"] },
    { "path": "~/projects/docs", "covers": ["~/projects"] }
  ]
}
```

**Find the docs root** for the task:

1. The registry entry whose `covers` holds the repository the task is about —
   the one the ticket, the user, or the code names — or, for a task without
   one, the current working directory. The longest matching folder wins.
2. Without such an entry, look upward from the repository, then from the
   working directory, for a folder whose `docs/` is a knowledge base: it has
   `cases/`, or an `INDEX.md` spelled exactly so (a case-insensitive file
   system also matches a site's `index.md`).
   Offer to add what you found to the registry, and write the registry only on
   the user's yes.
3. Nothing found: ask the user where the knowledge base should be, suggesting
   `docs/` in the folder that holds the repository. Add it to the registry on
   their yes.

4. **Check its format** as "Format version" below describes, before you read
   or write anything in it.

Name the docs root in your output every time, so that a wrong place shows at
once.

**Keep it out of a repository's changes.** When the docs root is inside a git
repository, add the line `docs/` to that repository's local exclude file,
whose path `git rev-parse --git-path info/exclude` prints, if the line is not
there yet. Do this before the first write, and tell the user once. The exclude
file is personal and never committed. Never edit a `.gitignore`.

## Format version

The knowledge base records its format, and the plugin version that last
migrated it, in `<docs root>/.version`:

```text
format: 2
plugin: 2.0.0
```

This reference describes **format 2**.

- **Which format a knowledge base has.** The `format` line of `.version`.
  Without the file: format 1 when the docs root already holds `INDEX.md` or
  `cases/` (it was written before the file existed); otherwise it is new, and
  current.
- **Older than this reference's:** tell the user to run
  `/dev-skills:migrate-knowledge-base`, and stop: an older knowledge base
  holds files under names this reference does not read, and new files would
  be mixed with old ones. This holds for the task's knowledge base. Another
  registered knowledge base that is older is left out of the prior-work
  search, with a note naming it.
- **Newer than this reference's:** the plugin is older than the knowledge
  base. For the task's knowledge base, tell the user to update the plugin, and
  stop; another registered one is left out of the prior-work search, with a
  note naming it.
- **A new knowledge base** gets `.version` with the current format and the
  installed plugin version (`version` in the plugin's
  `.claude-plugin/plugin.json`) when its first file is written. `reindex.sh`,
  which every skill runs after writing, adds it when it is missing and the
  knowledge base holds nothing from format 1 (no `cases/*/research*.md`, no
  `.active`).
- **A migration in progress** leaves `.migrating` in the docs root. Treat the
  knowledge base as older than this reference's until it is gone.

What changed between formats, and how to move from one to the next, is in
`kb-migrations.md` next to this file.

## Which case

Several sessions may work at once, each on its own task and branch, so there is
no shared pointer to "the case in progress". Find the case in this order, and
say which one you took and why:

1. the case named in `$ARGUMENTS`, by slug or by ticket key;
2. the case of the task this conversation is working on now — when the
   conversation has moved on to another task, that task's case, not the
   earlier one;
3. the case whose card lists the current branch in `branches` (see the card's
   fields below) — this is how a new session picks up work in progress;
4. a case the index shows for the same subject (see "A case is a subject, not
   a ticket").

When the conversation's case and the branch's case differ, say so, and ask
which one the work belongs to.

When none fits, the skills that start work (`investigate`, `research-codebase`
in task mode, `plan`, `architecture`, `data-model`) and the ones that file
their own result (`review-pr`, `prod-evidence`) create a case; the others ask.

## Language

The knowledge base has one language, so that every skill can search it and
read what another skill wrote:

- the language the user named for the knowledge base;
- else the language its cards are already written in;
- else English.

Every file a skill writes here follows it — cards, investigations, code
research, plans, reviews, notes — whatever language the user writes to you in. The chat follows the user.
Frontmatter keys and values stay as this reference defines them.

## Layout

```text
docs/
  INDEX.md                        generated by reindex.sh — never edit by hand
  .version                        the format and the plugin version that last migrated it
  .approved                       cases approved for coding, one slug per line; written by the user only, for phase-gate
  codebase/<topic>.md             how existing code works (research-codebase)
  cases/<YYYY-MM-DD>-<slug>/
    case.md                       the card: the knowledge, kept short
    investigation.md              the task, investigated (investigate)
    investigation-<YYYY-MM-DD>-<subject>.md   a later round
    codebase.md                   what the code has for the task (research-codebase)
    codebase-<YYYY-MM-DD>-<subject>.md        a later round
    plan.md                       the first plan
    plan-<YYYY-MM-DD>-<subject>.md       a later plan
    architecture.md               optional
    data-model.md                 optional
    review-pr-<n>.md              a review of pull request <n> (review-pr)
    review-pr-<n>-round-<k>.md    a later round of that review
    evidence-<YYYY-MM-DD>-<subject>.md   a measurement from a running system (prod-evidence)
    handoff-<YYYY-MM-DD>-<subject>.md    optional, state for a later session
    <anything else>               queries, logs, samples the case needs
```

## A case is a subject, not a ticket

One case holds one problem, change, or question, with everything done about it.

- **Reuse before you create.** When the request is about the same problem as an
  existing case — the same error, the same migration, the same component —
  continue that case: add an investigation round, a plan, a service. The same error
  showing up in another service is the same case.
- **Create** a case only when nothing in the index covers the subject. The slug
  is `<YYYY-MM-DD>-<ticket if any>-<short-kebab-subject>`, dated the day the
  case is created, for example `2026-07-08-orders-by-id-n1` or
  `2026-06-25-ABC-123-base-image-upgrade`.

## case.md

The card is what other skills read when they search, so keep it under about 60
lines and put details in the other files.

```md
---
title: GET /orders/{id} N+1 per line item in order-service
kind: incident
status: in-review
summary: N+1 per line item made GET /orders/{id} time out callers; item loading batched
repos: [order-service]
services: [order-service, billing-service]
tickets: []
prs: [org/order-service#123]
branches: [order-service:fix/orders-by-id-n1]
symptoms: ["Read timed out", "Broken pipe"]
related: [cases/2026-06-30-order-service-session-lookup]
created: 2026-07-08
updated: 2026-07-08
---

# GET /orders/{id} N+1 per line item in order-service

## Problem
What was observed, where, and how bad. Quote error texts exactly.

## Findings
The few facts that matter, with sources. Details: investigation.md, codebase.md.

## Decision
What was chosen and why, in a few lines. Details: plan.md.

## Outcome
What was done, where (PRs, commits, deploys), and what is left.

## Lessons
How to recognize this next time, and what worked or did not.
```

Frontmatter rules, so that `reindex.sh` and `grep` can read it:

- One `key: value` per line. Lists are inline: `[a, b]`. Quote list items that
  contain commas or brackets.
- `kind`: `incident`, `error`, `logs`, `upgrade`, `feature`, `review`, `infra`,
  or `question`.
- `status`:
  - `open` — being investigated, researched, or planned;
  - `in-progress` — being implemented; for a plan with phases, until the
    last phase, even while earlier phases are in review or merged;
  - `in-review` — a pull request is open, and for a plan with phases it is the
    last phase's;
  - `solved` — the fix or change is merged or deployed; for a plan with
    phases, every phase;
  - `wont-fix` — decided not to act;
  - `abandoned` — stopped without a decision.
- `summary`: one line, under about 250 characters, that says what the problem
  is and, once known, how it ended. It is the line in the index, and the index
  is read in full, so keep it tight.
- `branches`: the branches the work happens on, as `<repo>:<branch>`, where
  `<repo>` is the repository's name on its remote (the last part of
  `git remote get-url origin`, without `.git`). `implement` adds a branch when
  it creates one. A session finds its case by its branch, and so does
  phase-gate.
- `prs`: pull requests as `<owner>/<repo>#<n>`. `gh pr view` does not take that
  form: read one with `gh pr view <n> -R <owner>/<repo>`.
- `symptoms`: exact error messages, log lines, or alert names, copied, not
  paraphrased. They are the best search key across services.
- `updated` changes whenever the card does.

When the case's plan has phases, `Outcome` holds one line per phase that has
started, so a later run can tell what is done without trusting the plan's
checkboxes alone:

```text
- Phase <N> (<date>): <state> — <pull request, or "no code"> (branch `<name>`). Left: <checks or actions still open>.
```

The states are `in progress`, `in review`, `merged`, `done` (the "before
merge" and "after merge" checks are confirmed too), and `rolled out` (the
"after rollout" checks are confirmed too). Keep its shape, and keep it under
about 200 characters: the state, the pull request, and what is left. Run ids,
commits, digests, and measured values go into the plan, next to the checkbox
they prove.

## codebase/<topic>.md

Notes from `research-codebase` carry a frontmatter too, so they appear in the
index:

```md
---
title: Web framework major upgrade
kind: codebase
repos: [api, shared-lib]
summary: what the framework's next major version touches in api and shared-lib, and in what order
updated: 2026-10-15
---
```

## Search before you work

Every skill starts here, before it reads code or writes anything. Search the
task's knowledge base first, then the other knowledge bases in the registry
that have the current format: a match there is prior work too, cited by its
full path. New files go only into
the task's knowledge base.

Below, `<docs root>` is the knowledge base's folder, wherever you work from;
never search `docs/` relative to the working directory.

1. Search `<docs root>/INDEX.md` for the request's keys first (`grep -iE` on the
   service and repository names, ticket ids, pull request numbers, library
   names); it is one line per entry. Read it in full only when the search finds
   nothing or the index is short (about 40 lines or fewer), so that a subject
   named differently is not missed. If it is missing but `<docs root>/cases/`
   or `<docs root>/codebase/` exists, run `reindex.sh` first.
2. Search the cards and notes for the request's keys: exact error texts,
   service and repository names, ticket ids, library names. For example:
   `grep -rliF "<error text>" <docs root>/cases/*/case.md <docs root>/codebase/`.
3. Open the cards that match. Open a case's other files only when the card is
   not enough.
4. For a matching case in `in-review`, check its pull requests
   (`gh pr view <n> -R <owner>/<repo> --json state`). When they are merged, set the card to
   `solved`, update `Outcome`, and reindex. For a plan with phases, do this
   only when every phase is merged; otherwise leave the status to `implement`.
5. Say what you found in one place of your output, with paths, under "Prior
   work". Say "none found" when there is nothing.

## One fact, one place

A finding is written once, in the file that owns it: how the code works in
`codebase/`, the task's findings in `investigation*.md`, what the code has for
the task in the case's `codebase*.md`, the choice in the plan, the state in the
card. Other files link to it and add only what is new to them.
When a case covers the subject, anything else that keeps notes for you, such as
a memory file, gets a pointer to the case, not a copy of it.

## After you write

- Set `updated` on the card you changed.
- Run `bash <plugin>/scripts/reindex.sh <docs root>`. A skill gives the full
  path as `${CLAUDE_PLUGIN_ROOT}/scripts/reindex.sh`; `<plugin>` is two levels
  above the skill's base directory. It rebuilds `docs/INDEX.md` from the
  frontmatter and prints a warning for every card with a missing field; fix
  those.
- Never edit `docs/INDEX.md` by hand, not even when the script cannot run.
  Say that the index was not rebuilt instead; the next run rebuilds it.

## What never goes into the knowledge base

Secrets: tokens, passwords, keys, and anything else that grants access. Quote
an error text, not the token it carried. Data about colleagues, customers, or
users is fine when the task needs it.
