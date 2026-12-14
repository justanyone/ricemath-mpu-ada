#!/bin/sh
# Tag a release: `tools/tag_release.sh VERSION` (VERSION is MAJOR.MINOR.PATCH, for example 1.0.0).
# It tags only a checked release commit and never moves, replaces or deletes a tag. It refuses (exit 1, nothing
# changed) unless all of these hold:
#   VERSION is MAJOR.MINOR.PATCH and the tag vVERSION does not exist yet;
#   the worktree is clean and HEAD is on main;
#   alire.toml has version = VERSION and CHANGELOG.md has exactly one "## [VERSION]" section;
#   tools/release_check.sh vVERSION and tools/gate.sh are green, and they leave the worktree clean.
# Then it sets the CHANGELOG date (UNRELEASED becomes the UTC date) in one commit 'Release VERSION', creates the
# annotated tag vVERSION whose message is the CHANGELOG section, and prints the two push commands. It runs no push
# and no publish: those are the owner's steps (docs/releasing.md).
version=${1:-}
here=$(cd "$(dirname "$0")" && pwd) || exit 2
root=$(cd "$here/.." && pwd) || exit 2
cd "$root" || exit 2
fail() { echo "tag_release: refused: $*" >&2; exit 1; }
printf '%s\n' "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || fail "VERSION must be MAJOR.MINOR.PATCH, got '$version'"
tag="v$version"
git rev-parse -q --verify "refs/tags/$tag" >/dev/null && fail "tag $tag exists; tags are never moved or replaced"
[ -z "$(git status --porcelain)" ] || fail "the worktree is not clean"
branch=$(git symbolic-ref -q --short HEAD) || fail "HEAD is detached"
[ "$branch" = main ] || fail "HEAD is on '$branch', not main"
manifest_version=$(python3 -I -c 'import tomllib
with open("alire.toml", "rb") as handle:
    print(tomllib.load(handle)["version"])' 2>/dev/null) || manifest_version=""
[ "$manifest_version" = "$version" ] || fail "alire.toml version is '$manifest_version', not $version"
grep -Fq "## [$version]" CHANGELOG.md || fail "CHANGELOG.md has no [$version] section"
sh tools/release_check.sh "$tag" || fail "tools/release_check.sh $tag is red"
sh tools/gate.sh || fail "tools/gate.sh is red"
[ -z "$(git status --porcelain)" ] || fail "the checks changed the worktree"
day=$(date -u +%Y-%m-%d)
notes=$(mktemp) || fail "no temporary file"
python3 -I -c '
import re, sys
version, day, out = sys.argv[1], sys.argv[2], sys.argv[3]
with open("CHANGELOG.md", encoding="utf-8") as handle:
    lines = handle.read().split("\n")
ends = [i for i, line in enumerate(lines) if line.startswith("## [") or re.match(r"\[[^\]]+\]: ", line)]
mine = [i for i, line in enumerate(lines) if re.match(r"## \[%s\](?: |$)" % re.escape(version), line)]
if len(mine) != 1:
    sys.exit("CHANGELOG.md needs exactly one [%s] section" % version)
start = mine[0]
end = next((i for i in ends if i > start), len(lines))
if "UNRELEASED" in lines[start]:
    lines[start] = lines[start].replace("UNRELEASED", day, 1)
    with open("CHANGELOG.md", "w", encoding="utf-8") as handle:
        handle.write("\n".join(lines))
section = lines[start:end]
while section and not section[-1].strip():
    section.pop()
with open(out, "w", encoding="utf-8") as handle:
    handle.write("\n".join(section) + "\n")
' "$version" "$day" "$notes" || { rm -f "$notes"; fail "CHANGELOG.md section could not be prepared"; }
if ! git diff --quiet -- CHANGELOG.md; then
  git add CHANGELOG.md && git commit -q -m "Release $version" || { rm -f "$notes"; fail "release commit failed"; }
fi
git tag -a --cleanup=verbatim "$tag" -F "$notes" || { rm -f "$notes"; fail "tagging $tag failed"; }
rm -f "$notes"
echo "tag_release: created annotated tag $tag on $(git rev-parse --short HEAD) (not pushed)."
echo "Push when ready. This script does not run these:"
echo "  git push origin main"
echo "  git push origin $tag"
