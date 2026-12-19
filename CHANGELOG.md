# Changelog

All notable changes to the plugins in this repository are recorded here. Both
plugins, `dev-skills` and `phase-gate`, share one version number.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and
the versions follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html):

- **Major:** a change that breaks a habit — a skill renamed or removed, a
  different output file or format.
- **Minor:** a new skill or a new capability.
- **Patch:** wording, examples, fixes.

To see which version you have installed, run `claude plugin list`.

## [Unreleased]

### Added

- `migrate-knowledge-base` brings a knowledge base written by an older version
  up to the current format, across several versions at once. The knowledge
  base records its format in `docs/.version` (format 2 with this release; no
  file in a knowledge base that already has an `INDEX.md` means format 1; a
  new one is current, and `reindex.sh` records it when it builds the first
  index), and the plugin version that last migrated it. Every skill stops on
  an older format and points to the migration. The migration shows every
  change first, together with the plugin's CHANGELOG entries since the
  recorded version, backs the knowledge base up into
  `~/.claude/dev-skills/backups/`, applies the steps from
  `references/kb-migrations.md` on the user's yes — idempotent, so a stopped
  run is run again — and never deletes knowledge. The first migration renames `research*.md` rounds
  to `investigation*.md` (and fixes links to them across the knowledge base),
  fills `branches` from the cards' outcomes and pull requests, retires
  `docs/.active`, and registers the knowledge base.
- `research-codebase` is phase 2 of the main line. Run without a question
  after `investigate`, it takes the case's questions for the code and finds
  what the code already has for the task: an existing implementation, work
  already started on branches, in commits, or in pull requests, how the flow
  works today, and where the change will land. It writes `codebase.md` into
  the case and recommends planning, going back to the task, or stopping when
  the task is already done. With a question, it works as before.
- `prod-evidence` measures a number in the running system instead of
  estimating it — a size, a rate, a count of distinct pages, a share of bot
  traffic, how full a store is — read-only, from metrics, traces, logs, the
  store's own statistics, or a few read requests. Every value names its source,
  query, and time window; downloaded logs are reduced to counts and deleted.
  `review-pr` uses it for findings that rest on such a number.
- `update-memory` keeps what a session learned. It goes through the conversation and
  writes each decision, finding, lesson, correction, and open follow-up once:
  to the knowledge base, Claude's memory, or the project's own notes as its
  `CLAUDE.md` or `AGENTS.md` describes them. `update-memory refresh` corrects stale
  entries about a subject; `update-memory optimize` merges duplicates, corrects stale
  facts, closes merged cases, and keeps the indexes short.

### Changed

- `review-pr` reads the ticket whole — its comments, its parent, and what it
  links to — places every item of it (in this pull request, elsewhere, or left
  out), and compares the description's "out of scope" lines with it
  (`skills/review-pr/references/ticket.md`).
- `review-pr` picks a depth by what can go wrong: a short review for a change
  with no logic of its own, and a second, independent pass for a risky or
  large one (`skills/review-pr/references/depth.md`).
- `review-pr` looks at a changed result on real or realistic data, checks the
  premise a task rests on, and asks of a change whether it duplicates what the
  repository already has or departs from its conventions.
- `review-pr` needs a finding's evidence to disagree with a point someone else
  raised, re-reads the comments before it gives the result, and rates a
  finding by what happens when it is left.
- `review-pr` checks the fixes it suggests the way it checks findings: on every
  path that uses what the fix changes, with a source for every number in it,
  and with a cheap guard when a point it sets aside will hold after an ordinary
  later change. Lines in "Checked and fine" need evidence too. Three more
  checklists: a timeout or other tuning value, an alert or monitoring rule, and
  a build or CI change. A later round goes through the matching checklists
  over the whole pull request, not only the delta. On the user's own pull
  request it no longer drafts or offers replies to threads others opened: their
  points get a verdict in the review file, and answering is left to the user.
- `draft-message` checks every fact the message states against its source
  before it hands the draft over, and keeps a claim it cannot check out of the
  text: the message never says that something was not verified. The brief has
  a sixth item, the stance (reporting, on a level, giving direction or
  explaining, an expert view, asking a favour), and the language now follows
  the thread the message goes into, not the language of the chat. Chat
  messages and ticket comments have a length limit; a message past it, with
  more than four questions, or with more than one purpose is split or turned
  into a request for a call. It reads what the notes already say about the
  recipient and the user's writing, drafts short posts to an audience and
  several messages at once, and its notes say what was checked and which
  questions and positions came from the skill. `update-memory` keeps what a
  session showed about how the user writes to people. An eval suite in
  `plugins/dev-skills/evals/` covers the cases the skill got wrong before.
- **Breaking:** `research` is renamed `investigate`, and the main line is now
  `investigate → research-codebase → plan → implement → pr`. `investigate`
  works out the task — a ticket from any issue tracker, read with whatever tool
  the session has for it or pasted by the user, or a request in the chat — and
  writes `investigation.md` instead of `research.md`. It no longer looks into
  the code beyond naming the areas the task touches: it splits the unknowns
  into questions for the code and questions for people, and adds the task's
  acceptance criteria. `/dev-skills:research` no longer exists.
- **Breaking:** the knowledge base belongs to the task, not to the folder
  Claude was started in. `~/.claude/dev-skills.json` lists your knowledge
  bases and the folders each one covers; a task uses the one that covers its
  repository, and is decided again when the conversation moves on to another
  task. Without a registry entry the skills look upward from the repository
  for `docs/INDEX.md` and offer to register it, and otherwise ask. Prior work
  is searched in every registered knowledge base on the current format, and
  every skill names the one it uses.
- **Breaking:** there is no shared `docs/.active` any more, so parallel
  sessions no longer overwrite each other's case. A skill takes the case you
  name, else the one the conversation is working on now, else the one whose
  card lists the current branch in the new `branches` field
  (`<repo>:<branch>`, added by `implement` and `pr`), and asks when the last
  two differ.
- **Breaking:** phase-gate approves branches, not a single active case.
  `.approved` lists one case per line (`echo <slug> >> <docs root>/.approved`),
  and an edit passes when the card of an approved case lists the branch it
  lands on. The gate finds the knowledge base the way the skills do (the
  registry, then an upward search for a `docs/` that has `cases/` or an
  `INDEX.md` — a site's `index.md` does not count — with symlinks resolved),
  and turns on with a `.claude-phase-gate` next to the knowledge base as well
  as in the folder Claude was started in. A shell command is judged by the
  working directory's branch: from the folder that holds the repositories,
  file-writing commands are blocked; `cd` into the approved checkout first. A
  file named `.approved` is never written by Claude, and only the knowledge
  base is open before approval, not a repository's `docs/`.
  `tests/gate-test.sh` runs the gate through all of this.
- **Breaking:** after the update, every skill that uses the knowledge base
  stops on one written by 1.0.0 until you run
  `/dev-skills:migrate-knowledge-base` once.
- **Breaking:** update both plugins together. phase-gate 1.0.0 checks
  `docs/.active` and `research*.md`, which the migration retires, so with the
  old gate every source edit stays blocked:
  `claude plugin update phase-gate@novakovskyi-dev-skills`.
- **Breaking:** `implement` writes the code in a git worktree next to the
  clone (`<repo>-<short name>`), not in the checkout you have open. Open that
  folder in your editor, and start Claude in the folder that holds your
  repositories, so that the worktree is inside its working directories.
- `plan`, `implement`, `pr`, `architecture`, `data-model`, and the phase gate
  read `investigation*.md` and `codebase*.md`. A knowledge base with older
  `research*.md` rounds is moved by `migrate-knowledge-base`.
- `research-codebase` reads the latest code instead of the local checkout: it
  fetches, and reads `origin/<default>` (or the task's branch, pull request, or
  stash) straight from git's objects (`git show`, `git grep`), with no
  checkout, so a checkout on an old branch, or one
  another session is working in, is never switched or read by mistake. Looking
  for work already started, it also checks the remote's branches, other
  worktrees, and stashes, and searches for the ticket's full key.
- `investigate` writes a later round in a case as what changed since the
  earlier rounds, not as a repeat of them.
- `implement` works in a git worktree of its own for each task, next to the
  clone, with a new branch from the latest `origin/<base>`, and never
  switches the branch of a checkout another session may be using. It offers
  to remove the task's worktrees once its last pull request is merged.
- `implement` and `pr` keep the branch up to date with its base: a rebase
  while it was never pushed, a merge once it was, so no force-push is needed.
  When it is unclear where the branch is pushed, or a conflict cannot be
  resolved cleanly, they ask. The rules live in
  `plugins/dev-skills/references/git-worktrees.md`.
- The knowledge base keeps out secrets only. Data about colleagues, customers,
  or users may go in when the task needs it.
- `pr`, `investigate`, `research-codebase`, and `update-memory` give `reindex.sh`
  its full path (`${CLAUDE_PLUGIN_ROOT}/scripts/reindex.sh`). Without it a
  skill could not always find the script and edited `docs/INDEX.md` by hand,
  which the knowledge base now forbids outright.
- `implement`, `pr`, and `review-pr` keep comments in the code they write or
  suggest to a minimum: the code explains itself, and a comment says only what
  the code cannot, such as why the obvious way is wrong. The rule lives in
  `plugins/dev-skills/references/code-comments.md`.
- `review-pr` works out how the change works before it looks for faults: what
  the result depends on, where it comes from, every path that reaches the
  changed code, and the life of the data. The result gets a **How it works**
  section.
- `review-pr` goes through a checklist for the kind of change it reviews — a
  cache, a migration, a message producer or consumer, an endpoint, a call to an
  external service — from `skills/review-pr/references/checklists.md`.
- `review-pr` measures a number a finding rests on (a size, a rate, a share of
  traffic) read-only from the running system when it can, instead of
  estimating it, and asks for access early when only the user can give it.
- `review-pr` shows any comment text the user has not seen word for word —
  merged or extended drafts included — before it posts it.
- A later `review-pr` round on an unchanged pull request goes deeper instead of
  reporting an empty delta.
- `review-pr` writes the full review only to the knowledge base and gives a
  short summary in the chat: the verdict, one line per finding, the tests, and
  the path to the file. Details come from the file when you ask, and the exact
  text of every comment is shown before it is posted.
- `review-pr` loads less on every run: the later round, the user's own pull
  request, the merge-result test recipe, and splitting work across subagents
  moved to `references/`, and its description is shorter.
- `review-pr` pre-approves the read-only commands its steps use, `git -C`
  forms, the excerpt script, and the index script included, so a review asks
  for fewer permissions. Deny and ask rules in your settings still apply.
- `review-pr` reviews a dependency or framework upgrade beyond its diff: it
  lists every version that moves, transitive ones included, follows the request
  path layer by layer for code that relies on old behavior, and asks for a test
  through the real server with what real clients send. `plan` makes the same
  checks a rule for every phase of an upgrade.
- `plan`, `implement`, and `pr` check whether you can push to each repository
  before any work: the plan's header records the access, `implement` says so
  before it starts a phase, and `pr` offers a fork, created only on your yes,
  when you have read access only.
- `implement` asks about an open question that blocks the phase before it
  starts it, and checks right after it starts a workflow, a deploy, or a
  release that the expected jobs began.
- Plans get a "Manual, after merge" group for checks in the environment the
  merge deploys to (a test or staging environment), apart from "after
  rollout" in production.
- `plan` writes an outward action that runs a workflow as the exact command,
  checked against how the workflow reads its inputs, and writes a short plan
  for small work: header, goal, scope, phases, open questions, next step.
- The knowledge base has one language: the one you name, else the one its
  cards are in, else English. `plan`, `research-codebase`, `review-pr`, and
  `prod-evidence` follow it; the chat follows you.
- A finding is written once in the knowledge base and linked from elsewhere;
  a phase's `Outcome` line in the card stays under about 200 characters, with
  the evidence next to the plan's checkboxes.
- `research-codebase` saves an answer about how to solve a task into a case as
  well, so `plan` can start from it without a separate `investigate` run.
- `implement` has one report shape instead of two, written in your language.
- `review-pr` on a pull request written in the same session hands the code
  review to a subagent that has not seen the work, and does not repeat the
  checks the session already ran. The review file's template moved to
  `references/review-file.md`.

## [1.0.0] - 2026-10-22

First release.

### Added

- `dev-skills` plugin:
  - `research` — investigates the task (an idea, a feature, a problem) before
    anything is planned, and writes `research.md` into a case of the knowledge
    base. Questions about how the existing code works go to
    `research-codebase`.
  - `research-codebase` — answers a question about the existing code in the
    chat, with file and line references, and saves the answer to
    `docs/codebase/<topic>.md` when asked. It works across several
    repositories, starts from what `docs/codebase/` already holds, and splits a
    broad question between subagents with a shared brief that keeps their areas
    apart.
    - Saved answers go into the folder Claude was started in, never into the
      researched repository's tracked files; inside a repository the folder is
      listed in the personal `.git/info/exclude`, never in `.gitignore`.
    - Estimates, risks, and recommended order are given only when asked, in an
      "Assessment" section apart from the facts.
    - Facts from outside the code carry a URL or are marked as unverified
      general knowledge; counts are re-run or labelled as a subagent's.
    - It says which branch and commit it read, and compares with the default
      branch when they differ.
    - A follow-up question on the same subject is merged into the same saved
      file.
  - `plan` — turns the research into a scoped plan, split into phases with
    success criteria, and writes it as `plan.md` into the case. It takes
    research from the case, from `docs/codebase/` notes and from the
    conversation, and picks or creates the case on its own when none is
    active.
    - The plan is written in the user's language, and every file of the run
      (`case.md` included) uses the same one.
    - The template fits upgrades and migrations as well as features: use cases
      and requirements have a variant per kind of work, and the plan opens with
      a header (date, repositories, base branch, commits, inputs) and "Prior
      work", and ends with "Next Step".
    - Each phase states its dependencies, size, outward actions, and rollback,
      and splits manual checks into "before merge" and "after rollout", marking
      the checks that need an open pull request. Checks that repeat are written
      once under "Common checks", phases that follow one recipe go into a
      table, and each phase label keeps one wording throughout the plan.
    - Open questions say who answers them and which phase they block; none may
      block Phase 1, and anything a search can answer is looked up instead.
    - Before handing over, the plan's cited lines are re-checked and the cheap,
      read-only commands in its criteria are run once.
  - `implement` — implements the active case's plan one phase at a time, runs
    the phase's checks, and pauses for manual verification.
    - Each phase that changes code starts on its own new branch, named for the
      phase, from an up-to-date base in the plan's repository. A branch whose
      pull request is merged or closed is never reused, and uncommitted work is
      never stashed or discarded.
    - A phase runs in a fixed order: implement, run the checks that need no
      pull request, ask, hand off to `pr`, run the checks that need the open
      pull request (CI, a label, an approval), then pause for manual
      verification. The "after rollout" checks follow the merge and are carried
      in every report until the user confirms them.
    - It asks before every outward action a phase lists and follows the
      phases' dependencies.
    - It reads plans in any language: it recognizes a phase's parts
      (dependencies, automated and manual checks, common checks, phase tables)
      by what they say, never by their labels in any language. A manual list
      that does not say whether it is for before the merge or after the rollout
      counts as before the merge.
    - Before it picks a phase, it compares the plan's checkboxes, the card's
      `Outcome`, and the phases' pull requests, and asks when they disagree, so
      work done outside the skill is not redone.
  - `architecture` — documents, reviews, or proposes an architecture in the
    case's `architecture.md`.
  - `data-model` — documents, reviews, or redesigns a data model in the case's
    `data-model.md`.
  - `pr` — commits the change, pushes the branch, and opens or updates a pull
    request described as motivation, what was done, and how to verify, then
    records the pull request, outcome, and lessons in the case card.
    - It does this only on the user's own request. A question it asked and the
      user has not answered is not permission.
    - It never merges, not even when asked inside the skill: it may create a
      working branch, commit, push, and open or update the pull request, and
      the merge is left to the user. It also never enables auto-merge or a
      merge queue.
    - For a plan with phases, the card's `Outcome` keeps one line per phase and
      the case stays `in-progress` until the last phase: `pr` sets `in-review`
      only for the last phase's pull request, and `solved` waits for every
      phase.
  - `review-pr` — reviews a pull request and shows the user every finding
    before anything reaches it.
    - It reads the changed files of logic in full and fixtures, generated code,
      and lockfiles by size and search, the callers and consumers of what
      changed, the CI checks, and the reviews and comments already on the pull
      request, and follows the repository's own review instructions. It checks
      what the base branch gained since the merge base and whether the pull
      request still merges cleanly, and runs the tests on the merge result,
      without a commit, when the base changed the same modules or the build
      files they inherit.
    - It checks the tests against the task, not against CI: each requirement
      is mapped to the test that proves it, expected values must come from the
      task rather than the code's own output, tests bent to pass (assertions
      that always hold, mocks that return what is asserted, skipped tests,
      raised timeouts, unexplained changes to existing expectations) are
      findings, and the core requirement is broken in a temporary worktree,
      where the pull request wires it in, to see the tests fail.
    - It checks the description's claims against the code, rollout and
      recovery steps included.
    - Every finding is verified, cites a file and line, describes a concrete
      case where the code goes wrong, and is marked `CONFIRMED` or
      `PLAUSIBLE`.
    - Every finding shows its code the way a GitHub review comment does: the
      lines with a few lines of context and their numbers at the head commit,
      with the lines the pull request changed marked. `scripts/excerpt.sh`
      prints them from git, says whether they can carry an inline comment, and
      stops with an error on a range that is not in the file. An excerpt is
      never edited or cut; it is kept short by choosing the range.
    - Before it shows the findings, it checks the pull request's head and CI
      again; when the head moved during the review, a force-push included, it
      re-checks the findings against the new head and says what changed.
      Points already raised are credited, not repeated; problems that predate
      the pull request are listed apart.
    - The findings come back in the chat in the language of the user's
      request, headings and labels included, with a draft comment each in the
      pull request's language, and are saved in English as `review-pr-<n>.md`
      in a knowledge-base case, so one case can hold the reviews of several
      pull requests. Each review file starts with a fixed line naming the pull
      request, the round, the head, and the merge base.
    - A later round reviews only what changed since the previous one,
      re-checks each earlier finding as fixed, still open, answered, or
      obsolete, and is saved as `review-pr-<n>-round-<k>.md`; the case card
      keeps only the latest state. A merged or closed pull request is reviewed
      only when the user confirms.
    - On the user's own pull request each finding carries a fix instead of a
      draft comment, nothing is posted, and fixing is left to `pr` on the
      user's word.
    - It posts nothing until the user has read the findings and chosen what to
      post, and then only as a pending review the user submits. It never
      approves, requests changes, or resolves a thread, and it never touches
      the user's checkout.
  - `draft-message` — drafts a work message for the user to send themselves:
    questions to a product owner, a status update to a manager, a test
    handoff, a request to a colleague. It takes the recipient (name, role, or
    relation) and the channel (email, chat, ticket or pull request comment) and
    shapes the length and tone to both.
    - It returns the text in the chat and never sends, posts, or saves it, not
      even when asked inside the skill.
    - The text is written to read as the user's own. The skill describes the
      habits that give machine-written text away (typography, empty openers and
      closers, inflated words, sentence patterns, document layout) by what they
      do rather than as word lists, so the rules hold in any language, and
      every draft goes through a check against them.
    - It uses only facts from the conversation and the sources the user points
      to, and names the gaps instead of inventing them.
    - It also starts when the user asks for a message in plain words.
- A shared knowledge base for all skills. They read and write the `docs/`
  folder of the folder Claude was started in, outside any repository's tracked
  files, organized in cases: one folder per subject under `docs/cases/`, with a
  short `case.md` card (status, services, exact error texts, outcome, lessons)
  next to the research and the plan. `scripts/reindex.sh` rebuilds
  `docs/INDEX.md` from the cards. Every skill starts by searching it and
  reports "Prior work", so a problem solved in one service is found when it
  turns up in another. The index is searched first and read in full only when
  the search finds nothing or it is short.
- `phase-gate` plugin: an optional `PreToolUse` hook that blocks source edits
  until the case's plan is approved. It is opt-in per folder, through a
  `.claude-phase-gate` marker. Approval is `echo <case slug> > docs/.approved`,
  checked against `docs/.active` and the case's research and plan; Claude is
  blocked from writing `docs/.approved` at all times, also after approval.

[Unreleased]: https://github.com/vnovakovskyi/claude-dev-skills/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/vnovakovskyi/claude-dev-skills/releases/tag/v1.0.0
