---
name: migrate-knowledge-base
description: Bring a knowledge base and its user up to the installed version of dev-skills, across several versions at once if needed. Reads the knowledge base's format and the plugin version that last migrated it, collects every migration step up to the current format, shows what each would change and what changed in the plugin since (renamed commands, new habits), backs the knowledge base up, and applies the steps only on the user's yes. Never deletes knowledge. Use after updating the plugin, or when another skill says the knowledge base is out of date.
argument-hint: '<optional: the docs root to migrate, or "all" for every knowledge base in the registry; add "check" to only show what would change>'
disable-model-invocation: true
---

# Migrate the knowledge base

You are running the **Migrate the knowledge base** skill.

Arguments:

`$ARGUMENTS`

## Purpose

A new version of dev-skills may read the knowledge base differently — a file
renamed, a card field added, a pointer file retired — and may change how the
user works: a command renamed, a new phase, a new habit. Skills stop on a
knowledge base whose format is older than theirs. This skill moves the
knowledge base to the current format, and tells the user what changed in the
plugin since they last migrated, so their cases, notes, and habits keep
working.

Two things are read, and each decides something else:

- **The format** decides which steps run. A knowledge base records it in
  `<docs root>/.version`; the steps from each format to the next are in
  `../../references/kb-migrations.md`; the current format is the one
  `../../references/knowledge-base.md` describes.
- **The plugin version** decides which notes the user gets. `.version` records
  the plugin version that last migrated the knowledge base (`plugin:`); the
  installed one is `version` in `${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json`.
  The notes are the plugin's CHANGELOG entries between the two — also when the
  format did not change.

## Hard rules

- **Ask before you change anything.** Show the whole plan first; apply it only
  on the user's yes. `check` in the arguments stops after the plan.
- **Mark a run in progress.** Before the first change, write
  `<docs root>/.migrating`:

  ```text
  backup: <path of the archive>
  from-format: <format before this run>
  from-plugin: <plugin version recorded before this run, or none>
  started: <date and time>
  ```

  Remove it only after the report (step 9). A run that finds `.migrating`
  resumes that run: it keeps that archive and reports from that format and
  plugin version, not from what `.version` says by now.
- **Back up first, outside every repository, and never over an older backup.**
  Unless `.migrating` names an archive, archive the docs root into
  `~/.claude/dev-skills/backups/` as
  `<parent folder name>-<first 8 characters of the docs root's path hash>-docs-format<from>-<YYYYMMDD-HHMMSS>.tar.gz`
  (the hash: `printf '%s' "<docs root>" | shasum | cut -c1-8`;
  `tar -czf <archive> -C <parent> <docs folder name>`, with no trailing slash
  on the docs root). Never reuse an archive that `.migrating` does not name.
  Tell the user where it is.
- **Never delete knowledge.** Steps rename, move, and edit. Only pointer files
  that hold no knowledge go, and only on a yes; the step says which.
- **Follow the steps as written**, in order, one format at a time. Do not
  improve, rewrite, or reformat content they do not name.
- **Touch only knowledge bases.** No repository, no branch, no pull request.
  The registry and the backup folder change only as the steps and this rule
  say.

## Working process

1. **Find the knowledge bases.** The docs root named in `$ARGUMENTS`; or, for
   `all`, every entry in the registry (`~/.claude/dev-skills.json`); otherwise
   the one "Where it lives" in the reference finds for the current working
   directory. Say which ones you will look at.
2. **Read each one's format and plugin version** — from `.migrating` when a
   run is in progress, else from `.version` — as "Format version" in the
   reference describes (its step 4 in "Where it lives", which tells other
   skills to stop on an older format, does not apply here: this is the
   migration): no file and no `INDEX.md` or `cases/`
   means a new knowledge base, already current; no file in an existing one
   means format 1 and no recorded plugin version. Newer than the reference:
   the plugin is older than the knowledge base; tell the user to update the
   plugin, and stop for that one.
3. **Collect the steps**: every section of `kb-migrations.md` from the
   knowledge base's format up to the current one, in order. None when the
   format is current.
4. **Collect what changed in the plugin.** Read `repository` and `version` from
   the plugin's `plugin.json`, and the CHANGELOG from that repository's default
   branch (for GitHub: `gh api repos/<owner>/<repo>/contents/CHANGELOG.md --jq
   .content | base64 -d`, or the raw file URL). Take the entries of every
   version after the recorded plugin version up to the installed one; with no
   recorded version, those after the last version before the knowledge base's
   format changed — say which range you took. When the CHANGELOG cannot be
   read, give the user its link instead.
5. **Dry run.** For every step, find exactly what it would change — the files
   to rename and their new names, the links to update, the cards that get a
   field and its value, the pointer files to remove, the things you cannot
   decide (a branch with no repository, a rename whose target exists). Change
   nothing yet.
6. **Show the plan**: per knowledge base and per step, what changes, with
   counts and the first few paths; the decisions you need from the user; the
   backup you will make or keep; and, apart from the steps, what changed in
   the plugin — breaking changes first, then new skills and habits, in a few
   lines each. Ask for a yes, and ask the open decisions together, in one
   message. With no steps to run, the plan is the notes and the new
   `plugin:` line.
7. **Apply** on the yes: write `.migrating`, make the backup (or keep the one it
   names), then run the steps in order. After each format's steps, write the
   `format:` line of `.version`, so that a run stopped halfway resumes at the
   right step. Leave the `plugin:` line as it was until step 9.
8. **Check the result.** Re-run the dry run: it must find nothing left to do
   except what the user declined. Rebuild the index with
   `bash ${CLAUDE_PLUGIN_ROOT}/scripts/reindex.sh <docs root>` and fix the
   warnings it prints that the migration caused.
9. **Report**, then write `plugin: <installed version>` into `.version` and
   remove `.migrating`. The report: what changed per step, what you left and why (declined steps,
   kept `research*.md` files with their paths, branches with no repository),
   the backup's path, the "Tell the user" notes of every section you ran, and
   the plugin notes from step 4 — in the user's language.

## Completion criteria

The migration is complete only when:

- The user saw the plan and said yes, or asked for `check` only.
- A backup made before the first change exists for every knowledge base that
  was changed, outside every repository.
- Every step of every format between the old and the current one ran, and a
  second dry run finds nothing left except what the user declined, each named
  in the report.
- `.version` holds the current format and the installed plugin version, the
  index was rebuilt, and `.migrating` is gone.
- The user has the plugin notes, or the CHANGELOG's link.
- Nothing outside the knowledge bases changed, except the registry on a yes
  and the backup.
