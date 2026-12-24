# Releasing Terminalist Edge

The [release script](../scripts/create-github-release.sh) publishes a source-only GitHub release for `rsheyd/terminalist-edge`. Run it with Bash, Git, the Rust toolchain, and an authenticated GitHub CLI (`gh auth login`). You need permission to push to `main` and create tags and releases.

## Prepare the release

1. Start on a clean, up-to-date `main`. The `origin` remote should point to Terminalist Edge.

   ```bash
   git switch main
   git pull --ff-only origin main
   ```

2. Choose the next stable version. Set `version` in `Cargo.toml` and run `cargo check` to refresh `Cargo.lock`.
3. Put the release notes first in `CHANGELOG.md`, under a heading like `## [0.7.4] - Unreleased`. Use a dated heading such as `## [0.7.4] - 2026-12-24` if you already know the release date. The script uses everything up to the next level-two heading.
4. Update the latest release link, source checkout command, and build requirements in `README.md`. The checkout command must match the new tag, for example `git checkout v0.7.4`.
5. Review and commit the release preparation. Check the [CI run](https://github.com/rsheyd/terminalist-edge/actions/workflows/ci.yml) and the [macOS run](https://github.com/rsheyd/terminalist-edge/actions/workflows/macos.yml) for the code being released.

   ```bash
   git diff --check
   git diff
   git add Cargo.toml Cargo.lock CHANGELOG.md README.md
   git commit -m "Prepare Terminalist Edge 0.7.4"
   ```

## Preview and publish

Preview the version, proposed date, and exact notes without modifying files or contacting GitHub.

```bash
./scripts/create-github-release.sh --dry-run
```

When ready, run the script without arguments to publish.

```bash
./scripts/create-github-release.sh
```

The script checks the version and clean branch, runs formatting and locked tests, and compares the binary's `--version` output with the changelog. It dates an `Unreleased` entry in UTC and commits the change. It then pushes `main` and the annotated tag together, creates the GitHub release from those notes, and displays the published release.

If GitHub creation fails after the push, rerun the script from the same commit. It reuses a matching annotated tag and reports an existing stable release. If the tag points elsewhere, stop and inspect it before proceeding. The script never force-pushes or moves a tag.

## Begin the next development cycle

When development resumes, advance `Cargo.toml` and `Cargo.lock` to the next planned development version, for example `0.7.5-dev.1`, and add a corresponding changelog section in a separate commit.
