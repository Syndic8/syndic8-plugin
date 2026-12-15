#!/usr/bin/env bash
# Usage: check-commit-identity.sh <base> <head>
# This repository is public, and so is every author, committer and
# Co-authored-by address in its history. Fails if a commit in base..head
# carries an address that is not a company or a no-reply one.
set -euo pipefail
base=$1; head=$2
ALLOWED='@syndic8\.io$|@users\.noreply\.github\.com$|^noreply@github\.com$|^noreply@anthropic\.com$'

fail=0
for sha in $(git rev-list "$base..$head"); do
  short=$(git rev-parse --short "$sha")
  for field in author:%ae committer:%ce; do
    email=$(git show -s --format="${field#*:}" "$sha")
    if ! grep -qiE "$ALLOWED" <<<"$email"; then
      echo "commit $short: ${field%%:*} address is not a syndic8.io or GitHub no-reply address" >&2; fail=1
    fi
  done
  while read -r email; do
    [ -n "$email" ] || continue
    if ! grep -qiE "$ALLOWED" <<<"$email"; then
      echo "commit $short: a Co-authored-by address is not a syndic8.io or no-reply address" >&2; fail=1
    fi
  done < <(git show -s --format=%B "$sha" | sed -nE 's/^[Cc]o-[Aa]uthored-[Bb]y:.*<([^>]+)>.*/\1/p')
done

if [ "$fail" -ne 0 ]; then
  cat >&2 <<'MSG'

check-commit-identity: FAIL. This repository is public. Set the address you
commit with to your GitHub no-reply address (GitHub → Settings → Emails →
"Keep my email addresses private"), then rewrite the commits above:

  git config user.email "<id>+<login>@users.noreply.github.com"
  git rebase -r <base> --exec 'git commit --amend --no-edit --reset-author'
  git push --force-with-lease
MSG
  exit 1
fi
echo "check-commit-identity: OK"
