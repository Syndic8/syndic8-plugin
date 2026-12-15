#!/usr/bin/env bash
# Usage: TOKEN=<github token> check-token-expiry.sh <secret-name> [warn-days]
# GitHub reports a token's expiry in a response header on every call made with
# it. Fails when the token is rejected or expires within warn-days (default 30).
# The organization caps token lifetime at 366 days, so every stored token
# comes up for renewal at least once a year.
set -euo pipefail
name=$1; warn=${2:-30}

if [ -z "${TOKEN:-}" ]; then
  echo "$name: the secret is empty or not set" >&2; exit 1
fi

headers=$(curl -sS -D - -o /dev/null -H "Authorization: Bearer $TOKEN" https://api.github.com/rate_limit)
status=$(printf '%s' "$headers" | awk 'NR==1{print $2}')
if [ "$status" != "200" ]; then
  echo "$name: GitHub rejected the token (HTTP $status). It has expired or been revoked; replace it." >&2; exit 1
fi

expires=$(printf '%s' "$headers" | tr -d '\r' | sed -nE 's/^github-authentication-token-expiration: *//Ip')
if [ -z "$expires" ]; then
  echo "$name: valid, and GitHub reports no expiry date for it"; exit 0
fi

days=$(python3 - "$expires" <<'PY'
import sys
from datetime import datetime, timezone
raw = sys.argv[1].replace(" UTC", "").strip()
expires = datetime.strptime(raw[:19], "%Y-%m-%d %H:%M:%S").replace(tzinfo=timezone.utc)
print((expires - datetime.now(timezone.utc)).days)
PY
)
if [ "$days" -le "$warn" ]; then
  echo "$name: expires in $days days ($expires). Create a replacement and store it under the same secret name." >&2; exit 1
fi
echo "$name: valid for $days more days (expires $expires)"
