#!/usr/bin/env bash
# Usage: check-staff-only.sh <owner/repo> <pr-number> <pr-author-association>
# Only Syndic8 staff contribute to this repository. Fails unless the pull
# request was opened by a member of the organization and every commit in it
# is attributed to a member's GitHub account. Needs GH_TOKEN.
set -euo pipefail
repo=$1; pr=$2; association=$3
org=${repo%%/*}

fail=0
case "$association" in
  OWNER|MEMBER) ;;
  *) echo "the pull request author is not a member of the $org organization (association: $association)" >&2; fail=1 ;;
esac

while IFS=$'\t' read -r sha login; do
  if [ -z "$login" ] || [ "$login" = "null" ]; then
    echo "commit $sha: its author address is not linked to any GitHub account" >&2; fail=1; continue
  fi
  case "$login" in web-flow|*'[bot]') continue ;; esac
  if ! gh api "orgs/$org/members/$login" --silent 2>/dev/null; then
    echo "commit $sha: authored by $login, who is not a member of the $org organization" >&2; fail=1
  fi
done < <(gh api "repos/$repo/pulls/$pr/commits" --paginate --jq '.[] | [.sha[0:7], (.author.login // "null")] | @tsv')

if [ "$fail" -ne 0 ]; then
  cat >&2 <<'MSG'

check-staff-only: FAIL. Only Syndic8 staff contribute to this repository.
If a commit shows someone else's name, the machine it was made on has
another person's git identity configured: run `git config --global user.name`
and `git config --global user.email`, set them to your own, and re-author
the commits (CONTRIBUTING.md has the commands).
MSG
  exit 1
fi
echo "check-staff-only: OK"
