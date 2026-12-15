#!/usr/bin/env bash
# Usage: check-staff-only.sh <owner/repo> <pr-number>
# Only Syndic8 staff contribute to this repository. Fails unless the pull
# request was opened by a member of the organization and every commit in it
# is attributed to a member's GitHub account.
# GH_TOKEN must be able to read the organization's members (membership is
# private): a classic token with read:org, or a fine-grained one with
# organization "Members: read".
set -euo pipefail
repo=$1; pr=$2
org=${repo%%/*}

if [ -z "${GH_TOKEN:-}" ]; then
  echo "check-staff-only: GH_TOKEN is empty. Add the ORG_MEMBERS_READ_TOKEN repository secret." >&2
  exit 1
fi
if ! gh api "orgs/$org/members?per_page=1" --silent 2>/dev/null; then
  echo "check-staff-only: the token cannot read $org's members; nothing was checked." >&2
  exit 1
fi

fail=0
is_member() { gh api "orgs/$org/members/$1" --silent 2>/dev/null; }

author=$(gh api "repos/$repo/pulls/$pr" --jq .user.login)
is_member "$author" || { echo "the pull request was opened by $author, who is not a member of the $org organization" >&2; fail=1; }

while IFS=$'\t' read -r sha login; do
  if [ -z "$login" ] || [ "$login" = "null" ]; then
    echo "commit $sha: its author address is not linked to any GitHub account" >&2; fail=1; continue
  fi
  case "$login" in web-flow|*'[bot]') continue ;; esac
  if ! is_member "$login"; then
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
