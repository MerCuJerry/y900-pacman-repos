#!/usr/bin/env bash
set -euo pipefail

# Compare gitlinks and ignore rules from the same tree.
packages_at() {
  git ls-tree "$1" | awk '$1 == "160000" {print $4, $3}' > "$tmp/tree"
  git show "$1:.github/package-ignore" > "$tmp/ignore"
  awk 'FILENAME == ARGV[1] {ignore[$0]; next} !($1 in ignore)' "$tmp/ignore" "$tmp/tree"
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
base=
case "$GITHUB_EVENT_NAME" in
  pull_request) base=$BASE_SHA ;;
  push)
    if git show-ref --verify --quiet refs/tags/rolling; then
      base=refs/tags/rolling
    fi ;;
  workflow_dispatch) ;;
  *) exit 1 ;;
esac

packages_at HEAD > "$tmp/current"
touch "$tmp/previous"
if [[ -n $base ]]; then
  packages_at "$base" > "$tmp/previous"
fi
jq -Rnce '[inputs | split(" ")[0]] | select(length > 0 and all(.[]; test("^[a-zA-Z0-9][a-zA-Z0-9._-]*$")))' < "$tmp/current" > "$tmp/all"
echo "all=$(cat "$tmp/all")"
awk 'FILENAME == ARGV[1] {old[$0]; next} !($0 in old) {print $1}' "$tmp/previous" "$tmp/current" |
  jq -Rnc '[inputs]' | sed 's/^/packages=/'
if cmp -s "$tmp/current" "$tmp/previous"; then
  echo "publish=false"
else
  echo "publish=true"
fi
