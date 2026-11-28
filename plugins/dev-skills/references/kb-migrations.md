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
- **Links follow renames.** After renaming a file, update the references to
  its old name everywhere in the knowledge base — the case's own files (the
  card first), other cases, `codebase/` notes, handoff files. A migration
  marker line (below) is not a reference: leave it as it is.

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
   docs root, offer one: the docs root as `path`, its parent folder as
   `covers`. Write it on the user's yes.
2. **Rename research rounds.** In every case, `research.md` becomes
   `investigation.md`, and `research-<YYYY-MM-DD>-<subject>.md` becomes
   `investigation-<YYYY-MM-DD>-<subject>.md`. These rounds often hold the code
   research too, so each gets a first line, written **before** the rename, so
   that a run stopped halfway still shows which files are migrated:

   ```md
   > Migrated from research.md (knowledge-base format 1): this round covers the task and the code.
   ```

   with its own old name. Check the new name first: when it is taken, neither
   mark nor rename the file, leave the links to it as they are, and report it
   with its path — no skill reads that name any more, so it needs the user's
   decision. A file that already starts with the marker is renamed only, never
   marked twice. Then update the references to the renamed files (see "Links
   follow renames").
3. **Fill `branches`.** For every card with status `open`, `in-progress`, or
   `in-review`, collect its branches from:
   - the branches its `Outcome` lines name ("branch `<name>`");
   - its pull requests in `prs`, written as `<owner>/<repo>#<n>`:
     `gh pr view <n> -R <owner>/<repo> --json headRefName`;
   - when `docs/.active` names this case: the branch its repository's clone
     next to the knowledge base is on, when that is not the default branch —
     the clone may have moved on to another task since, so show such branches
     to the user and add them only on a yes.

   Pair each branch with its repository, written as the reference defines
   `<repo>`: the last part of `git remote get-url origin` of the repository's
   clone, without `.git` — not the `repos` value as written, which may be a
   folder name or `owner/name`. When the card names several repositories,
   find the one that has the branch, read-only: a local branch of that name,
   or `git -C <clone> ls-remote --heads origin refs/heads/<name>` (the full ref,
   so that `x` does not match `feature/x`). Ask only when none or several have
   it, all such questions in one message, or leave the branch out and report
   it. Add them as `branches: [<repo>:<branch>, …]`, keeping any already there.
   Never add the default branch. A card with no branch found gets no field, and
   is reported.
4. **Retire `docs/.active`.** When it exists, say which case it names and
   whether that card now lists a branch, then remove the file on the user's
   yes.
5. **Check `.approved`.** It already holds one slug per line. Report every slug
   whose case does not exist, or whose card lists no branch: phase-gate no
   longer approves such a case until its card lists the branch.
6. **Record the format**: write `format: 2` into `.version`, and rebuild the
   index. (The migration writes the `plugin:` line itself, after its report.)

Tell the user:

- `/dev-skills:research` is now `/dev-skills:investigate`.
- `/dev-skills:research-codebase` without a question is the second phase: it
  finds what the code already has for the case's task.
- A case is found by its branch or by name; there is no active case any more.
- phase-gate approves a case with `echo <slug> >> <docs root>/.approved`, and
  only on the branches its card lists.
