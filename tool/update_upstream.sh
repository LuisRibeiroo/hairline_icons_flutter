#!/usr/bin/env bash
# Replace third_party/hairline-icons with an upstream ref, then regenerate.
#
#   tool/update_upstream.sh <commit-or-tag>
#
# Copies svg/, meta.json and LICENSE from https://github.com/Hairline-UI/hairline-icons
# and records the source in VERSION. Review the diff, bump pubspec.yaml and
# CHANGELOG.md, then commit.
set -euo pipefail

ref="${1:?usage: tool/update_upstream.sh <commit-or-tag>}"
upstream="https://github.com/Hairline-UI/hairline-icons"
root="$(cd "$(dirname "$0")/.." && pwd)"
dest="$root/third_party/hairline-icons"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

git -C "$work" init -q
git -C "$work" remote add origin "$upstream"
git -C "$work" fetch -q --depth 1 origin "$ref"
git -C "$work" checkout -q FETCH_HEAD

for required in svg svg/16 meta.json LICENSE package.json; do
  [[ -e "$work/$required" ]] || { echo "upstream $ref has no $required" >&2; exit 1; }
done

commit="$(git -C "$work" rev-parse HEAD)"
version="$(node -p "require('$work/package.json').version")"

rm -rf "$dest"
mkdir -p "$dest"
cp -R "$work/svg" "$dest/svg"
cp "$work/meta.json" "$work/LICENSE" "$dest/"
printf 'upstream: %s\ncommit: %s\nversion: %s\n' "$upstream" "$commit" "$version" > "$dest/VERSION"

node "$root/tool/generate.mjs"
echo "Hairline Icons $version ($commit) vendored. Run flutter test, then bump the package version."
