# Knowledge-base migrations

Every change to the knowledge-base format gets a section here: the format it
moves from and to, the plugin version that brought it, the steps, and what to
tell the user. `/dev-skills:migrate-knowledge-base` runs the sections in order,
from the knowledge base's format up to the current one, so a knowledge base
several versions behind moves one format at a time.

Rules for every step:

- **Idempotent.** Running a step again on a knowledge base it already moved
  changes nothing. Check before you change.
- **Knowledge is never deleted.** Rename, move, and edit; a file that would be
  overwritten by a rename is kept, and both are reported. Only a pointer file
  that holds no knowledge (such as `.active`) may be removed, and only on the
  user's yes.
- **Links follow renames.** After renaming a case's file, update the
  references to it — by its case path, or by its bare name inside its own
  case — everywhere in the knowledge base; a project's own file of the same
  name is not one of them. A migration marker line
  (below) is not a reference: leave it as it is.

A new section is added with every pull request that changes the format, under
the plugin version "Unreleased"; the release names the version.

## Format 1 → 2 (dev-skills Unreleased)

What changed: the first phase is `investigate` and writes `investigation.md`;
`research-codebase` in task mode writes `codebase.md`; cards list their branches
in `branches`; there is no shared `docs/.active`; `.approved` lists one case per
line; the registry `~/.claude/dev-skills.json` says which knowledge base covers
which folders.

Steps:

1. **Register the knowledge base.** When the registry has no entry for this
   docs root, offer one: the docs root as `path`, and as `covers` its parent
   folder — or, when the docs root sits inside a repository, the folder that
   holds that repository, so that `implement`'s worktrees next to it are
   covered too. Write it on the user's yes.
2. **Rename research rounds.** In every case, `research.md` becomes
   `investigation.md`, and `research-<YYYY-MM-DD>-<subject>.md` becomes
   `investigation-<YYYY-MM-DD>-<subject>.md`. Before renaming, put a first
   line into the file, with its own old name (once — not when it is already
   there):

   ```md
   > Migrated from research.md (knowledge-base format 1): this round covers the task and the code.
   ```

   When the new name is taken, leave the file as it is and report it. Then
   update the references to the renamed files.
3. **Fill `branches`.** For every card with status `open`, `in-progress`, or
   `in-review`, find its branches: the ones its `Outcome` lines name, and the
   head branches of its pull requests in `prs` (`gh pr view <url>`, or
   `gh pr view <n> -R <owner>/<repo>`, `--json headRefName`). Write each as
   `<repo>:<branch>`, `<repo>` as the reference defines it, keeping what is
   already there; never the default branch. When it is unclear which
   repository a branch or a pull request belongs to — a bare `#123` on a card
   with several repositories — ask, all such questions in one message. A card
   with no branch found gets no field, and is reported.
4. **Retire `docs/.active`.** When it exists, say which case it names and
   whether that card now lists a branch; when it does not, offer the branch
   the repository's clone is on. Remove the file on the user's yes.
5. **Check `.approved`.** It already holds one slug per line. Report every slug
   whose case does not exist, or whose card lists no branch: phase-gate no
   longer approves such a case until its card lists the branch.
6. **Record the format:** write `format: 2` into `.version`.

Tell the user:

- `/dev-skills:research` is now `/dev-skills:investigate`.
- `/dev-skills:research-codebase` without a question is the second phase: it
  finds what the code already has for the case's task.
- A case is found by its branch or by name; there is no active case any more.
- phase-gate approves a case with `echo <slug> >> <docs root>/.approved`, and
  only on the branches its card lists. When the gate is installed, update it
  too (`claude plugin update phase-gate@novakovskyi-dev-skills`): phase-gate
  1.0.0 looks for `docs/.active` and `research*.md`, and blocks every edit
  after this migration.
- `implement` writes code in a git worktree next to the clone, not in the
  checkout you have open. Start Claude in the folder that holds your
  repositories, so the worktree is inside its working directories.
