# Branches, worktrees, and a fresh base

Several sessions may work at once, each on its own task, in the same clones.
A session that switches the branch of a checkout another session works in
pulls the floor from under it. `implement` and `pr` follow these rules; they
reach this file as `../../references/git-worktrees.md` from their own base
directory.

A git worktree is one more working folder of the same clone, with its own
branch checked out. All worktrees share the clone's branches and its
`origin/*`: one `git fetch` updates them for all and changes no files.

## Whose checkout it is

- **Yours:** a worktree you made for this task, a worktree the environment
  made for this session, and — for `pr` — the checkout that holds the user's
  own work for this change.
- **Not yours:** every other checkout, the shared clone included. Read it,
  never switch its branch, pull, reset, rebase, or merge in it.

When you are not sure, it is not yours: ask.

## A worktree per task

1. **The session already runs in a worktree** (`git rev-parse --git-dir`
   differs from `git rev-parse --git-common-dir`, both with
   `--path-format=absolute`). When its branch is the task's, work there.
   When the environment made it under a generated name, run
   `git fetch origin <base>`; if its tree is clean and
   `git log origin/<base>..HEAD` is empty, create the task's branch there
   (`git switch -c <branch> --no-track origin/<base>`); otherwise show the
   user its commits or changes and ask. A worktree of another task: go on to
   step 2.
2. **Otherwise add one** next to the clone:

   ```bash
   git -C <clone> fetch origin <base>
   git -C <clone> worktree add --no-track -b <branch> \
     <clone>-<short name> origin/<base>
   ```

   `<clone>` is the clone's absolute path, so the worktree lands next to it,
   not inside it. The short name comes from the ticket key or the subject
   (`shop-abc-123`), and the folder must not exist yet. Run every git and
   `gh` command of the task there — `git -C <worktree>`,
   `gh pr view <branch>` — `pr` included: the session's own folder may be
   the shared clone. Or move the session into the worktree when the
   environment can. `--no-track` keeps `origin/<base>` from becoming the
   branch's upstream; the first `git push -u` sets the right one.
3. **The next phase** gets a new branch the same way: in the task's worktree
   when its tree is clean and no other session may be working there,
   otherwise in a worktree of its own, `<clone>-<short name>-p<N>`.
4. **An existing branch.** Fetch it, then work in its worktree
   (`git worktree list`), or add one for it
   (`git worktree add <path> <branch>`). When it is checked out in a
   checkout that is not yours, ask.
5. **Tell the user** the worktree's path, the branch, and the base commit.
6. **Clean up only on a yes.** When the task's last pull request is merged or
   closed, offer to remove each of its worktrees that has no uncommitted
   changes — never the one this session runs in.

`git switch -c` and `worktree add -b` refuse a name that already exists. Never
use `-C` or `-B`, which would reset that branch: pick another name or ask.

## Keep the branch up to date

Before every push, and when `implement` continues an existing branch, bring
in what the base gained:

1. **Where is the branch pushed?** It is pushed when its upstream has the
   same name (`git rev-parse --abbrev-ref <branch>@{upstream}` prints
   `<remote>/<branch>`). An upstream with another name — such as
   `origin/main` from `git switch -c <branch> origin/main` — does not count.
   With no such upstream, look on every remote
   (`git ls-remote --heads <remote> refs/heads/<branch>`): no remote has it,
   it was never pushed; one or more do, ask the user which one is theirs
   before you go on.
2. **Clean tree first.** With uncommitted changes, `implement` only says how
   far behind the branch is and leaves the update to `pr`, which commits
   first. Changes that do not belong to the change: ask. Never stash on your
   own.
3. **Take in the branch's own remote** when it is pushed: `git fetch <remote>
   <branch>`, and when it has commits you lack (a suggestion applied on
   GitHub), `git merge --no-edit <remote>/<branch>`.
4. **Take in the base**, after `git fetch origin <base>`. For a branch
   stacked on another one whose pull request is still open, the base is that
   branch.
   - never pushed: `git rebase origin/<base>`;
   - pushed: `git merge --no-edit origin/<base>`. Never force-push unless the
     user asks.
   - When the branch below was squash-merged, rebasing a branch that was
     never pushed with `git rebase --onto origin/<base> <the lower pull
     request's head commit>` keeps only this branch's commits; a pushed one:
     ask.
5. **A conflict** you can resolve keeping what both sides meant: resolve it
   and run the checks for those files. Otherwise abort and show the user the
   files and commits on both sides.
6. Run the checks again when the update touched the branch's files, and say in
   one line what came in, how, and how the checks went.
