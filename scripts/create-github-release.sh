#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
repo=rsheyd/terminalist-edge
changelog=CHANGELOG.md

fail() {
  echo "Error: $*" >&2
  exit 1
}

if [[ $# == 0 ]]; then
  dry_run=false
elif [[ $# == 1 && $1 == --dry-run ]]; then
  dry_run=true
else
  echo "Usage: $0 [--dry-run]" >&2
  exit 2
fi

header=$(awk '/^## / { print; exit }' "$changelog")
pattern='^## \[([0-9]+\.[0-9]+\.[0-9]+)\] - (Unreleased|[0-9]{4}-[0-9]{2}-[0-9]{2})$'
[[ $header =~ $pattern ]] || fail "Use ## [X.Y.Z] - Unreleased or ## [X.Y.Z] - YYYY-MM-DD in $changelog."
version=${BASH_REMATCH[1]}
release_date=${BASH_REMATCH[2]}
tag="v$version"
title="Terminalist $version"

notes=$(mktemp "${TMPDIR:-/tmp}/terminalist-release.XXXXXX")
trap 'rm -f "$notes" "$notes.dated"' EXIT
awk '/^## / { if (found) exit; found = 1; next } found && (started || NF) { started = 1; print }' "$changelog" > "$notes"
grep -Eq '^[[:space:]]*[^#[:space:]]' "$notes" || fail "No release notes for $tag."

package_version=$(awk -F'"' '
  /^\[package\]/ { in_package = 1; next }
  /^\[/ { in_package = 0 }
  in_package && /^version[[:space:]]*=/ { print $2; exit }
' Cargo.toml)
[[ $package_version == "$version" ]] || fail "Cargo.toml version $package_version differs from $tag."
grep -Fxq "git checkout $tag" README.md || fail "Update the README install instructions to use $tag."

echo "Release: $tag"
if [[ $release_date == Unreleased ]]; then
  release_date=$(date -u +%F)
  echo "Changelog date: $release_date (will be written before publishing)"
fi
if [[ $dry_run == true ]]; then
  cat "$notes"
  exit 0
fi

for command in cargo gh git; do
  command -v "$command" >/dev/null || fail "Missing required command: $command"
done
[[ $(git branch --show-current) == main ]] || fail "Check out main before publishing."
[[ -z $(git status --porcelain) ]] || fail "Commit or set aside local changes before publishing."
case "$(git remote get-url --push origin)" in
  "https://github.com/$repo"|"https://github.com/$repo.git"|"git@github.com:$repo.git"|"ssh://git@github.com/$repo.git") ;;
  *) fail "origin must push to $repo." ;;
esac

verify_release() {
  gh release view "$tag" --repo "$repo" --json url,name,tagName,isDraft,isPrerelease \
    --jq 'if .isDraft or .isPrerelease then error("Expected a stable release") else . end'
}

gh auth status --hostname github.com
git -c 'credential.helper=!gh auth git-credential' fetch --no-tags origin main
git merge-base --is-ancestor FETCH_HEAD HEAD || fail "Update main from origin before publishing."

# A retry may find the annotated tag already pushed, even if the release failed.
if git ls-remote --exit-code --tags origin "refs/tags/$tag" >/dev/null; then
  git fetch --no-tags origin "refs/tags/$tag:refs/tags/$tag"
else
  [[ $? == 2 ]] || fail "Could not check the remote tag."
fi
if git show-ref --verify --quiet "refs/tags/$tag"; then
  [[ $header != *Unreleased ]] || fail "$tag already exists. Choose a new version."
  [[ $(git cat-file -t "refs/tags/$tag") == tag && $(git rev-parse "refs/tags/$tag^{commit}") == "$(git rev-parse HEAD)" ]] ||
    fail "$tag already exists and is not an annotated tag for HEAD."
  if gh release view "$tag" --repo "$repo" --json url >/dev/null 2>&1; then
    verify_release
    echo "$tag is already published."
    exit 0
  fi
fi

cargo fmt --all -- --check
cargo test --locked
reported=$(cargo run --locked --quiet -- --version)
[[ $reported == "terminalist $version" ]] || fail "Expected terminalist $version, got $reported."
[[ -z $(git status --porcelain) ]] || fail "Validation changed the working tree."

if [[ $header == *Unreleased ]]; then
  awk -v date="$release_date" '!dated && /^## / { sub(/Unreleased$/, date); dated = 1 } { print }' \
    "$changelog" > "$notes.dated"
  cat "$notes.dated" > "$changelog"
  git diff --check -- "$changelog"
  git commit -m "Release Terminalist $version" -- "$changelog"
fi

if ! git show-ref --verify --quiet "refs/tags/$tag"; then
  git tag -a "$tag" -m "$title"
fi
git -c 'credential.helper=!gh auth git-credential' push --atomic origin main "refs/tags/$tag"
gh release create "$tag" --repo "$repo" --title "$title" --notes-file "$notes" --verify-tag --latest
verify_release
