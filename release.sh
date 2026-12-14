#!/bin/bash
# Build the committed sources. Stable tags become Latest, previews stay prereleases.
set -euo pipefail
cd "$(dirname "$0")"
root="$PWD"
repo=zeredy879/MacTube
export GH_HOST=github.com
fail() { printf 'MacTube: %s\n' "$*" >&2; exit 1; }
mode=publish
if [[ "${1:-}" == --package-only ]]; then mode=package; shift; fi
tag="${1:-}"
if [[ $# != 1 || ! "$tag" =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-preview\.[1-9][0-9]{0,3})?$ ]]; then
    fail "Usage: ./release.sh [--package-only] v1.0.0[-preview.1]"
fi
sha=$(git rev-parse --verify HEAD)
version="${tag#v}"
preview=false
if [[ "$tag" == *-preview.* ]]; then preview=true; fi
if [[ "$preview" == false && "$(plutil -extract MacTubeReleaseVersion raw Info.plist)" != "$version" ]]; then
    fail "For a stable release, update Info.plist to match the tag first."
fi
if [[ -n "$(git status --porcelain --untracked-files=normal)" ]]; then
    fail "Commit or set aside local changes before packaging."
fi
if git show-ref --verify --quiet "refs/tags/$tag"; then
    [[ "$(git rev-list -n 1 "$tag")" == "$sha" ]] || fail "$tag belongs to a different commit."
fi

if [[ "$mode" == publish ]]; then
    [[ "$(git branch --show-current)" == main ]] || fail "Publish from main."
    [[ "$(git remote get-url --push origin)" == "https://github.com/$repo.git" ]] ||
        fail "Check origin. Expected https://github.com/$repo.git"
    command -v gh >/dev/null || fail "Install GitHub CLI first."
    login=$(gh api user --jq .login) || fail "Check connectivity and gh auth status."
    [[ "$login" == "${repo%/*}" ]] || fail "Wrong gh account: $login"
fi

# A clean tree prevents stale binaries and untracked files from entering release assets.
mkdir -p "$root/.build-local/modules" "$root/dist"
stage=$(mktemp -d "$root/.build-local/release.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/src" "$stage/assets"
git archive --format=tar "$sha" | tar -xf - -C "$stage/src"
export MACTUBE_MODULE_CACHE="$root/.build-local/modules"
export MACTUBE_VERSION="$version"
echo "Testing $tag at $sha"
(
    cd "$stage/src"
    ./test.sh
    ./build.sh
)
app=MacTube.app
asset="MacTube-$version-macOS-universal.zip"
(
    cd "$stage/assets"
    ditto -c -k --keepParent --norsrc --noextattr --noqtn "$stage/src/.build-local/$app" "$asset"
    ditto -x -k "$asset" "$stage/verify"
    extracted="$stage/verify/$app"
    codesign --verify --deep --strict "$extracted"
    lipo "$extracted/Contents/MacOS/MacTube" -verify_arch arm64 x86_64
    for locale in "$stage/src/Sources/MacTube/Resources/"*.lproj; do
        for file in Localizable.strings InfoPlist.strings; do
            cmp "$locale/$file" "$extracted/Contents/Resources/$(basename "$locale")/$file"
        done
    done
    [[ "$(plutil -extract MacTubeReleaseVersion raw "$extracted/Contents/Info.plist")" == "$version" ]] ||
        fail "Unexpected application version."
    shasum -a 256 "$asset" > SHA256SUMS
    shasum -a 256 -c SHA256SUMS
)
out="$root/dist/$tag"
mkdir -p "$out"
cp "$stage/assets/$asset" "$stage/assets/SHA256SUMS" "$out/"
printf '%s\n' "$sha" > "$out/commit.txt"
echo "Verified $out/$asset"
if [[ "$mode" == package ]]; then exit 0; fi

[[ "$(git rev-parse HEAD)" == "$sha" ]] || fail "HEAD changed while building."
info=$(gh api "repos/$repo" --jq '"\(.full_name) \(.visibility)"')
[[ "$info" == "$repo public" ]] || fail "Unexpected repository or visibility: $info"
if gh release view "$tag" --repo "$repo" --json url --jq .url 2>/dev/null; then
    fail "$tag already has a release. Choose a new preview number."
fi
if ! git show-ref --verify --quiet "refs/tags/$tag"; then
    git tag -a "$tag" "$sha" -m "MacTube $version"
fi
# Scope the credential helper to this push. Never force-update a branch or tag.
git -c credential.helper= -c 'credential.https://github.com.helper=!gh auth git-credential' \
    push --atomic origin "$sha:refs/heads/main" "refs/tags/$tag:refs/tags/$tag"
git branch --set-upstream-to=origin/main main
args=(--repo "$repo" --verify-tag --title "MacTube $version")
if [[ "$preview" == true ]]; then
    args+=(--prerelease --latest=false)
else
    args+=(--latest)
fi
if [[ -s "$stage/src/Docs/$tag.md" ]]; then
    args+=(--notes-file "$stage/src/Docs/$tag.md")
else
    args+=(--generate-notes --notes "macOS 14+ · Apple silicon / Intel · Ad hoc signed, without Apple notarization.")
fi
gh release create "$tag" "$stage/assets/$asset" "$stage/assets/SHA256SUMS" "${args[@]}"
gh release view "$tag" --repo "$repo" --json url,isDraft,isPrerelease,assets \
    --jq "if .isPrerelease == $preview and (.isDraft | not) and (.assets | length) == 2 then .url else error(\"Check release state and assets.\") end"
