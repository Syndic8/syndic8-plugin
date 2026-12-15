#!/usr/bin/env bash
# Fails if a skill is not wired into the plugin: every skill must be named the
# way its folder is, say when to use it, appear in the README table, be linked
# from at least one sibling skill, and have an eval case that proves it fires.
set -euo pipefail
cd "$(dirname "$0")/.."

fail=0
err() { echo "lint-skill-wiring: $1" >&2; fail=1; }

for dir in syndic8/skills/*/; do
  name=$(basename "$dir")
  file="$dir/SKILL.md"
  short=${name#syndic8-}

  [[ "$name" == syndic8-* ]] || err "$name: skill folders are named syndic8-<domain>"
  grep -qx "name: $name" "$file" || err "$name: frontmatter name must equal the folder name"
  awk '/^---$/{n++; next} n==1' "$file" | grep -q 'Use when' \
    || err "$name: the description must say when to use the skill (\"Use when…\")"
  grep -q "^| \`$name\` |" README.md \
    || err "$name: add a row to the \"What's included\" table in README.md"
  grep -lE "(^|[^a-z0-9-])$name([^a-z0-9-]|$)" syndic8/skills/*/SKILL.md | grep -qv "/$name/" \
    || err "$name: no other skill links to it — add it to a sibling's Related section"
  grep -lE "syndic8-(\(([a-z-]+\|)*$short(\|[a-z-]+)*\)|$short)\"" syndic8/evals/*/graders/skill-fired.md >/dev/null 2>&1 \
    || err "$name: no eval case has a skill-fired grader for it (see syndic8/evals/README.md)"
done

[ "$fail" -eq 0 ] || exit 1
echo "lint-skill-wiring: OK ($(ls -d syndic8/skills/*/ | wc -l | tr -d ' ') skills)"
