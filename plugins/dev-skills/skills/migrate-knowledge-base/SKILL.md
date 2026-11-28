---
name: migrate-knowledge-base
description: Bring a knowledge base written by an older version of dev-skills up to the format the installed version reads, across several versions at once if needed. Reads the knowledge base's format, collects every migration step up to the current one, shows what each would change, backs the knowledge base up, and applies the steps only on the user's yes. Never deletes knowledge. Use after updating the plugin, or when another skill says the knowledge base is out of date.
argument-hint: '<optional: the docs root to migrate, or "all" for every knowledge base in the registry; add "check" to only show what would change>'
disable-model-invocation: true
---

# Migrate the knowledge base

You are running the **Migrate the knowledge base** skill.

Arguments:

`$ARGUMENTS`

## Purpose

A new version of dev-skills may read the knowledge base differently: a file
renamed, a card field added, a pointer file retired. Skills stop on a knowledge
base whose format is older than theirs. This skill moves it to the current
format, so the user's cases, notes, and plans keep working.

The format, not the plugin version, decides what to run. A knowledge base
records its format in `<docs root>/.version`; the steps from each format to the
next are in `../../references/kb-migrations.md`, and the current format is the
one `../../references/knowledge-base.md` describes.

## Hard rules

- **Ask before you change anything.** Show the whole plan first; apply it only
  on the user's yes. `check` in the arguments stops after the plan.
- **Back up first.** Before the first change, archive the docs root next to
  it: `tar -czf <docs root>-backup-<YYYY-MM-DD>.tar.gz -C <parent> <docs folder>`.
  Tell the user where it is.
- **Never delete knowledge.** Steps rename, move, and edit. Only pointer files
  that hold no knowledge go, and only on a yes; the step says which.
- **Follow the steps as written**, in order, one format at a time. Do not
  improve, rewrite, or reformat content they do not name.
- **Touch only knowledge bases.** No repository, no branch, no pull request.
  The registry changes only on the user's yes.

## Working process

1. **Find the knowledge bases.** The docs root named in `$ARGUMENTS`; or, for
   `all`, every entry in the registry (`~/.claude/dev-skills.json`); otherwise
   the one "Where it lives" in the reference finds for the current working
   directory. Say which ones you will look at.
2. **Read each one's format** from `.version` (no file: format 1) and the
   current format from the reference. Equal: say it is up to date, and stop for
   that knowledge base. Newer than the reference: the plugin is older than the
   knowledge base; tell the user to update the plugin, and stop.
3. **Collect the steps**: every section of `kb-migrations.md` from the
   knowledge base's format up to the current one, in order.
4. **Dry run.** For every step, find exactly what it would change — the files
   to rename and their new names, the cards that get a field and its value,
   the pointer files to remove, the things you cannot decide (a card without a
   repository, a rename whose target exists). Change nothing yet.
5. **Show the plan**: per knowledge base and per step, what changes, with
   counts and the first few paths; the decisions you need from the user; and
   the backup you will make. Ask for a yes. Ask the open decisions together, in
   one message.
6. **Apply** on the yes: make the backup, then run the steps in order. After
   each format's steps, write `.version` with that format, so that a run
   stopped halfway resumes at the right step.
7. **Check the result.** Re-run the dry run: it must find nothing left to do.
   Rebuild the index with
   `bash ${CLAUDE_PLUGIN_ROOT}/scripts/reindex.sh <docs root>` and fix the
   warnings it prints that the migration caused.
8. **Report**: what changed per step, what you left and why, the backup's
   path, and the "Tell the user" notes of every section you ran — renamed
   commands and changed habits — in the user's language.

## Completion criteria

The migration is complete only when:

- The user saw the plan and said yes, or asked for `check` only.
- A backup exists for every knowledge base that was changed.
- Every step of every format between the old and the current one ran, and a
  second dry run finds nothing left.
- `.version` holds the current format, and the index was rebuilt.
- Nothing outside the knowledge bases changed, except the registry on a yes.
