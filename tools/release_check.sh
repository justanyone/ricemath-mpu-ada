#!/bin/sh
# Offline release check: `tools/release_check.sh [tag]`. Run it on a clean checkout of the release commit.
# Steps (the first red step stops the run, exit 1):
#   metadata: alire.toml has name, description (at most 72 characters), version, licenses, authors,
#             maintainers, maintainers-logins, website and tags, none of them empty; long-description
#             is under 16384 characters, has a Features section, a five-line example and the guide link;
#             website is the GitHub repository
#   tag:      when a tag is given it equals v<version> and, if the tag exists in this repository, points at HEAD
#   worktree: git status shows no change and no untracked file
#   build:    alr -n build --release
#   archive:  tools/check_archive.sh
# No step uses the network. MPUADA_PUBLISH_DRY=1 adds a last step, `alr publish --skip-submit` (it creates no
# pull request). Publishing is the owner's step: neither the gate nor CI sets that variable.
# MPUADA_REPO selects another repository (tests use it).
here=$(cd "$(dirname "$0")" && pwd) || exit 2
command -v alr >/dev/null 2>&1 || PATH="$PATH:$HOME/.local/bin"
export PATH
cd "${MPUADA_REPO:-$here/..}" || exit 2
MPUADA_REPO=$(pwd)
export MPUADA_REPO
tag=${1:-}
step() { echo "== release: $*"; }
red() { echo "== release: red: $*"; exit 1; }
step metadata
python3 -I -c '
import sys, tomllib
try:
    with open("alire.toml", "rb") as handle:
        manifest = tomllib.load(handle)
except (OSError, tomllib.TOMLDecodeError) as error:
    sys.exit("alire.toml unreadable: %s" % error)
bad = []
for key in ("name", "description", "version", "licenses", "website"):
    value = manifest.get(key)
    if not isinstance(value, str) or not value.strip():
        bad.append(key)
for key in ("authors", "maintainers", "maintainers-logins", "tags"):
    value = manifest.get(key)
    if not isinstance(value, list) or not value or not all(isinstance(v, str) and v.strip() for v in value):
        bad.append(key)
if bad:
    sys.exit("missing or empty: " + ", ".join(bad))
if len(manifest["description"]) > 72:
    sys.exit("description has %d characters, the limit is 72" % len(manifest["description"]))
long = manifest.get("long-description")
if not isinstance(long, str) or not long.strip():
    sys.exit("missing or empty: long-description")
if len(long) >= 16384:
    sys.exit("long-description has %d characters, the limit is under 16384" % len(long))
if "## Features" not in long:
    sys.exit("long-description has no Features section")
if "docs/guide/index.md" not in long:
    sys.exit("long-description has no guide link")
blocks = long.split("```")
if len(blocks) != 3 or len(blocks[1].split("\n", 1)[1].strip("\n").splitlines()) != 5:
    sys.exit("long-description needs one five-line example in a code block")
if not manifest["website"].startswith("https://github.com/"):
    sys.exit("website must point to the GitHub repository")
' 2>&1 || red "manifest metadata"
step tag
if [ -n "$tag" ]; then
  version=$(python3 -I -c 'import tomllib; print(tomllib.load(open("alire.toml", "rb"))["version"])') || red "version unreadable"
  [ "$tag" = "v$version" ] || red "tag $tag does not match version $version (expected v$version)"
  if git rev-parse -q --verify "refs/tags/$tag" >/dev/null; then
    [ "$(git rev-parse "$tag^{commit}")" = "$(git rev-parse HEAD)" ] || red "tag $tag does not point at HEAD"
  fi
fi
step worktree
[ -z "$(git status --porcelain)" ] || red "worktree is not clean"
step build
nice -n 10 alr -n build --release || red "alr -n build --release failed"
step archive
"$here/check_archive.sh" || red "archive check failed"
if [ "${MPUADA_PUBLISH_DRY:-}" = "1" ]; then
  step publish-dry-run
  alr publish --skip-submit || red "alr publish --skip-submit failed"
fi
echo "== release: green"
