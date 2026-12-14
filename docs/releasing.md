# Releasing

This page is the release procedure for `math_prime_util`. Publishing to the Alire index is the owner's step: nothing
in the repository runs `alr publish`, pushes a tag, or handles a GitHub token.

## Tag rules

- A tag is `vMAJOR.MINOR.PATCH`, for example `v1.0.0`, and equals the `version` in `alire.toml`.
- A tag is annotated. Its message is the CHANGELOG section of that version.
- A tag is made only on `main`, and only on a commit that passed the checks below.
- A tag is never moved or deleted. Alire resolves a tag to its commit when it publishes, so a release cannot change
  after publication. If a tag is wrong, release the next version instead.

## Branch flow

Work lands on `dev-mpuada-NNN` branches through pull requests. The release commit reaches `main` by fast-forward
from the `dev-mpuada-NNN` branch that holds it. Merges that create a commit on `main` are not used for releases.

## Steps

1. On `main`, with a clean tree, set `version` in `alire.toml` to the release version and add its `## [VERSION]`
   section to `CHANGELOG.md`.
2. Run the tag tool: `sh tools/tag_release.sh VERSION`. It refuses unless the tree is clean, HEAD is on `main`,
   `alire.toml` has `version = VERSION`, `CHANGELOG.md` has a `[VERSION]` section, and both
   `sh tools/release_check.sh vVERSION` and `sh tools/gate.sh` are green. Then it dates the section in one commit
   `Release VERSION`, creates the annotated tag `vVERSION`, and prints the two push commands. It runs neither.
3. Push the release commit first, then the tag. Alire needs both on the remote:
   `git push origin main` and `git push origin vVERSION`.
4. Dry run of the publishing checks (no pull request is created):
   `MPUADA_PUBLISH_DRY=1 sh tools/release_check.sh vVERSION`. It runs `alr publish --skip-submit` as its last step.
5. Publish: `alr publish . vVERSION`. The GitHub token is a classic token with scope `public_repo`, read from the
   `GH_TOKEN` environment variable. Do not put it in a file.
6. `alr publish` opens a draft pull request on `alire-project/alire-index`. Once its checks pass, mark it ready for
   review.
7. The first release of a crate is approved by an index maintainer by hand. Later releases are merged when the index
   checks are green.

A GitHub Release with the CHANGELOG section as its body is created by `.github/workflows/release.yml` when the tag is
pushed. That workflow runs the gate first.
