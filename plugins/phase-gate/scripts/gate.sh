#!/usr/bin/env bash

# Claude Code phase gate.
#
# This hook is intentionally opt-in. It enforces the workflow only when a
# .claude-phase-gate file sits in the session's working directory, or in the
# folder that holds the knowledge base of the file being edited.
#
# The knowledge base (the docs root) of the edited file — or, for a shell
# command, of the working directory — is found the way the skills find it: the
# registry ~/.claude/dev-skills.json (an entry covers its own "path" and its
# "covers"), else the nearest folder upward whose docs/ is a knowledge base,
# else ./docs of the working directory.
#
# While the gate is active and implementation is not approved, Claude may edit the
# knowledge base, but source-code edits are blocked.
#
# Implementation is approved on a branch when <docs root>/.approved lists a case
# whose card names that branch in "branches" (as <repo>:<branch>), and the case
# has an investigation or code research and a plan.
# Several sessions can work at once, each on its own branch. Approve a case
# yourself, from your terminal:
#
#   echo <case slug> >> <docs root>/.approved
#
# Claude is never allowed to write .approved, approved or not.

set -euo pipefail

if ! command -v jq >/dev/null 2>&1; then
  # jq is required to parse the hook payload. Without it we cannot enforce the
  # gate, so fail open *silently* rather than printing a warning on every tool
  # call. Install jq to enable enforcement (the installer warns about this once).
  exit 0
fi

INPUT="$(cat)"

# Use the cwd supplied by Claude Code if present.
CWD="$(printf '%s' "$INPUT" | jq -r '.cwd // "."')"
cd "$CWD" 2>/dev/null || true

TOOL_NAME="$(printf '%s' "$INPUT" | jq -r '.tool_name // ""')"
FILE_PATH="$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // .tool_input.path // .tool_input.notebook_path // ""')"
COMMAND="$(printf '%s' "$INPUT" | jq -r '.tool_input.command // ""')"

REGISTRY="${DEV_SKILLS_REGISTRY:-$HOME/.claude/dev-skills.json}"

expand_home() {
  case "$1" in
    "~") printf '%s' "$HOME" ;;
    "~/"*) printf '%s/%s' "$HOME" "${1#\~/}" ;;
    *) printf '%s' "$1" ;;
  esac
}

# A path with the symlinks in its existing part resolved, so that /tmp and
# /private/tmp, or a symlinked home folder, compare equal.
physical() {
  local dir="$1" rest="" real
  while [[ -n "$dir" && "$dir" != "/" && ! -d "$dir" ]]; do
    rest="/$(basename "$dir")$rest"
    dir="$(dirname "$dir")"
  done
  real="$(cd "${dir:-/}" 2>/dev/null && pwd -P)" || real="$dir"
  if [[ "$real" == "/" ]]; then
    printf '%s' "${rest:-/}"
  else
    printf '%s%s' "$real" "$rest"
  fi
}

# Whether <dir>/docs is a knowledge base: it has cases/, or an INDEX.md spelled
# exactly so (a case-insensitive file system also matches a site's index.md).
is_knowledge_base() {
  local dir="$1"
  [[ -d "$dir/docs/cases" ]] || ls "$dir/docs" 2>/dev/null | grep -qx 'INDEX.md'
}

# The docs root for a path, found the way the skills find it: the registry entry
# whose "path" or "covers" holds it (the longest match wins); else the nearest
# folder upward whose docs/ is a knowledge base; else ./docs of the working
# directory.
docs_root_for() {
  local target best="" bestlen=0 kb area dir
  target="$(physical "$1")"
  if [[ -f "$REGISTRY" ]]; then
    while IFS=$'\t' read -r kb area; do
      kb="$(physical "$(expand_home "${kb%/}")")"
      area="$(physical "$(expand_home "${area%/}")")"
      case "$target/" in
        "$area"/*)
          if (( ${#area} > bestlen )); then
            best="$kb"
            bestlen=${#area}
          fi
          ;;
      esac
    done < <(jq -r '.knowledgeBases[]? | .path as $p | ([$p] + (.covers // []))[] | [$p, .] | @tsv' "$REGISTRY" 2>/dev/null || true)
  fi
  # A write that creates a knowledge base names it: <dir>/docs/cases/…,
  # <dir>/docs/codebase/…, <dir>/docs/INDEX.md, or <dir>/docs/.version.
  if [[ -z "$best" ]]; then
    case "$target" in
      */docs/cases/*) best="${target%/docs/cases/*}/docs" ;;
      */docs/codebase/*) best="${target%/docs/codebase/*}/docs" ;;
      */docs/INDEX.md|*/docs/.version) best="${target%/*}" ;;
    esac
  fi
  if [[ -z "$best" ]]; then
    dir="$target"
    [[ -d "$dir" ]] || dir="$(dirname "$dir")"
    while [[ -n "$dir" && "$dir" != "/" && "$dir" != "." ]]; do
      if is_knowledge_base "$dir"; then
        best="$dir/docs"
        break
      fi
      dir="$(dirname "$dir")"
    done
  fi
  printf '%s' "${best:-$(physical "$PWD")/docs}"
}

# The nearest existing directory of a path, so that git can run there.
existing_dir() {
  local dir="$1"
  while [[ -n "$dir" && "$dir" != "/" && ! -d "$dir" ]]; do
    dir="$(dirname "$dir")"
  done
  printf '%s' "${dir:-/}"
}

if [[ -n "$FILE_PATH" ]]; then
  case "$FILE_PATH" in
    /*) TARGET="$FILE_PATH" ;;
    *) TARGET="$PWD/$FILE_PATH" ;;
  esac
  WORK_DIR="$(existing_dir "$(dirname "$TARGET")")"
else
  TARGET="$PWD"
  WORK_DIR="$PWD"
fi
TARGET="$(physical "$TARGET")"
DOCS="$(docs_root_for "$TARGET")"

# Whether DOCS may be edited before approval: a knowledge base, or a docs/ that
# does not exist yet. The ./docs fallback can be a repository's own docs/, which
# stays closed.
DOCS_OPEN=1
if [[ -d "$DOCS" && ! -d "$DOCS/cases" ]] && ! ls "$DOCS" 2>/dev/null | grep -qx 'INDEX.md'; then
  DOCS_OPEN=0
fi

# The approval file belongs to the user. Claude may never write it, whether
# the gate is on here or not.
case "$TOOL_NAME" in
  Write|Edit|MultiEdit|NotebookEdit)
    if [[ "$(basename "$TARGET")" == ".approved" ]]; then
      echo "Phase gate: .approved is written by the user only." >&2
      echo "Ask the user to run: echo <case slug> >> $DOCS/.approved" >&2
      exit 2
    fi
    ;;
esac

# No marker file = no phase gate here.
if [[ ! -f ".claude-phase-gate" && ! -f "$(dirname "$DOCS")/.claude-phase-gate" ]]; then
  exit 0
fi

# "<repo>:<branch>" of the checkout a folder belongs to, as cards list it.
branch_key() {
  local dir="$1" branch url repo
  branch="$(git -C "$dir" rev-parse --abbrev-ref HEAD 2>/dev/null)" || return 1
  [[ -n "$branch" && "$branch" != "HEAD" ]] || return 1
  url="$(git -C "$dir" remote get-url origin 2>/dev/null)" \
    || url="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)" \
    || return 1
  repo="$(basename "$url")"
  printf '%s:%s' "${repo%.git}" "$branch"
}

# The checkout the edit or command lands in.
current_branch_key() {
  branch_key "$WORK_DIR"
}

card_lists_branch() {
  local card="$1" key="$2" line items
  line="$(awk 'NR == 1 && /^---$/ { fm = 1; next } fm && /^---$/ { exit } fm && /^branches:/ { print; exit }' "$card")"
  items="${line#branches:}"
  items="$(printf '%s' "$items" | tr -d "[]\"' \t")"
  [[ ",$items," == *",$key,"* ]]
}

# Whether .approved lists a case whose card names this branch, and which has an
# investigation or code research and a plan.
key_approved() {
  local key="$1" slug case_dir
  [[ -f "$DOCS/.approved" ]] || return 1
  while IFS= read -r slug || [[ -n "$slug" ]]; do
    slug="$(printf '%s' "$slug" | tr -d '[:space:]')"
    [[ -n "$slug" ]] || continue
    case "$slug" in
      */*|*..*) continue ;;
    esac
    case_dir="$DOCS/cases/$slug"
    [[ -f "$case_dir/case.md" ]] || continue
    card_lists_branch "$case_dir/case.md" "$key" || continue
    compgen -G "$case_dir/investigation*.md" >/dev/null \
      || compgen -G "$case_dir/codebase*.md" >/dev/null \
      || continue
    compgen -G "$case_dir/plan*.md" >/dev/null || continue
    return 0
  done < "$DOCS/.approved"
  return 1
}

# An edit, or a shell command, is approved when the checkout it lands in is on
# a branch an approved case lists. A shell command is judged by the working
# directory: run from a folder that is no checkout — the folder that holds the
# repositories — it is not approved. Enter the checkout first, in a command of
# its own; the working directory then stays there.
approved() {
  local key
  key="$(current_branch_key)" || return 1
  key_approved "$key"
}

relative_path() {
  local path="$1"
  # Claude Code sends absolute paths. Make a path inside the project relative to
  # the project root (we already cd'ed there), so the patterns below match it.
  path="${path#"$PWD"/}"
  path="${path#"$(pwd -P)"/}"
  printf '%s' "${path#./}"
}

is_allowed_planning_path() {
  local path="$1"

  # Empty path means this tool call is not file-specific.
  [[ -z "$path" ]] && return 1

  # The registry of knowledge bases, which the skills write on the user's yes.
  [[ "$TARGET" == "$(physical "$REGISTRY")" ]] && return 0

  # Anything inside the knowledge base, but not ../ out of it.
  case "/$TARGET/" in
    */../*) ;;
    *)
      case "$TARGET" in
        "$DOCS"/*) [[ "$DOCS_OPEN" == 1 ]] && return 0 ;;
      esac
      ;;
  esac

  path="$(relative_path "$path")"

  # docs/../src/App.java is not a docs path.
  case "/$path/" in
    */../*) return 1 ;;
  esac

  case "$path" in
    CLAUDE.md) return 0 ;;
    .claude/*) return 0 ;;
    .claude-phase-gate) return 0 ;;
    README.md) return 0 ;;
    README.*) return 0 ;;
    *) return 1 ;;
  esac
}

# Returns 0 if the command appears to redirect output into a real file.
# Harmless redirections are ignored so read-only commands are not blocked:
#   - file-descriptor duplication, e.g. 2>&1, 1>&2, 2>&-
#   - redirection to the null/standard devices, e.g. >/dev/null, 2>/dev/null
# After scrubbing those, any remaining > / >> at a token boundary is treated
# as a write to a file.
redirects_to_file() {
  local cmd="$1"
  local scrubbed
  scrubbed="$(printf '%s' "$cmd" \
    | sed -E 's#[0-9]*>&[0-9-]+##g' \
    | sed -E 's#([0-9]*|&)>>?[[:space:]]*/dev/(null|stderr|stdout)##g')"
  printf '%s' "$scrubbed" | grep -Eq '(^|[[:space:]])[0-9]*&?>>?'
}

looks_like_writing_bash() {
  local cmd="$1"

  # Intentionally conservative: a soft backstop, not a full shell parser.
  # It blocks obvious file-mutating commands and stdout redirection to a file.
  # It deliberately does NOT block interpreters or build tools (python, node,
  # npm, make, ...) or read-only redirections, so research stays unobstructed.
  local mutators='(^|[[:space:];|&])(rm|rmdir|mv|cp|touch|mkdir|chmod|chown|ln|dd|tee|truncate)([[:space:]]|$)'
  local sed_inplace='(^|[[:space:]])sed([[:space:]][^|]*)?[[:space:]]-i([[:space:]=]|$)'
  local perl_inplace='(^|[[:space:]])perl([[:space:]][^|]*)?[[:space:]]-[A-Za-z]*i'

  [[ "$cmd" =~ $mutators ]] && return 0
  [[ "$cmd" =~ $sed_inplace ]] && return 0
  [[ "$cmd" =~ $perl_inplace ]] && return 0
  redirects_to_file "$cmd" && return 0

  return 1
}

case "$TOOL_NAME" in
  Bash)
    if [[ "$COMMAND" == *".approved"* ]] && looks_like_writing_bash "$COMMAND"; then
      echo "Phase gate: .approved is written by the user only." >&2
      echo "Ask the user to run: echo <case slug> >> $DOCS/.approved" >&2
      exit 2
    fi
    ;;
esac

if approved; then
  exit 0
fi

case "$TOOL_NAME" in
  Write|Edit|MultiEdit|NotebookEdit)
    if is_allowed_planning_path "$FILE_PATH"; then
      exit 0
    fi

    echo "Phase gate blocked a source-code edit before implementation approval." >&2
    echo "Current phase allows knowledge-base ($DOCS) changes only." >&2
    echo "Required before coding on branch $(current_branch_key || echo '<none>'):" >&2
    echo "  1. The case's card lists that branch in branches: [<repo>:<branch>]" >&2
    echo "  2. $DOCS/cases/<case>/ has investigation*.md or codebase*.md, and plan*.md" >&2
    echo "     (a knowledge base from an older dev-skills: run /dev-skills:migrate-knowledge-base)" >&2
    echo "  3. The user runs: echo <case slug> >> $DOCS/.approved" >&2
    echo "Blocked path: ${FILE_PATH:-unknown}" >&2
    exit 2
    ;;

  Bash)
    if looks_like_writing_bash "$COMMAND"; then
      echo "Phase gate blocked a shell command that may modify files before implementation approval." >&2
      echo "Before coding or file-changing shell commands are allowed, complete investigate + plan, and the user runs:" >&2
      echo "  echo <case slug> >> $DOCS/.approved" >&2
      echo "A shell command is judged by the working directory's branch: once approved, cd into the approved checkout in a command of its own (it must be one of the session's working directories), then run the write; or use the edit tools." >&2
      echo "Blocked command: $COMMAND" >&2
      exit 2
    fi
    exit 0
    ;;

  *)
    exit 0
    ;;
esac
