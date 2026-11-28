#!/usr/bin/env bash

# Claude Code phase gate.
#
# This hook is intentionally opt-in. It enforces the workflow only when a
# .claude-phase-gate file sits in the session's working directory, or in the
# folder that holds the knowledge base of the file being edited.
#
# The knowledge base (the docs root) comes from the registry,
# ~/.claude/dev-skills.json: the entry whose "covers" holds the edited file (or,
# for a shell command, the working directory). Without one it is ./docs.
#
# While the gate is active and implementation is not approved, Claude may edit the
# knowledge base, but source-code edits are blocked.
#
# Implementation is approved on a branch when <docs root>/.approved lists a case
# whose card names that branch in "branches" (as <repo>:<branch>), and the case
# has an investigation or code research (an older case: research) and a plan.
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

# The docs root for a path: the registry entry whose "covers" holds it (the
# longest match wins), else ./docs of the working directory.
docs_root_for() {
  local target="$1" best="" bestlen=0 kb cover
  if [[ -f "$REGISTRY" ]]; then
    while IFS=$'\t' read -r kb cover; do
      kb="$(expand_home "$kb")"
      cover="$(expand_home "$cover")"
      cover="${cover%/}"
      case "$target/" in
        "$cover"/*)
          if (( ${#cover} > bestlen )); then
            best="${kb%/}"
            bestlen=${#cover}
          fi
          ;;
      esac
    done < <(jq -r '.knowledgeBases[]? | .path as $p | .covers[]? | [$p, .] | @tsv' "$REGISTRY" 2>/dev/null || true)
  fi
  printf '%s' "${best:-$PWD/docs}"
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
DOCS="$(docs_root_for "$TARGET")"

# No marker file = no phase gate here.
if [[ ! -f ".claude-phase-gate" && ! -f "$(dirname "$DOCS")/.claude-phase-gate" ]]; then
  exit 0
fi

# "<repo>:<branch>" of the checkout the edit or command lands in, as cards list it.
current_branch_key() {
  local branch url repo
  branch="$(git -C "$WORK_DIR" rev-parse --abbrev-ref HEAD 2>/dev/null)" || return 1
  [[ -n "$branch" && "$branch" != "HEAD" ]] || return 1
  url="$(git -C "$WORK_DIR" remote get-url origin 2>/dev/null)" \
    || url="$(git -C "$WORK_DIR" rev-parse --show-toplevel 2>/dev/null)" \
    || return 1
  repo="$(basename "$url")"
  printf '%s:%s' "${repo%.git}" "$branch"
}

card_lists_branch() {
  local card="$1" key="$2" line items
  line="$(awk 'NR == 1 && /^---$/ { fm = 1; next } fm && /^---$/ { exit } fm && /^branches:/ { print; exit }' "$card")"
  items="${line#branches:}"
  items="$(printf '%s' "$items" | tr -d "[]\"' \t")"
  [[ ",$items," == *",$key,"* ]]
}

approved() {
  local key slug case_dir
  key="$(current_branch_key)" || return 1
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
      || compgen -G "$case_dir/research*.md" >/dev/null \
      || continue
    compgen -G "$case_dir/plan*.md" >/dev/null || continue
    return 0
  done < "$DOCS/.approved"
  return 1
}

relative_path() {
  local path="$1"
  # Claude Code sends absolute paths. Make a path inside the project relative to
  # the project root (we already cd'ed there), so the patterns below match it.
  path="${path#"$PWD"/}"
  path="${path#"$(pwd -P)"/}"
  printf '%s' "${path#./}"
}

# The approval file belongs to the user. Writing it is blocked at all times.
is_approval_path() {
  [[ "$(basename "$1")" == ".approved" ]]
}

is_allowed_planning_path() {
  local path="$1"

  # Empty path means this tool call is not file-specific.
  [[ -z "$path" ]] && return 1

  # Anything inside the knowledge base, but not ../ out of it.
  case "/$TARGET/" in
    */../*) ;;
    *)
      case "$TARGET" in
        "$DOCS"/*) return 0 ;;
      esac
      ;;
  esac

  path="$(relative_path "$path")"

  # docs/../src/App.java is not a docs path.
  case "/$path/" in
    */../*) return 1 ;;
  esac

  case "$path" in
    docs/*) return 0 ;;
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
  Write|Edit|MultiEdit|NotebookEdit)
    if [[ -n "$FILE_PATH" ]] && is_approval_path "$FILE_PATH"; then
      echo "Phase gate: .approved is written by the user only." >&2
      echo "Ask the user to run: echo <case slug> >> $DOCS/.approved" >&2
      exit 2
    fi
    ;;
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
    echo "  3. The user runs: echo <case slug> >> $DOCS/.approved" >&2
    echo "Blocked path: ${FILE_PATH:-unknown}" >&2
    exit 2
    ;;

  Bash)
    if looks_like_writing_bash "$COMMAND"; then
      echo "Phase gate blocked a shell command that may modify files before implementation approval." >&2
      echo "Before coding or file-changing shell commands are allowed, complete investigate + plan, and the user runs:" >&2
      echo "  echo <case slug> >> $DOCS/.approved" >&2
      echo "Blocked command: $COMMAND" >&2
      exit 2
    fi
    exit 0
    ;;

  *)
    exit 0
    ;;
esac
