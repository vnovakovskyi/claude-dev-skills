# Claude Dev Skills

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A [Claude Code](https://code.claude.com) plugin that makes Claude understand the
task and the code before it writes any, plan the work, and then turn the
finished work into a pull request.

```text
investigate → research-codebase → plan → implement → pr
```

Each step is a command. `investigate`, `research-codebase`, and `plan` write a
document into the knowledge base, a `docs/` folder next to your repositories,
so you can read it, correct it, and decide when to move on. `implement` then builds the plan one phase at a time.

## Requirements

- **Claude Code.** The shell commands on this page and in the docs use the
  `claude` command. If you have only the desktop app, `claude` is not on your
  `PATH`; install it with
  `curl -fsSL https://claude.ai/install.sh | bash`.
- **The GitHub CLI.** `pr` and `review-pr` open, update, and read pull
  requests with [`gh`](https://cli.github.com), so they work with GitHub only.
  Other skills use it too, to look up pull requests or check push access.
  Install `gh` and sign in with `gh auth login`.
- **`jq`, for the optional gate.** Only `phase-gate` uses it; see
  [Optional: a hard gate](#optional-a-hard-gate).

## Install

In a Claude Code session:

```text
/plugin marketplace add vnovakovskyi/claude-dev-skills
/plugin install dev-skills@novakovskyi-dev-skills
```

Type `/` and the commands appear as `/dev-skills:investigate`, `/dev-skills:plan`,
and so on. The plugin adds skills only: no hooks, no servers.

From a shell, the same two commands start with `claude plugin` instead of
`/plugin`. Once installed, the plugin is also there in the desktop app and the
VS Code extension on the same machine.

## Stay up to date

You keep the version you installed until you update it. Pick one of two ways
not to miss a release.

**Turn on auto-update (recommended).** Run `/plugin`, open the **Marketplaces**
tab, select `novakovskyi-dev-skills`, and choose **Enable auto-update**. Claude
Code then fetches new versions on its own and tells you when one is ready.

**Or watch the releases.** On the
[repository page](https://github.com/vnovakovskyi/claude-dev-skills), click
**Watch → Custom → Releases**. GitHub emails you when a version comes out, and
you update by hand:

```bash
claude plugin marketplace update novakovskyi-dev-skills
claude plugin update dev-skills@novakovskyi-dev-skills
claude plugin update phase-gate@novakovskyi-dev-skills
```

Update both plugins together when you use the gate: they share one version,
and the gate reads the knowledge base the way the skills of the same version
write it.

Then start a new session, or run `/reload-plugins` in an open one. When the
new version changed the knowledge-base format, the skills say so and stop. Run
`/dev-skills:migrate-knowledge-base` after every update: it brings your
knowledge base along, however many versions behind it is, and tells you what
changed in the skills since you last ran it.

`claude plugin list` shows the version you have, and
[CHANGELOG.md](CHANGELOG.md) says what changed in each one.

Want a change before it is released? See
[docs/unreleased.md](docs/unreleased.md).

## Skills

| Command | What it does | Writes |
|---|---|---|
| `/dev-skills:investigate` | Works out the task — a ticket, a request in the chat, an idea, a problem — before its code is looked at, starting from what earlier cases already found. | `investigation.md` and `case.md` in a case |
| `/dev-skills:research-codebase` | Without a question, finds what the code already has for the task: an implementation, work already started on branches or in pull requests, where the change will land. With a question, explains the existing code: where something is, how it works, why it behaves that way. | `codebase.md` in the case; for a question, the chat, and `docs/codebase/<topic>.md` in the knowledge base when you ask |
| `/dev-skills:plan` | Turns the investigation and the code research into a scoped plan, split into small phases with success criteria. | `plan.md` in the case |
| `/dev-skills:implement` | Implements one phase of the plan on its own branch, in a worktree of its own so parallel sessions never collide, keeps the branch up to date with the base, runs its checks, hands off to `pr` when you agree, and pauses for your verification. | code |
| `/dev-skills:architecture` | Optional. Documents, reviews, or proposes an architecture. | `architecture.md` in a case |
| `/dev-skills:data-model` | Optional. Documents, reviews, or redesigns a data model. | `data-model.md` in a case |
| `/dev-skills:pr` | Commits the change, pushes the branch, and opens or updates the pull request. It never merges; that is yours. | the pull request; the outcome in the case |
| `/dev-skills:review-pr` | Reviews a pull request: the whole change, its consumers, the description's claims, and whether the tests prove the task. Gives you a short summary in the chat and saves the full review, every verified finding with a draft comment (a fix on your own pull request), in the knowledge base. Posts only what you choose, as a pending review you submit yourself. A later round reviews only what changed. | a summary in the chat; `review-pr-<n>.md` in a case |
| `/dev-skills:draft-message` | Drafts a message to a colleague, a product owner, a manager, or testers, in the channel you name, written the way a person writes. Checks every fact in it against its source first. It never sends it. | the chat |
| `/dev-skills:prod-evidence` | Measures a number in the running system instead of estimating it — a size, a rate, a share of traffic, how full a store is — read-only, from metrics, logs, and the store's own statistics, with the source of every value. | the chat; `evidence-<date>-<subject>.md` in a case |
| `/dev-skills:update-memory` | Keeps what a session learned: goes through the conversation and writes each decision, finding, lesson, correction, and follow-up once, to the knowledge base, Claude's memory, or your project's own notes. `refresh` corrects what went stale; `optimize` tidies the stores up. Never commits or posts. | the knowledge base, memory, your notes |
| `/dev-skills:migrate-knowledge-base` | Brings a knowledge base written by an older version up to the current format, across several versions at once, and tells you what changed in the plugin since you last ran it: shows every change first, backs the knowledge base up outside your repositories, and applies the steps on your yes. Never deletes knowledge. | the knowledge base |

All of them run only when you type the command, except `pr`, `review-pr`,
`draft-message`, `prod-evidence`, and `update-memory`, which also start when you
ask for a pull request, a review, a message, a measurement, or to save what
matters in plain words.

## How to use it

Run Claude Code in the folder that holds your repositories (the knowledge base
and `implement`'s worktrees sit next to them):

```text
/dev-skills:investigate <the task in your own words, or a ticket key or link>
/dev-skills:research-codebase
/dev-skills:plan <what should be planned>
/dev-skills:implement
/dev-skills:pr
```

`investigate`, `research-codebase`, and `plan` never write code. `implement` does one phase of the plan,
runs that phase's checks, and waits for you before it starts the next one. The
step from planning to coding is always yours to take.

To understand the existing code, ask `research-codebase` about it at any point:

```text
/dev-skills:research-codebase <question about the code>
```

It answers in the chat with the files and lines to look at. It changes nothing
in your checkout: it fetches, and reads the latest code straight from git, or
your checkout in place when you ask about your own uncommitted work. Add `save`
to keep the answer in `docs/codebase/` of the knowledge base, where
`investigate` and `plan` read it later. It never lands in the repository's
changes.

The knowledge base is a `docs/` folder next to your repositories. When you
have more than one — say, work and private — list them in
`~/.claude/dev-skills.json`, and each task uses the one that covers its
repository, wherever you started Claude. See
[docs/workflow.md](docs/workflow.md#the-knowledge-base).

`pr` describes the work in three parts — motivation, what was done, how to
verify — and never credits an AI tool in the commits or in the pull request. It
targets the default branch; name another one to target that instead, for example
`/dev-skills:pr dev`. A branch that does not exist yet is created.

The details are in [docs/workflow.md](docs/workflow.md).

## Optional: a hard gate

The pauses above are instructions that Claude follows. If you want source edits
to be blocked for real until you approve the plan, install the second plugin:

```text
/plugin install phase-gate@novakovskyi-dev-skills
```

It is a hook, it needs `jq`, and it does nothing until you opt a project in. See
[docs/phase-gate.md](docs/phase-gate.md).

## Uninstall

```text
/plugin marketplace remove novakovskyi-dev-skills
```

This removes the marketplace and both plugins. Files the skills wrote into your
projects are left untouched.

## More

- [docs/workflow.md](docs/workflow.md) — how the workflow keeps Claude from
  coding too early, and what each skill writes
- [docs/phase-gate.md](docs/phase-gate.md) — the optional hard gate
- [docs/unreleased.md](docs/unreleased.md) — running `dev`, a branch, or your
  own clone before a release
- [CHANGELOG.md](CHANGELOG.md) — what changed in each version
- [CONTRIBUTING.md](CONTRIBUTING.md) — how to propose a change
- [claude-writer-skills](https://github.com/vnovakovskyi/claude-writer-skills) —
  sibling skills for reviewing articles and drafts

## License

Licensed under the [MIT License](LICENSE): free to use, copy, modify, and
distribute for any purpose, including commercial use. © 2026 Vadym Novakovskyi.
