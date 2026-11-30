#!/usr/bin/env bash
# Runs plugins/phase-gate/scripts/gate.sh through every case it must handle and
# fails on the first mismatch. Needs bash, git, jq, and perl. Usage:
#
#   bash tests/gate-test.sh
#
# Everything happens in a temporary folder that is deleted at the end.

set -uo pipefail

GATE="$(cd "$(dirname "$0")/.." && pwd)/plugins/phase-gate/scripts/gate.sh"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
T="$(cd "$T" && pwd -P)"
S="$T/work"
FAILED=0
RAN=0

# Run the gate with a 5-second limit; a hang counts as a failure.
gate() {
  perl -e 'alarm 5; exec @ARGV' bash "$GATE" >/dev/null 2>&1
}

check() {
  local name="$1" want="$2" payload="$3" registry="${4:-$T/registry.json}" got
  got="$(printf '%s' "$payload" | DEV_SKILLS_REGISTRY="$registry" gate; echo $?)"
  RAN=$((RAN + 1))
  if [[ "$got" == "$want" ]]; then
    echo "ok    $name"
  else
    echo "FAIL  $name (want $want, got $got)"
    FAILED=$((FAILED + 1))
  fi
}

write() { # path [cwd]
  printf '{"cwd":"%s","tool_name":"Write","tool_input":{"file_path":"%s"}}' "${2:-$S/repo}" "$1"
}
shell() { # command [cwd]
  printf '{"cwd":"%s","tool_name":"Bash","tool_input":{"command":"%s"}}' "${2:-$S/repo}" "$1"
}
repo() { # folder name
  mkdir -p "$S/$1/src"
  git -C "$S/$1" init -q -b main
  git -C "$S/$1" remote add origin "git@github.com:org/$1.git"
  git -C "$S/$1" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
}

# A knowledge base next to two repositories; case c1 covers repo:feat/x.
mkdir -p "$S/docs/cases/c1"
repo repo
repo other
git -C "$S/repo" switch -q -c feat/x
cat > "$S/docs/cases/c1/case.md" <<'EOF'
---
title: t
kind: feature
status: open
summary: s
branches: [other:a, "repo:feat/x"]
updated: 2026-11-28
---
EOF
touch "$S/docs/INDEX.md" "$S/docs/cases/c1/investigation.md" "$S/docs/cases/c1/plan.md" "$S/.claude-phase-gate"
printf '{"knowledgeBases":[{"path":"%s/docs","covers":["%s"]}]}' "$S" "$S" > "$T/registry.json"
NONE="$T/no-registry.json"

echo "# not approved"
check "source edit is blocked" 2 "$(write "$S/repo/src/A.java")"
check "knowledge-base edit passes" 0 "$(write "$S/docs/cases/c1/plan.md")"
check ".approved via Write is blocked" 2 "$(write "$S/docs/.approved")"
check ".approved via shell is blocked" 2 "$(shell 'echo c1 >> ../docs/.approved')"
check "read-only shell passes" 0 "$(shell 'ls 2>&1')"
check "file-writing shell is blocked" 2 "$(shell 'echo hi > src/f.txt')"

echo c1 > "$S/docs/.approved"
echo "# approved on repo:feat/x"
check "source edit passes" 0 "$(write "$S/repo/src/A.java")"
check "new file in a new folder passes" 0 "$(write "$S/repo/new/dir/A.java")"
check "shell write passes" 0 "$(shell 'echo hi > src/f.txt')"
check "docs/../ escape is blocked" 2 "$(write "$S/docs/../other/src/A.java")"
check "other repository stays blocked" 2 "$(write "$S/other/src/A.java")"
check "shell write from the parent folder is blocked" 2 "$(shell 'touch repo/src/B.java' "$S")"
check "shell from parent, cd into approved repo, is still blocked" 2 "$(shell 'cd repo && touch src/B.java' "$S")"
check "shell from parent, git -C approved repo then a write, is blocked" 2 "$(shell 'git -C repo status && touch other/src/B.java' "$S")"
check "shell write from inside the approved checkout passes" 0 "$(shell 'touch src/B.java' "$S/repo")"

git -C "$S/repo" switch -q -c feat/y
check "source edit on another branch is blocked" 2 "$(write "$S/repo/src/A.java")"
check "shell write on another branch is blocked" 2 "$(shell 'echo hi > src/f.txt')"
git -C "$S/repo" switch -q feat/x

rm "$S/docs/cases/c1/plan.md"
check "approved case without a plan is blocked" 2 "$(write "$S/repo/src/A.java")"
touch "$S/docs/cases/c1/plan.md"
rm "$S/docs/cases/c1/investigation.md"
touch "$S/docs/cases/c1/codebase.md"
check "codebase.md counts as research" 0 "$(write "$S/repo/src/A.java")"
rm "$S/docs/cases/c1/codebase.md"
touch "$S/docs/cases/c1/research.md"
check "an old research.md alone does not count (migrate first)" 2 "$(write "$S/repo/src/A.java")"
rm "$S/docs/cases/c1/research.md"
touch "$S/docs/cases/c1/investigation.md"

echo "# registry"
printf '{"knowledgeBases":[{"path":"%s/docs","covers":["%s/repo"]}]}' "$S" "$S" > "$T/narrow.json"
check ".approved blocked when covers leave out the knowledge base" 2 "$(write "$S/docs/.approved")" "$T/narrow.json"
mkdir -p "$T/kb/docs/cases"
printf '{"knowledgeBases":[{"path":"%s/kb/docs","covers":["%s"]}]}' "$T" "$S" > "$T/apart.json"
check ".approved of a separate knowledge base is blocked" 2 "$(write "$T/kb/docs/.approved")" "$T/apart.json"
ln -s "$S" "$T/link"
printf '{"knowledgeBases":[{"path":"%s/link/docs","covers":["%s/link"]}]}' "$T" "$T" > "$T/symlink.json"
check "registry via a symlink, approved branch passes" 0 "$(write "$S/repo/src/A.java")" "$T/symlink.json"
git -C "$S/repo" switch -q feat/y
check "registry via a symlink, other branch is blocked" 2 "$(write "$S/repo/src/A.java")" "$T/symlink.json"
git -C "$S/repo" switch -q feat/x

echo "# no registry"
check "knowledge base found upward, approved branch passes" 0 "$(write "$S/repo/src/A.java")" "$NONE"
git -C "$S/repo" switch -q feat/y
check "knowledge base found upward, other branch is blocked" 2 "$(write "$S/repo/src/A.java")" "$NONE"
git -C "$S/repo" switch -q feat/x
mkdir -p "$S/other/docs"
echo site > "$S/other/docs/index.md"
git -C "$S/other" add docs
git -C "$S/other" -c user.email=t@t -c user.name=t commit -q -m docs
check "a repository's own docs/index.md is not the knowledge base" 2 "$(write "$S/other/src/A.java" "$S/other")" "$NONE"
check "a repository's tracked docs/ is not a planning path" 2 "$(write "$S/other/docs/guide.md" "$S/other")" "$NONE"

echo "# knowledge base tracked by a parent repository"
P="$T/shared"
mkdir -p "$P/docs/cases/c2"
touch "$P/docs/INDEX.md" "$P/.claude-phase-gate"
git -C "$P" init -q -b main
printf 'inner/\n' > "$P/.gitignore"
git -C "$P" add .
git -C "$P" -c user.email=t@t -c user.name=t commit -q -m kb
mkdir -p "$P/inner/src"
git -C "$P/inner" init -q -b feat/z
git -C "$P/inner" remote add origin git@github.com:org/inner.git
git -C "$P/inner" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
check "a tracked knowledge base above keeps the gate on" 2 "$(write "$P/inner/src/A.java" "$P/inner")" "$NONE"

echo "# marker in a repository, nothing above"
R="$T/lone"
mkdir -p "$R/docs" "$R/src"
echo guide > "$R/docs/guide.md"
touch "$R/.claude-phase-gate"
git -C "$R" init -q -b main
check "a repository's own docs/ stays closed before approval" 2 "$(write "$R/docs/guide.md" "$R")" "$NONE"
mkdir -p "$T/fresh/src"
touch "$T/fresh/.claude-phase-gate"
check "with the marker, a source edit there is blocked" 2 "$(write "$T/fresh/src/A.java" "$T/fresh")" "$NONE"
check "a new knowledge base in a docs/ that does not exist yet is open" 0 "$(write "$T/fresh/docs/cases/c9/plan.md" "$T/fresh")" "$NONE"

echo "# writes the skills make before a knowledge base is known"
check "writing the registry passes" 0 "$(write "$T/registry.json" "$S/repo")"
check "writing the registry passes with no registry yet" 0 "$(write "$T/new-registry.json" "$S/repo")" "$T/new-registry.json"
mkdir -p "$T/up/repo2/src"
git -C "$T/up/repo2" init -q -b main
touch "$T/up/repo2/.claude-phase-gate"
check "the first case of a new knowledge base next to the repository passes" 0 "$(write "$T/up/docs/cases/c1/case.md" "$T/up/repo2")" "$NONE"
check "a source edit there is still blocked" 2 "$(write "$T/up/repo2/src/A.java" "$T/up/repo2")" "$NONE"

echo "# off"
mkdir -p "$T/plain/proj"
check "no marker anywhere: the gate is off" 0 "$(write "$T/plain/proj/a.txt" "$T/plain/proj")" "$NONE"
check "no marker: .approved still blocked" 2 "$(write "$T/plain/proj/.approved" "$T/plain/proj")" "$NONE"
check "working directory / does not hang" 0 "$(shell 'ls' /)" "$NONE"

echo
echo "$RAN cases, $FAILED failed"
[[ "$FAILED" -eq 0 ]]
