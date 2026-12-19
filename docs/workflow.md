# The workflow

```text
investigate → research-codebase → plan → implement → pr
```

## How the workflow keeps Claude from coding too early

The workflow uses a **soft, conversational gate** — no hook, no marker files in
the normal flow. The discipline lives in the skills themselves:

- `plan` produces a **phased plan** in the case's `plan.md`. Each phase has its own
  **Automated** and **Manual** success-criteria checkboxes (manual ones split
  into "before merge", "after merge" — in the environment the merge deploys
  to — and "after rollout"), its dependencies, its outward
  actions, and a rollback, plus an explicit "Out of Scope". `plan` never writes
  code — it ends by asking you to review and then run `/dev-skills:implement`.
- `implement` does **one phase at a time**, each on its own new branch from an
  up-to-date base, in a worktree of its own. It implements the phase, runs the
  automated checks that need no pull request, ticks the `- [x]` boxes in the
  plan, asks you before handing off to `pr`, runs the checks that need the
  open pull request, and then **pauses and waits for you** to confirm manual
  verification before the next phase. It reads plans in any language: it
  recognizes a phase's parts by what they say, not by their labels.

So approval is a normal conversational act (you choose to run
`/dev-skills:implement`, and you confirm between phases) — there is no approval
file to create, forget, or delete. Progress is tracked by the checkboxes inside
the plan, one `Outcome` line per phase in the case's card, and the phases' pull
requests. Before it picks a phase, `implement` compares the three and asks when
they disagree, so work done by hand or in another session is not redone.

> If you also want **hard** enforcement — where Claude is *physically* blocked
> from editing code until you approve — there is an optional second plugin. See
> [phase-gate.md](phase-gate.md).

## The main line

Run Claude Code in the folder that holds your repositories — the knowledge
base and `implement`'s worktrees sit next to them — and start with:

```text
/dev-skills:investigate <the task in your own words, or a ticket key or link>
/dev-skills:research-codebase
/dev-skills:plan <what should be planned>
```

Each step reads what the one before it wrote into the case:

- `investigate` works out the task: what is asked, why, for whom, the
  acceptance criteria, the risks, and what is still unclear. A ticket is read
  with whatever tool your session has for the tracker; without one, it asks you
  to paste the ticket's text. It splits the unknowns into questions the code can
  answer and questions only a person can, and writes `investigation.md`.
- `research-codebase`, run without a question, takes the case's questions for
  the code and finds what the code already has for the task: an existing
  implementation, work already started on branches or in pull requests, how the
  flow works today, and where the change will land. It writes `codebase.md`,
  and says whether to plan, go back to the task, or stop because the task is
  already done.
- `plan` builds on both.

Skip `research-codebase` when there is no code yet: `investigate` says so in
its recommendation.

Review the plan in the case folder, then implement it phase by phase:

```text
/dev-skills:implement <optional: a specific phase from the plan>
```

`implement` implements one phase on a new branch, runs its checks, ticks its
boxes, opens the pull request through `pr` when you say yes, and pauses for
your manual verification. Merge the pull request, then tell it to continue when
you are ready for the next phase.

## Parallel sessions

You can run several sessions at once, each on its own task:

- **Code.** `implement` never switches the branch of a checkout another
  session may be using. A task gets its own git worktree — one more working
  folder of the same clone — next to the clone (`shop-abc-123` next to
  `shop`), with a new branch from the latest `origin/<base>`. A phase that
  runs while another session works in that worktree gets one of its own
  (`shop-abc-123-p3`). When the task's last pull request is merged,
  `implement` offers to remove them.
- **A fresh base.** Before every push, and when `implement` continues a
  branch, the branch takes in what the base gained: a rebase while it was
  never pushed, a merge once it was, so nothing needs a force-push. When it
  is unclear where the branch is pushed, or a conflict cannot be resolved
  cleanly, the skill asks you.
- **The case.** Each session finds its case by its branch, not by a shared
  pointer (see "The knowledge base" below).

The rules live in
[plugins/dev-skills/references/git-worktrees.md](../plugins/dev-skills/references/git-worktrees.md).

## Questions about the code

```text
/dev-skills:research-codebase <question about the code>
```

With a question, `research-codebase` explains the code as it is: where
something lives, how a flow runs from its entry point to its side effects, why
a line is the way it is (from `git log` and `git blame`). Use it whenever you
want to understand a part of the code, inside the workflow or outside it.

It changes no code and no checkout: it fetches, and reads the latest code
straight from git's objects (`git show`, `git grep`) — no checkout, nothing
written — or a checkout in place when the question or the task is about the
uncommitted work in it. It answers in the chat, backs every
statement with a file and line, and says what it could not confirm. It describes the code without
suggesting changes unless you ask for them; where the code contradicts itself,
it lists both sides. Ask it how big a change would be, or in what order to do
it, and it gives that judgement in a section of its own, apart from the facts.

When the folder holds several repositories, it names the ones it searched. A
narrow question it answers itself; a broad one it splits between subagents and
checks every line they report before it answers.

Add `save` to the question, or ask after the answer, and it writes
`docs/codebase/<topic>.md` with the commits it looked at, so a later reader can
tell how old the description is. The file goes into the knowledge base that
covers the repository, not into the repository itself, so it never shows up in
a diff. `investigate` and `plan` read that folder as context for a task.

## The optional skills

```text
/dev-skills:architecture <architecture to analyze or design>
/dev-skills:data-model <data model to analyze or design>
```

Use them whenever they help:

- After the investigation and the code research, before planning.
- Inside an existing service, to document or review its current architecture.
- Inside an existing service, to review or redesign its data model.
- Before a migration or a refactoring.

## The knowledge base

A knowledge base is a `docs/` folder next to the repositories it is about,
never a folder inside one of them. Keep one in the folder that holds your
repositories, and it covers all of them, so what was learned in one service is
found when you work on another. You may have several — one for work, one for
private projects.

Which one a task uses does not depend on the folder you started Claude in. The
registry `~/.claude/dev-skills.json` lists your knowledge bases and the folders
each one covers:

```json
{
  "knowledgeBases": [
    { "path": "~/work/docs", "covers": ["~/work"] },
    { "path": "~/projects/docs", "covers": ["~/projects"] }
  ]
}
```

For each task the skills take the knowledge base that covers the repository
the task is about, decide again when the conversation moves on to another task,
and name the one they use in every answer. Without a registry entry they look
upward from the repository for a `docs/` with an `INDEX.md` or `cases/`, and
offer to add it; when they
find nothing, they ask. They search the other registered knowledge bases on the
current format for prior work too, but write only into the task's own.

```text
docs/
  INDEX.md                         one line per case and note, generated
  .version                         the format, and the plugin version that last migrated it
  .approved                        cases approved for coding (phase-gate), written by you
  codebase/<topic>.md              how existing code works (research-codebase)
  cases/<YYYY-MM-DD>-<slug>/
    case.md                        the card: problem, findings, decision, outcome, lessons
    investigation.md               the task (investigate)
    codebase.md                    what the code has for the task (research-codebase)
    plan.md                        the plan
    architecture.md                optional
    data-model.md                  optional
    review-pr-<n>.md               a review of pull request <n> (review-pr)
    review-pr-<n>-round-<k>.md     a later round of the same review
    evidence-<YYYY-MM-DD>-<subject>.md   a measurement from the running system (prod-evidence)
```

A **case** is one subject — a problem, a change, a question — with everything
done about it. It is not a ticket: when the same error turns up in another
service, the work continues in the same case.

- Every skill starts by searching the knowledge base: it searches `INDEX.md`,
  reading it in full only when the search finds nothing or the index is short,
  greps the cards for the request's error texts, services, and tickets, and
  reports what it found as "Prior work".
- `investigate` picks the case, continuing a matching one or creating a new
  one. There is no shared "case in progress", because several sessions may
  work at once: a skill takes the case you name, else the one the
  conversation is working on now (after you move to another task in the same
  conversation, that task's), else the one whose card lists the current branch
  (`branches`, filled in by `implement` and `pr`) — how a new session picks up
  work in progress — and says which it took, asking when they differ.
- `research-codebase` (without a question), `plan`, `architecture`, and
  `data-model` write into that case;
  `implement` marks it `in-progress`; `pr` records the pull request, the
  outcome, and the lessons, and marks it `in-review`. A later skill that finds
  the pull request merged marks it `solved`. A case whose plan has several
  phases stays `in-progress` until the last phase: it becomes `in-review` with
  the last phase's pull request and `solved` when that one is merged.
- The knowledge base has one language, so every skill can search it: the one
  you name, else the one its cards are in, else English. The chat follows the
  language you write in.
- `INDEX.md` is rebuilt from the cards by `plugins/dev-skills/scripts/reindex.sh`
  after every change, so it never drifts from them.

When a knowledge base sits inside a repository, the skills list `docs/` in
that repository's personal `.git/info/exclude`, so the knowledge base
never shows up in its changes. They never edit a `.gitignore`.

The full format — the card's fields, statuses, and the search steps — is in
[plugins/dev-skills/references/knowledge-base.md](../plugins/dev-skills/references/knowledge-base.md).

## Opening a pull request

```text
/dev-skills:pr <optional: base branch, then "draft", an issue to link, or what to emphasize>
```

`pr` reads the whole branch against its base, commits what belongs to the
change, pushes the branch, and opens the pull request. If the branch already has
one, it rewrites the description so that it covers the new commits too.

It works only on a working branch and stops at the open pull request. It never
merges, never enables auto-merge, and never pushes into the base: the merge is
always yours.

The base is the branch the pull request goes into. Without arguments it is the
repository's default branch. Name a branch first to target that one instead:

```text
/dev-skills:pr dev
/dev-skills:pr dev draft
```

If the branch you name does not exist on the remote yet, `pr` creates it from
the default branch and tells you so.

The description always answers three questions:

```md
## Motivation
## What was done
## How to verify
```

A pull request is a record of the work, so `pr` writes nothing about the tools
behind it: no `Co-Authored-By` trailer for an AI model, no "Generated with …"
line, no mention of an agent in the commit messages, the title, or the body.

It also keeps to a few limits. It never pushes your work to the default branch
or to the base (if you are on one of them, it creates a branch first), never
force-pushes unless you ask, stages files by name, and stops at the open pull
request without merging it. If the repository has its own pull request template,
`pr` fills that template and makes sure the three questions are still answered.

## Reviewing a pull request

```text
/dev-skills:review-pr <pull request link or number; optional: what to focus on>
```

`review-pr` reviews a pull request. Before it looks for faults, it works out how
the change works — what the result depends on, where it comes from, every path
that reaches the changed code, and the life of the data — and shows you that
first, under **How it works**. Most bugs sit where a change meets the mechanism
it wraps. For a cache, a migration, a message producer or consumer, an endpoint,
or a call to an external service, it also goes through a checklist of what that
kind of change usually gets wrong.

It reads every changed file of logic in
full, the callers and consumers of what changed (in other services too), the CI
checks, and every comment already on the pull request, people's and bots'. It
checks what the base branch gained since the pull request branched off and
whether it still merges cleanly. It follows the repository's own review
instructions when it has them. It checks the claims of the description against
the code, rollout and recovery steps included, because the diff does not show
when the new code makes one of them impossible.

It checks the tests against the task, not against CI: every requirement is
traced to the test that proves it, the expected values must come from the task
rather than from the code's own output, tests bent to pass are called out, and
the core requirement is broken in a temporary worktree, where the pull request
wires it in, to see the tests fail.

Each finding shows the code it is about, as a review comment on GitHub does:
the lines with their numbers at the head commit, the changed ones marked with
`+`, and whether an inline comment can sit on them.

Each finding is verified before you see it: the lines it cites are reopened, the
path to the failure is traced, and it is marked `CONFIRMED` or `PLAUSIBLE`.
What does not hold is dropped. A finding that rests on a number — a size, a
rate, a share of traffic — is measured read-only from the running system when
the session can reach it, and otherwise says which measurement would settle it. A point someone already raised is shown as theirs,
with whether the skill agrees. Problems that were there before the pull request
are listed apart and never posted against it.

Nothing goes to the pull request first. The full review — every finding with
its code, evidence, and a draft comment in your voice — is saved in the
knowledge base's language as
`review-pr-<n>.md` in a case of the knowledge base, so you can re-read and check
it. The chat gets a short summary in the language you asked in: the verdict,
one line per finding sorted by severity, the state of the tests, and the path
to the file. Ask about any finding and the skill shows its details from the
file. Then you say which ones to post; the skill shows you the exact text of
each comment, posts them as a **pending** review that only you can see, and you
submit it on GitHub with the verdict you choose. It never approves, requests
changes, or resolves a thread.

On your own pull request it reviews just as strictly, but each finding comes
with a fix instead of a draft comment, nothing is posted, and fixing is left to
`/dev-skills:pr` when you say so.

It reads the pull request's code with `git fetch` and `git show`, so your
checkout stays as it is. Run it again on a later revision, and it reviews only
what changed since the previous round, re-checks every earlier finding (fixed,
still open, answered, or obsolete), and saves the round as
`review-pr-<n>-round-<k>.md`. Every review file starts with a fixed line naming
the pull request, the round, and the commits it reviewed, so the next round
knows where to start. It asks before reviewing a pull request that is already
merged or closed.

## Drafting a message

Work comes with messages: questions to the product owner about a ticket, a
status update upward, a handoff to the testers, a request to a colleague.

```text
/dev-skills:draft-message <to whom: name, role, or relation>, <channel>: <what the message is about>
```

Name the recipient (name and role, or how they relate to you), the channel, and
what the message is about. The skill takes the facts from the conversation, so
it fits right after `investigate` or `research-codebase`: the questions for
people that `investigate` lists are a ready start for a message to the product
owner. It shapes the length and
tone to the channel and the person, and writes the text the way a person writes
it in that language: no typography a keyboard does not produce, no template
openers and closers, no headings or bold in a message to a person. The rules
describe these habits by what they do, not as word lists, so they work in any
language.

Before it hands the draft over, it checks every fact the message states
against its source as it is now: the code, the ticket, the pull request, the
query behind a number. A claim it cannot check stays out of the text, so the
message never says "not verified". It also sets the stance: whether you report
to this person, talk on a level, explain to someone who came to you, or give
your own view as an expert. A message that grows past the channel's length, or
asks more than four questions, is split or turned into a short request for a
call.

The draft comes back in the chat, with a few notes below it: what the facts
were checked against, which questions and positions in the text came from the
skill and not from you, and what you still have to fill in. The skill never
sends, posts, or saves it: sending is yours. When you show it what you sent in
the end, or correct who a person is or how you write to them,
`/dev-skills:update-memory` keeps that for the next draft.

## Measuring in the running system

A review finding, a capacity question, or a design choice often rests on one
number: how big a value is, how many distinct keys a day brings, what share of
the traffic is bots, how full a store already is.

```text
/dev-skills:prod-evidence <the number or question to measure; optional: the system and the time window>
```

`prod-evidence` gets that number from the running system instead of estimating
it: from existing metrics, traces, application and load-balancer logs, the
store's own statistics, or a few read requests to a public endpoint. It only
reads, keeps the load light, and never writes to a production system. When a
source needs a sign-in, it tells you the exact command as soon as it knows and
goes on with what it can reach. Raw logs are reduced to counts and deleted;
the lines of the one person or request a question is about may be kept when the
task needs them.

The answer names the source, query, and time window of every value, shows the
arithmetic of what it derived, lists the caveats (bots, sampling, one-day
windows), and ends with the commands to repeat it. When a case covers the
subject, it is saved as `evidence-<YYYY-MM-DD>-<subject>.md` in that case.

## Migrating the knowledge base

```text
/dev-skills:migrate-knowledge-base [docs root | all] [check]
```

A new version of the plugin may change the knowledge-base format: a file
renamed, a card field added, a pointer file retired. The knowledge base records
its format, and the plugin version that last migrated it, in `docs/.version`;
every skill stops on a format older than it reads and points you here. A new
knowledge base is current from the start: `reindex.sh` records its format
when it builds its first index.

`migrate-knowledge-base` reads the format, collects the steps from there to the
current one — several formats in a row when you skipped versions — and shows
what each would change before it touches anything, together with what changed
in the plugin since the recorded version, from its CHANGELOG (a renamed
command, a new habit) — also when the format did not change. On your yes it
archives the knowledge base into `~/.claude/dev-skills/backups/`, applies the
steps in order, writes the new format after each, checks that nothing is left
but what you declined, and rebuilds the index. A stopped run is simply run
again: the steps are idempotent. `check` stops after the plan; `all` migrates
every knowledge base in the registry. It never deletes knowledge.

The steps live in
[plugins/dev-skills/references/kb-migrations.md](../plugins/dev-skills/references/kb-migrations.md).

## Updating the working memory

When a session ends, what it decided, found, and left open is gone unless it
was written down.

```text
/dev-skills:update-memory [refresh | optimize] [what to keep, or the subject or store to refresh or tidy]
```

`update-memory` goes through the conversation, the part summarized after a compaction
included, and collects what is worth keeping: work done, decisions, findings
and lessons, your corrections, facts about people and the project, problems
left, and open follow-ups. It writes each item once, to the store that owns it:

- the knowledge base, for what belongs to a case or explains the code;
- your project's own notes, when the folder's `CLAUDE.md` or `AGENTS.md`
  describes them (a work log, a decision log, notes per service), in their
  format;
- Claude's memory, for your preferences and corrections, and for facts no file
  holds.

When a case covers an item, the case holds it, and a log in your notes gets one
line with a link to the case. Other stores get a link, not a copy. Rules for every future session go into
`CLAUDE.md` or `AGENTS.md` only on your yes.

`update-memory refresh <subject>` checks what the stores hold about a subject against the
code, the pull requests, and the conversation, and corrects it.
`update-memory optimize` merges duplicates, corrects stale facts, closes cases whose pull
requests are merged, and keeps the indexes short. In your notes it adds and
corrects, but merges, condenses, or deletes what you wrote only after asking.
In memory it deletes only duplicates, copies of other stores, and secrets;
any other deletion waits for your yes. It never commits, pushes, or posts.

## Who starts a skill

The workflow skills and `research-codebase` run only when you type the command. Claude never starts
them on its own (`disable-model-invocation: true`). `pr` also starts when you ask
for a pull request in plain words, `review-pr` when you ask for a review of one,
`draft-message` when you ask for a message, an email, or a comment to
someone, `prod-evidence` when a question depends on a number from the running
system or you ask to measure something in production, and `update-memory` when
you ask to save, remember, or tidy up what was learned.

Every command carries the plugin's name. Short names such as `plan` or
`investigate` are easy to collide with, both with built-in commands and with other
skills you have installed. The `dev-skills:` prefix rules that out.
