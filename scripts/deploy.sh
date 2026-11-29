#!/usr/bin/env bash
# Build and publish dist/ to the gh-pages branch (what GitHub Pages serves).
#
# The live game sits at the site root and previews sit in folders beside it
# (/quick/, /fight/, /port/ ...). This replaces only the live game's files and
# keeps every preview folder: a top-level folder with its own index.html that
# the new build doesn't have. It adds a commit (no force push), so the last
# live build can be put back by reverting that commit.
#   DRY=1 bash scripts/deploy.sh   # show what would be kept and replaced, push nothing
set -euo pipefail
cd "$(dirname "$0")/.."
node build.mjs
REMOTE=$(git remote get-url origin)
TMP=$(mktemp -d)
git clone -q --depth 1 --branch gh-pages "$REMOTE" "$TMP"
OLD=$(grep -o 'tbb-[0-9]\{12\}' "$TMP/sw.js" 2>/dev/null | head -1 || echo none)
shopt -s dotglob nullglob
for e in "$TMP"/*; do
  n=$(basename "$e")
  [ "$n" = ".git" ] && continue
  if [ -d "$e" ] && [ -f "$e/index.html" ] && [ ! -e "dist/$n" ]; then
    echo "keep preview /$n/"
    continue
  fi
  rm -rf "$e"
done
cp -r dist/. "$TMP"/
cd "$TMP"
NEW=$(grep -o 'tbb-[0-9]\{12\}' sw.js | head -1)
git add -A
if [ -n "${DRY:-}" ]; then
  git status --short | awk '{print $2}' | cut -d/ -f1 | sort | uniq -c
  echo "DRY run: would deploy $NEW (live now: $OLD)"
  exit 0
fi
git commit -q -m "Deploy $NEW (was $OLD)"
git push -q origin gh-pages
echo "Deployed $NEW to gh-pages (was $OLD)"
