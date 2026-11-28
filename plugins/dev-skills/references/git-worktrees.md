# Branches, worktrees, and a fresh base

Several sessions may work at once, each on its own task. They share every
clone on the machine, so a session that switches the branch of a checkout
pulls the floor from under any other session working there. Skills that create
or update a working branch (`implement`, `pr`) follow these rules. Skills reach
this file as `../../references/git-worktrees.md` from their own base directory.

A git worktree is one more working folder of the same clone, with its own
branch checked out. All worktrees of a clone share its branches and its
remote-tracking branches (`origin/*`): one `git fetch` updates them for all,
and changes no files.

## A worktree of its own for every task

- **Never switch the branch of a checkout you did not create for this task.**
  No `git switch`, `git checkout <branch>`, `git pull`, or `git reset` there.
  Read it, and work in a worktree of your own.
- **The session already runs in one.** When the working directory is a linked
  worktree (`git rev-parse --git-dir` differs from `--git-common-dir`) made for
  this task — its branch is new, or the case's card lists it — work there.
- **Otherwise add one** from the fresh base:

  ```bash
  git -C <clone> fetch origin <base>
  git -C <clone> worktree add -b <branch> <path> origin/<base>
  ```

  `<path>` sits next to the clone: `<clone's parent>/<repo>-<short name>`, the
  short name from the ticket key or the subject (`mono-fs-2136`), never an
  existing folder. When your environment can move the session into a
  worktree, do so; otherwise run every command in it with absolute paths and
  `git -C <path>`.
- **Continue a branch in its own worktree.** When the branch exists, find its
  worktree (`git worktree list`) and work there. When it has none, add one for
  it (`git worktree add <path> <branch>`), never by checking it out in a shared
  checkout.
- **Tell the user** the worktree's path, its branch, and the base commit.
- **Clean up only on a yes.** When a branch's pull request is merged or closed
  and its worktree has no uncommitted changes, offer to remove it
  (`git worktree remove <path>`). Never remove a worktree with uncommitted
  changes, or one another session may be using.

## Keep the branch up to date with its base

The base moves while you work. A branch that falls behind conflicts when its
pull request is opened, and its checks prove less.

**When:** at the start of every run on an existing branch, before a branch is
pushed, and before a pull request is opened or updated.

1. `git fetch origin <base>`, then count what the branch lacks:
   `git rev-list --count HEAD..origin/<base>`. Zero: nothing to do.
2. Bring it in:
   - **Never pushed** (`git ls-remote --heads origin <branch>` prints nothing):
     `git rebase origin/<base>`.
   - **Already pushed:** `git merge --no-edit origin/<base>`. A rebase would
     need a force-push, which only the user may ask for.
   - **Stacked** on another branch whose pull request is not merged yet:
     update from that branch instead. Once it is merged, update from the base.
3. **A conflict:** resolve it only when both sides are clear and the
   resolution keeps what each meant; then run the checks that cover the
   conflicted files. Otherwise abort (`git rebase --abort` or
   `git merge --abort`), show the user the conflicting files and the commits on
   both sides, and ask. Never drop one side to make a conflict go away.
4. When the update changed files the branch touches, run the automated checks
   again before you push.
5. Say what happened in one line: how many commits came in, rebase or merge,
   and the result of the checks.
