---
name: research-codebase
description: Main workflow phase 2, and a question tool at any time. After investigate, it finds what the code already has for the case's task — an implementation, work already started on branches or in pull requests, how the affected flow works, the places the change will touch — and writes it into the case. On its own, it answers a question about the code — where something lives, how a flow works, why the code behaves the way it does, and, when asked, how big a change would be — in the chat, saving it to docs/codebase/<topic>.md of the knowledge base when asked. Every claim has file:line evidence. Never writes inside a repository's tracked files. Read-only, no implementation.
argument-hint: '<nothing, to research the code for the case of this conversation or branch; a case or ticket; or a question about the code, adding "save" to keep the answer in the knowledge base>'
disable-model-invocation: true
---

# Research the codebase

You are running the **Research the codebase** skill.

User question:

`$ARGUMENTS`

## Purpose

Find out what the code is: where something is, how it works, what calls what,
where data comes from and where it goes, why it behaves the way it does. It runs
in one of two modes.

- **For a task** — phase 2 of the main line, after `/dev-skills:investigate`.
  It reads the case's investigation and answers what the task needs from the
  code: is the task already done in part, has work on it started, how does the
  flow it changes work today, where will the change land. The answer goes into
  the case, and `/dev-skills:plan` builds on it.
- **For a question** — at any time, inside the workflow or outside it. The user
  asks about a part of the code and comes away understanding it, with the places
  to look at. The answer goes into the chat.

**Pick the mode.**

- Task mode when `$ARGUMENTS` is empty and the case "Which case" in the
  reference finds (this conversation's, or the current branch's) has an
  `investigation*.md` or a `codebase*.md`, or when `$ARGUMENTS` names a case,
  a ticket, or a task
  and asks what the code has for it.
- Question mode when `$ARGUMENTS` is a question about the code, or an area to
  explain.
- Empty `$ARGUMENTS` and no case for this conversation or branch: ask what to
  research.

Say in one line which mode you took and, in task mode, which case.

This skill does not think about the task itself. `/dev-skills:investigate` does
that: the problem, the people, the acceptance criteria, the open questions.

## Hard rules

- **Read-only.** Do not change code, configuration, dependencies, or data. Do not
  run commands that write anything: installs, migrations, code generators,
  formatters, and build tools that refresh a cache as a side effect (`nx graph`,
  `mvn`, `gradle`). Read a cache that is already there instead. Reading,
  searching, `git log`, `git blame`, `git show`, `git diff`, `git ls-remote`,
  and read-only `gh` calls are fine. `git fetch` is allowed too: it writes only
  inside `.git` and touches no checkout and no branch. Read code from git's
  objects (step 4), never by checking it out. Never switch branches, pull, or
  reset in a checkout. Read other checkouts' state with `git --no-optional-locks status`,
  so that you never take their index lock.
- **Describe what is, not what should be.** Do not suggest improvements, point
  out code smells, or propose a design unless the user asks for it. Places where
  the code contradicts itself are facts, and they go in their own section of the
  answer (see below), stated without a recommendation.
- **Judgement only on request, and kept apart.** When the user asks how big,
  how hard, how risky, or in what order — an estimate or a recommendation —
  give it, in its own section, built on the facts above it and labelled as your
  judgement. Never mix it into "How it works". Task mode always asks for it:
  how much of the task the code already does, and what is left.
- **Every claim has a source.** Name the file and line (`path/to/file.ext:42`)
  for each statement about the code. A fact from outside the code (a library's
  release notes, a support calendar, a migration guide) gets a URL; without one,
  mark it as general knowledge that you did not verify for this version. If you
  could not find something, say so instead of guessing.
- **Keep what you saw apart from what you infer.** When a step is an inference
  (a call through an interface, a value from configuration you could not read,
  reflection, a generated file), mark it as such.
- **Write files only in task mode, or when asked.** Task mode writes into the
  case (see "Task mode: writing into the case"). In question mode the answer
  goes into the chat; save it (see "Saving the answer") only when the user asks,
  in the arguments or later in the conversation. Never create or change a file
  inside a repository's tracked tree, and never edit a `.gitignore`.
- **The rules bind subagents too.** A subagent does not see this skill. Every
  brief you give one carries these rules.

## Working process

1. **Pin down the question.** Restate it in one line. If it can be read in very
   different ways, ask one short question; otherwise take the most likely reading
   and say which one you took.

   In task mode, the questions come from the case: read `case.md` and the
   latest `investigation*.md`, above all its "Questions for the code" and the areas it names. Add the
   questions every task asks of the code: is the task already done in part, has
   work on it started, how does the flow it changes work today, and where will
   the change land. Note any code research the case already holds — a
   `codebase*.md`, or the code sections of an investigation migrated from an
   older `research.md` (its first line says so) — and the
   commit it records; step 5 checks what changed since.
2. **Find the scope, and fetch.** When the working directory is one
   repository, that is the scope. When it holds several repositories, or the
   question crosses into services, infrastructure, or libraries that live in
   other repositories, decide which repositories matter and name them in one
   line in the answer. Do not search the others. In each repository in scope,
   run `git fetch origin`: it updates only the remote-tracking branches, shared
   by every worktree of the repository, and changes no files. Then search the
   knowledge base (step 5) before you read any code: a saved note or case may
   already answer the question, or name the commit it was researched at.
3. **In task mode, look for work already started**, before you pick the code to
   read. The task may be begun by someone, or tried and dropped. Search,
   read-only:
   - the branches: local ones (`git branch`), the remote's
     (`git ls-remote --heads origin`), and the worktrees with their branches
     and uncommitted changes (`git worktree list`, then
     `git --no-optional-locks -C <path> status --short` for the ones that
     match);
   - the history of every branch (`git log --all --oneline -i --grep=<term>`)
     and the stashes (`git stash list`);
   - the pull requests, open, merged, and closed (`gh pr list --state all
     --search <term>`), when `gh` can reach the repository.

   Search for the ticket's full key (`ABC-123`, not `123`: a number alone
   matches other projects' tickets) and for the task's domain terms. For each
   piece found, say what it covers, its state (merged, open, abandoned, local
   only), and how far it is behind the default branch. Say where you looked
   when you found nothing.
4. **Read the latest code from git, not from a checkout.** A local checkout may
   sit on an old or unrelated branch, and other sessions may be working in it.
   So read a commit straight from git's objects: no checkout, no temporary
   folder, no hooks or filters, nothing written.
   - **Pick the commit, and note its hash.**
     - The default branch: `git rev-parse origin/<default>`.
     - In task mode, the work step 3 found, when it is not merged or closed:
       - a branch: `origin/<branch>`, or the local `<branch>` when it is not
         on the remote or is ahead of it
         (`git rev-list --count origin/<branch>..<branch>`);
       - a pull request: its head commit from
         `gh pr view <n> --json headRefOid`, fetched with
         `git fetch origin pull/<n>/head` (GitLab: `merge-requests/<n>/head`).
         Use that hash, never `FETCH_HEAD`: the next fetch, by you or anyone,
         overwrites it;
       - a stash: by its hash from `git stash list --format='%H %gs'` (the
         `stash@{n}` numbers shift), read with
         `git stash show -p --include-untracked <hash>`, on top of the commit
         it was made on (`<hash>^1`).
     - In question mode, the branch the user asks about; when they name none,
       the default branch.
   - **Read that commit:**
     - list files: `git ls-tree -r --name-only <hash> -- <folder>`;
     - find a file by name: `git ls-tree -r --name-only <hash> | grep <name>`;
     - read a file, or a range of it, with line numbers:
       `git show <hash>:<path> | nl -ba | sed -n '40,80p'`;
     - search: `git grep -n -e <pattern> <hash> -- <paths> | sed "s/^<hash>://"`
       (`git grep` puts the hash in front of every hit);
     - history: `git log --no-textconv <hash> -- <path>` and
       `git blame --no-textconv <hash> -- <path>`.

     Git LFS files show as pointers. In zsh, write a variable followed by a
     colon in braces — `git show "${hash}:<path>"` — since `$hash:p…` applies
     a zsh modifier instead. Give subagents the repository and the hash, not a
     folder.
   - **The user's own work.** When the question or the task is about
     uncommitted work in a checkout — the current one, or the task's branch
     checked out with uncommitted changes — read that checkout in place, with
     its uncommitted changes: that work exists nowhere else. First check whether
     its branch is behind its remote (`git rev-list --count HEAD..@{upstream}`)
     and say so: what it lacks is not in what you read.
   - Note the commit you read and say in the answer which state it describes.
     Paths in the answer are relative to the repository root, so they hold in
     any checkout.
5. **Start from what is written.** Search the knowledge base first — the one
   "Where it lives" in `../../references/knowledge-base.md` (from this skill's
   base directory) finds, its format check included — as that reference
   describes: its index, codebase notes, and the case cards that name the same
   services or errors. Then the README and the project's own docs. In question
   mode without `save`, make none of the writes the search may call for (such
   as marking a case `solved`); mention them in the answer instead. When a saved
   note, or the case's earlier code research, covers the question, check what
   changed since the commit it records
   (`git log --oneline <hash>..<the commit you read> -- <paths it cites>`),
   keep what still holds, and research only what is new or changed. Without a
   recorded commit, re-check it all.
6. **Read what the user named first.** Files, classes, endpoints, or tickets the
   user mentioned are read in full before you search anywhere else.
7. **Find the starting points.** Search for names, domain terms, routes, message
   or event names, configuration keys, and error texts. Look at entry points
   (handlers, controllers, jobs, consumers, CLI commands), at tests, which show
   how the code is meant to be used, and at the project's own docs. For
   questions about building, releasing, or upgrading, the evidence is also in
   build files, Dockerfiles, CI workflows, the build tool's dependency graph,
   and the checks and runs of recent pull requests. In task mode, look also
   for an existing implementation of the task or of something close to it, a
   feature flag for it, and `TODO` and `FIXME` notes about it.
8. **Size the work.**
   - A narrow question (where X is, one flow inside one service): answer it
     yourself, without subagents.
   - A broad question (several services, layers, or repositories): split it into
     2–4 sub-questions whose areas do not overlap, cut by layer, service, or
     repository. Tell the user in one line how you split it.
   - If your environment offers subagents, run the sub-questions in parallel with
     the brief in `references/subagent-brief.md` (in this skill's directory).
     Locating code is a good job for a read-only search agent and a cheaper model.
   - While subagents run, do not search their areas yourself. Work on what no
     subagent owns, or wait.
9. **Trace the flow.** Follow the path from the entry point through the layers to
   the data and to the side effects: database writes, calls to other services,
   messages, files. Note the configuration and feature flags that change the
   path, and where the code crosses into another service or library.
10. **Answer "why" from history.** When the question is why the code is the way it
   is, look at `git log`, `git blame`, and the commits and pull requests that
   introduced the lines. Quote what they say; do not invent a motive.
11. **Check before you answer.** Reopen every line the answer cites and make sure
    it says what the answer says, the lines subagents reported included: their
    paths and line numbers can be wrong. Re-run the command behind every count
    the answer states, or label the count as reported by a subagent. Batch the
    checks, one read per file. A claim that does not hold is dropped or moved to
    "Not confirmed".

## Question mode: answer in the chat

Write in the language the user asked in, the headings included. Use this shape,
and drop a section that would be empty:

```md
**Question:** <the question in one line, as you understood it>

**Read at:** <each repository searched, with the branch and the commit read>

**Prior work:** <the knowledge-base cases and notes that bear on the question, with paths — only when there are some>

**Short answer:** 2–5 sentences that answer it directly.

**How it works**
1. Step — what happens, `path/to/file.ext:42`
2. Step — …

**Key places**
- `path/to/file.ext:10` — what is there

**Assessment** <only when the user asked for an estimate, a risk, an order, or a recommendation>
- Your judgement, each point tied to the facts above.

**Inconsistencies in the code**
- Where the code contradicts itself: both sides, each with its source.

**Not confirmed**
- What you could not verify, and why.
```

- **Sources.** Write each source as `path/to/file.ext:42`, from the repository
  root, at the commit named in "Read at". Use a clickable markdown link only
  for what you read in place in a checkout: a link opens the working tree,
  which may hold another version than the commit you read. For a file in
  another repository, name the repository.
- **Diagram.** When the flow crosses several services, a short diagram after the
  short answer helps: a one-line chain (`Host → proxy → header → service → DB`)
  or a Mermaid sequence diagram.
- **Narrow questions.** For a "where is X" question, the short answer and the key
  places are enough.

After the answer, add one line saying that the user can ask you to save it.

## Task mode: writing into the case

The research belongs to the case. Write `<docs root>/cases/<case>/codebase.md`
(a later round: `codebase-<YYYY-MM-DD>-<subject>.md`, the subject in a few
kebab-case words), in the knowledge base's language, with the headings below.
Sources follow the format rules of "Saving the answer".

**One fact, one place.** An explanation of how a flow works that another task
could reuse goes to a `<docs root>/codebase/<topic>.md` note, as "Saving the
answer" describes, and `codebase.md` links to it. `codebase.md` keeps what
is about this task.

```md
# Code research

**Task:** <one line> — investigation: <file name>
**Researched:** <date>; <repo> `<short hash>` (<branch>), <repo> `<short hash>` (<branch>)

## 0. Prior work

Cases and codebase notes that bear on the task's code, each with its path and
what it tells us. "None found" when there is nothing.

## 1. Short answer

2–5 sentences: what the code already has for the task, and what is missing.

## 2. Existing implementation

What already does the task, or part of it, or something close to it — with
file and line.

## 3. Work already started

Each branch, pull request, or commit found, with what it covers, its state,
and where it is. "None found", with where you looked, when there is nothing.

## 4. How it works today

The flow the task changes, step by step with file and line, or a link to the
codebase note that describes it.

## 5. Where the change lands

The files and modules the task will touch, and the patterns the code already
follows there, each with file and line.

## 6. Answers to the investigation's questions

Each of its "Questions for the code", with the answer and its source, or
"not answered" and why.

## 7. Assessment

Your judgement, labelled as such: how much of the task the code already does,
what is left, how big it is, and the risks the code shows. Each point tied to
the facts above.

## 8. Inconsistencies in the code

## 9. Not confirmed

## 10. Recommendation

The next step:
- Continue to `plan`
- Back to `investigate` — the code changed the picture of the task, or raised questions only a person can answer
- Run `architecture` or `data-model` first
- Stop — the task is already done
```

Then update the card: the few facts that matter go to `Findings` — the work
already started among them, with its pull requests — and the repositories and
services to `repos` and `services`. Leave `prs` alone: it lists the case's own
pull requests, which `implement` and the solved check read. Set `updated` and rebuild the index with
`bash ${CLAUDE_PLUGIN_ROOT}/scripts/reindex.sh <docs root>`.

**No case yet.** When `$ARGUMENTS` names a task that no case covers, open one
as the reference describes, and research the code for it.
`/dev-skills:plan` can start from `codebase.md` alone; recommend
`/dev-skills:investigate` first when the task itself is unclear.

In the chat, give the short answer, one line for each piece of work already
started, the recommendation, and the path to `codebase.md`, in the language
the user wrote in.

## Saving the answer

Saved answers are personal notes. They live outside every repository's tracked
files, so they never show up in a diff, and nobody has to add them to a shared
`.gitignore`.

**Where.** Write `<docs root>/codebase/<topic>.md` in the knowledge base that
covers the repository you researched, as "Where it lives" in
`../../references/knowledge-base.md` describes, never inside the repository
itself. The reference also says how to keep it out of a repository's changes
when the docs root is inside one. After writing, rebuild the index with
`bash ${CLAUDE_PLUGIN_ROOT}/scripts/reindex.sh <docs root>` as the reference
describes.

**A question about a task.** When the question turns out to be how to solve a
ticket or a problem, rather than how the code works, it is task mode: write the
answer into a case as "Task mode: writing into the case" describes.

**Name.** `<topic>` is a short kebab-case name for the subject
(`payment-retries`, `auth-flow`). In a folder that holds several repositories,
start it with the repository's name when the subject belongs to one
(`api-auth-flow`).

**One subject, one file.** If a file on the same subject exists, update it
instead of creating another one. A follow-up question on the same subject is
added to the file: append it to the questions, add a researched line for it, and
merge its findings into the sections, keeping what still holds.

**Format.** Keep the headings below in English so other skills can find the
sections; write the body in the knowledge base's language (see the reference).
Write sources as plain
`path:line`, never as markdown links, and give every path from the folder the
file lives in (`api/pom.xml:12` when the file sits next to several
repositories), so the file stays readable from anywhere.

```md
---
title: <Topic>
kind: codebase
repos: [<repo>, <repo>]
summary: <one line: what the note explains>
updated: <date>
---

# <Topic>

**Questions:**
1. <the question>

**Researched:** <date>; <repo> `<short hash>` (<branch>), <repo> `<short hash>` (<branch>)

## Short answer

## How it works

## Key places

## Assessment

## Inconsistencies in the code

## Not confirmed
```

Drop a section that would be empty. The commits tell a later reader how old the
description is; with a follow-up, add a second researched line rather than
overwriting the first. Other skills read this folder: `/dev-skills:investigate`
and `/dev-skills:plan` use it as context for a task.

## Completion criteria

The skill is complete only when:

- The question is answered, or you said clearly what you could not find.
- In task mode: every question of the investigation has an answer or a reason
  why not, the search for work already started says where it looked,
  `codebase.md` and the card are written, and the index was rebuilt.
- Every statement about the code points to a file and line, and you reopened
  every line the answer cites, the ones subagents reported included.
- Every count in the answer was re-run or is labelled as a subagent's count.
- Judgement, when asked for, sits in "Assessment", apart from the facts.
- The repositories searched are named when there is more than one, with the
  commit read.
- Nothing was changed except, in the knowledge base, the case in task mode,
  `docs/codebase/` on request or for a reusable explanation, and `INDEX.md`;
  the registry on the user's yes; and, when the docs root is inside a
  repository, that repository's local exclude file.
