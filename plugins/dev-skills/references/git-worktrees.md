# Branches, worktrees, and a fresh base

Several sessions may work at once, each on its own task. They share every
clone on the machine, so a session that switches the branch of a checkout
another session is working in pulls the floor from under it. Skills that
create or update a working branch (`implement`, `pr`) follow these rules.
Skills reach this file as `../../references/git-worktrees.md` from their own
base directory.

A git worktree is one more working folder of the same clone, with its own
branch checked out. All worktrees of a clone share its branches and its
remote-tracking branches (`origin/*`): one `git fetch` updates them for all,
and changes no files.

## Which checkouts are yours

- **Yours:** the worktree you created for this task, a worktree the
  environment created for this session, and the checkout that holds the
  user's own work for this change — committed or not — when the user asked you
  to turn that work into a pull request (`pr`).
- **Not yours:** every other checkout — the shared clone, another task's
  worktree. Never switch its branch, pull, reset, rebase, or merge in it. Read
  it, and work in a worktree of your own.

## One worktree per task

- **Is the session already in one?** It is in a linked worktree when
  `git rev-parse --absolute-git-dir` differs from
  `git rev-parse --path-format=absolute --git-common-dir` (compare the absolute
  forms: the plain ones differ in a subfolder of the main clone too). When that
  worktree was made for this task — its branch is new, or the case's card
  lists it — work there.
  - A worktree the environment made for the session may start from an old
    local branch, with commits that were never pushed, under a generated
    name. Before the first commit of your own, when its tree is clean and its
    branch was never pushed, start it over from the fresh base under the name
    the skill asks for: `git fetch origin <base>`, then
    `git switch -C <name> --no-track origin/<base>`. A rebase would keep the
    stray local commits.
- **Otherwise add one** from the fresh base:

  ```bash
  git -C <clone> fetch origin <base>
  git -C <clone> worktree add --no-track -b <branch> <path> origin/<base>
  ```

  `<path>` sits next to the clone: `<clone's parent>/<repo>-<short name>`, the
  short name from the ticket key or the subject (`mono-fs-2136`), never an
  existing folder. When your environment can move the session into a
  worktree, do so; otherwise run every command in it with absolute paths and
  `git -C <path>`. `--no-track` keeps the base from becoming the branch's
  upstream: the branch gets its own upstream when it is first pushed
  (`git push -u <remote> <branch>`).
- **The next phase of the same task** gets its new branch in the task's
  worktree, which is yours: when the worktree has no uncommitted changes,
  `git -C <path> fetch origin <base>` and
  `git -C <path> switch -c <branch> --no-track origin/<base>`.
- **Phases at the same time.** A phase that runs while another phase of the
  task holds the task's worktree — a parallel phase, or review fixes on an
  earlier phase — gets a worktree of its own, `<repo>-<short name>-p<N>`
  with the phase's number, and the same cleanup rules.
- **Continue an existing branch.** Fetch it from the remote it lives on (see
  step 1 below) first, so that a branch that exists only there, or that moved
  there, is known. Then:
  - it has a worktree of its own (`git worktree list`): work there;
  - it has none: add one (`git worktree add <path> <branch>`);
  - it is checked out in a checkout that is not yours (the shared clone, from
    before this rule): say so and ask the user whether to continue there, or to
    free it there so that you can add a worktree for it. Never switch that
    checkout yourself.
- **Tell the user** the worktree's path, its branch, and the base commit.
- **Clean up only on a yes, and never under yourself.** When the task's last
  pull request is merged or closed and its worktree has no uncommitted
  changes, offer to remove it (`git worktree remove <path>`). Never offer to
  remove the worktree the session is working in, or one another session may be
  using.

## Keep the branch up to date with its base

The base moves while you work. A branch that falls behind conflicts when its
pull request is opened, and its checks prove less.

**When:** at the start of every run on an existing branch, before a branch is
pushed, and before a pull request is opened or updated. Skip it while the base
does not exist on the remote yet (a base `pr` is about to create).

1. **Know where the branch is pushed.** Its remote is the one its
   configuration names (`git config branch.<branch>.remote`); without one,
   the first of `origin` and the other remotes (`git remote`) whose
   `git ls-remote --heads <remote> refs/heads/<branch>` prints a line — a
   branch on a fork lives on the `fork` remote. Use the full `refs/heads/`
   name: a bare `<branch>` also matches `feature/<branch>`. No remote has it:
   it was never pushed.
2. **Catch up with the branch's own remote first.** When it is pushed, fetch
   it; when the remote has commits the local branch lacks (an applied
   suggestion, GitHub's "Update branch"), bring them in:
   `git merge --ff-only <remote>/<branch>`, or, when both sides have new
   commits, `git merge --no-edit <remote>/<branch>`.
3. **Start from a clean tree.** Rebase and merge refuse to run over
   uncommitted changes, and `implement` does not commit: committing is `pr`'s
   job (its Step 2). So `implement` updates only when the tree is clean; with
   the phase's work still uncommitted, it says how many commits the branch is
   behind and leaves the update to `pr`, which commits first. When changes
   that are not the change's own remain, stop and ask; offer `--autostash` for
   the update, and use it only on the user's yes. Never stash on your own.
4. **Count what the branch lacks:** `git fetch origin <base>`, then
   `git rev-list --count HEAD..origin/<base>`. For a branch stacked on another
   branch whose pull request is not merged yet, count against that branch
   instead: fetch it from its remote and use `<remote>/<lower>`, or the local
   `<lower>` when it was never pushed. Zero: nothing to do.
5. **Bring it in:**
   - **Never pushed:** `git rebase origin/<base>` (stacked: rebase onto the
     lower branch's ref from step 4).
   - **Already pushed:** `git merge --no-edit origin/<base>` (stacked: merge
     the lower branch's ref from step 4). A rebase would need a force-push, which only the
     user may ask for.
   - **The branch below was squash-merged** (its pull request is merged, and
     its commits are not in the base as such): before the first push,
     `git rebase --onto origin/<base> <the lower branch's last commit>` replays
     only this branch's commits — take that commit from the lower pull request
     (`gh pr view <lower pr> --json headRefOid`), since the merged branch may
     be deleted or lag behind; once pushed, a merge will conflict on every
     file the lower branch touched, so ask the user before you go on.
6. **A conflict:** resolve it only when both sides are clear and the
   resolution keeps what each meant; then run the checks that cover the
   conflicted files. Otherwise abort (`git rebase --abort` or
   `git merge --abort`), show the user the conflicting files and the commits on
   both sides, and ask. Never drop one side to make a conflict go away.
7. When the update changed files the branch touches, run the automated checks
   again before you push.
8. Say what happened in one line: how many commits came in, from where, rebase
   or merge, and the result of the checks.
