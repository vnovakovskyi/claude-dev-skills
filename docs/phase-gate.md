# The optional hard gate

By default the workflow is soft: the skills tell Claude to stop and wait, and
Claude follows. If you want Claude to be *physically* unable to edit code before
you approve, install the second plugin:

```text
/plugin install phase-gate@novakovskyi-dev-skills
```

`phase-gate` adds one `PreToolUse` [hook](https://code.claude.com/docs/en/hooks)
(matcher `Write|Edit|MultiEdit|NotebookEdit|Bash`) that runs
`scripts/gate.sh` before every file edit and shell command. The hook comes with
the plugin, so there is nothing to add to `settings.json` by hand, and
uninstalling the plugin removes it.

The hook needs `bash` and `jq`. If `jq` is missing, the hook fails open: it
allows everything and enforces nothing. On macOS: `brew install jq`.

## Turn it on for a project

The gate is **opt-in** via a marker file in the folder that holds the
knowledge base (next to its `docs/`), or in the folder you start Claude in:

```bash
touch .claude-phase-gate          # enable the gate for this knowledge base
```

The gate finds the knowledge base of the file being edited (or, for a shell
command, of the working directory) the way the skills do: the registry
`~/.claude/dev-skills.json` (an entry covers its own `path` and its `covers`),
else the nearest folder upward whose `docs/` is a knowledge base (it has
`cases/` or an `INDEX.md` spelled exactly so — a site's `index.md` does not
count), else
`docs/` of the folder you started Claude in. Symlinks are resolved first, so
`/tmp` and `/private/tmp` are the same place. Without a marker next to that
knowledge base or in the working directory, the hook does nothing.

While the gate is active and implementation is **not** approved, Claude may edit
the knowledge base and planning files, but source-code edits are blocked.
Approval is per case, and works on the branches of that case. When a plan
looks right, approve it yourself:

```bash
echo <case slug> >> <docs root>/.approved
```

`.approved` holds one slug per line, so several sessions can each work on their
own approved case at the same time. An edit is allowed when the branch of the
checkout it lands in is approved:

- the case's card lists that branch in `branches`, as `<repo>:<branch>` —
  `implement` adds it when it creates the branch, `pr` when it is missing;
- the case's folder has an `investigation*.md` or a `codebase*.md`, and a
  `plan*.md` (a knowledge base from an older version:
  `/dev-skills:migrate-knowledge-base` first);
- `.approved` lists the case.

A shell command is judged by the branch of the working directory; the gate
does not try to read where a command writes. From a folder that is no
checkout — the folder that holds the repositories — a file-writing command is
blocked. Enter the approved checkout first, in a command of its own
(`cd repo`); the working directory then stays there, and its writes pass.
Claude Code keeps a `cd` only inside the session's working directories, so the
repository must be one of them: start the session in the repository or in the
folder that holds it, or add it as a working directory. Edits with the edit
tools are judged by the file's own checkout and need none of this.

Another branch — another task, or a session that has not started a branch
yet — stays blocked.

Claude is blocked from writing a file named `.approved` at all times — before
and after approval, and with the edit tools even where the gate is not on —
and from obvious shell writes to it where the gate is on.

## Gate behavior

Allowed before approval: the knowledge base (except `.approved`),
`CLAUDE.md`,
`.claude/**`, `README.*`.

Blocked before approval: source/config/build/migration file edits, and
file-mutating shell commands. The Bash check is a **soft backstop** (not a full
shell parser):

- Blocks: `rm rmdir mv cp touch mkdir chmod chown ln dd tee truncate`, `sed -i`,
  `perl -pi`, and output redirection into a file (`> file`, `>> file`, etc.).
- Allows: read-only redirections (`2>&1`, `2>/dev/null`) and interpreters/build
  tools (`python`, `node`, `npm`, `make`, …), so research isn't obstructed.

If it ever blocks something harmless, approve the case or temporarily
`rm .claude-phase-gate`.

## Caveat: approval lasts until you remove it

A slug stays in `.approved` until you remove it, so if you re-plan the same
case after approving, the old approval still applies. Delete its line when you
re-plan, and when the case is done.

## Version control

Nothing the gate reads lives in a repository's tracked files: the knowledge
base sits next to the repositories, kept out of version control as the skills
describe. `.claude-phase-gate` sits next to it; when that folder is a
repository, keep the marker personal by listing it in
`.git/info/exclude`, or commit it to share the gate with the team. For anyone
without the plugin installed, the marker is an inert empty file.

## Turn it off

Remove the marker from a project to switch the gate off there, or uninstall the
plugin to remove the hook everywhere:

```text
/plugin uninstall phase-gate@novakovskyi-dev-skills
```
