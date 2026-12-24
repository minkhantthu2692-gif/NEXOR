#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 1 ]]; then
  echo "Usage: ./scripts/set-github-remote.sh https://github.com/OWNER/REPO.git"
  exit 2
fi
url="$1"
if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "$url"
else
  git remote add origin "$url"
fi
echo "origin is now: $(git remote get-url origin)"
