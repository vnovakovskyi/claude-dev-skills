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
user works: a command renamed, a new habit. Skills stop on a knowledge base
whose format is older than theirs. This skill moves it to the current format
and tells the user what changed in the plugin since they last migrated.

- **The format** decides which steps run: the `format:` line of
  `<docs root>/.version`, read as "Format version" in
  `../../references/knowledge-base.md` describes. The steps from each format
  to the next are in `../../references/kb-migrations.md`.
- **The plugin version** decides which notes the user gets: the `plugin:`
  line of `.version` against `version` in
  `${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json`.

## Hard rules

- **Ask before you change anything.** Show the whole plan first and apply it
  only on the user's yes. `check` in the arguments stops after the plan.
- **Back up first,** outside every repository:

  ```bash
  mkdir -p ~/.claude/dev-skills/backups
  tar -czf ~/.claude/dev-skills/backups/<parent folder name>-docs-<YYYYMMDD-HHMMSS>.tar.gz \
    -C <parent> <docs folder name>
  ```

  Never write over an existing archive. Tell the user where it is.
- **Never delete knowledge.** Steps rename, move, and edit. Only a pointer
  file that holds no knowledge goes, and only on a yes.
- **Follow the steps as written,** one format at a time. Do not rewrite
  content they do not name. When a step does not fit what you find, ask.
- **Touch only knowledge bases,** the registry on a yes, and the backup
  folder. No repository, branch, or pull request.

## Working process

1. **Find the knowledge bases:** the docs root in `$ARGUMENTS`; for `all`,
   every entry in the registry (`~/.claude/dev-skills.json`); otherwise the
   one steps 1–3 of "Where it lives" in the reference find. Say which.
2. **Read each one's format and plugin version.** Current: nothing to migrate,
   only the plugin notes. Newer than the reference: tell the user to update
   the plugin, and stop for that one.
3. **Collect the steps:** every section of `kb-migrations.md` from that format
   up to the current one.
4. **Collect what changed in the plugin:** the CHANGELOG entries after the
   recorded plugin version, up to the installed one; with none recorded, those
   of the release that brought the knowledge base's next format. Read the
   CHANGELOG from the repository `plugin.json` names (on GitHub:
   `gh api repos/<owner>/<repo>/contents/CHANGELOG.md --jq .content | base64 -d`);
   when it cannot be read, give its link.
5. **Dry run.** For every step, find what it would change — files to rename,
   links to update, cards that get a field and its value, pointer files to
   remove — and what you cannot decide. Change nothing yet.
6. **Show the plan** per knowledge base: each step's changes with counts and
   the first few paths, the backup you will make, the open questions in one
   message, and the plugin notes, breaking changes first. Ask for a yes.
7. **Apply** on the yes: make the backup, then run the steps in order. After
   each format's steps, write its `format:` line into `.version`. A run that
   stops halfway is run again: the steps are idempotent, and the first
   backup stays where it is.
8. **Check:** run the dry run again; it finds nothing left except what the
   user declined. Rebuild the index with
   `bash ${CLAUDE_PLUGIN_ROOT}/scripts/reindex.sh <docs root>`.
9. **Report,** in the user's language: what changed per step, what was left
   and why, the backup's path, each section's "Tell the user" notes, and the
   plugin notes. Then write `plugin: <installed version>` into `.version`.

## Completion criteria

- The user saw the plan and said yes, or asked for `check` only.
- Every changed knowledge base was backed up before its first change.
- Every step up to the current format ran, and the second dry run finds
  nothing left except what the user declined, named in the report.
- `.version` holds the current format and the installed plugin version, and
  the index is rebuilt.
- The user has the plugin notes, or the CHANGELOG's link.
