# Prepare script-only repository for archival

## Goal

Make this repository an unambiguous archive of the standalone HSTC Dr.COM shell scripts, with no active LuCI application or IPK distribution files.

## Background

- The user requests script-only archival cleanup and approved task creation on 2026-10-25.
- `openwrt/README.md:1` documents a real historical application; commit `65cca53` introduced this documentation on 2026-05-25. Current HEAD is `db8a3c1`.
- `release/` contains eight IPK versions (1.0.15 through 1.0.22), checksums, and unpacked inspection files.
- `README.md:3` advertises the old package; `CAS_AUTH_RESEARCH.md:5` describes its runtime and UI rather than the standalone implementation.
- Two old UI tasks contain untracked source snapshots for the adjacent modern application. `.trellis/spec/backend/diagnostic-cas-accounts.md:5` identifies that other repository.
- Existing uncommitted shell and test work belongs to the user and must remain byte-for-byte intact.

## Requirements

1. Remove historical LuCI sources, packaging tools, IPKs, unpacked artifacts, and package-specific research notes from the working tree.
2. Preserve removed files in a verified ZIP outside the repository, including misplaced UI task snapshots and their associated spec. Preserve Git history.
3. Document standalone deployment, script roles, actual dependencies, configuration, cron usage, local verification, and archival limitations. Preserve existing diagnostic instructions.
4. Add focused ignore rules for package artifacts and private runtime files.
5. Remove misplaced UI tasks from the active task list and update scope guidance to distinguish this script archive from the adjacent application.

## Acceptance Criteria

- No `openwrt/` or `release/` tree, IPK, LuCI application source, or misplaced UI task snapshot remains in this worktree.
- The external ZIP contains all removed files; entries are verified against original SHA256 digests before removal.
- Pre-existing root shell files, tests, portal reference files, and `.gitattributes` retain their original hashes.
- README commands describe the actual standalone scripts and Bash requirements without directing users to removed packages.
- Existing offline authentication regression tests, shell syntax checks, and `git diff --check` pass.
- Independent review and session results are recorded without changing remote state.

## Out of Scope

- Authentication changes, importing modern CAS/RSA features, or real campus/router requests.
- Editing the adjacent application, deleting Git history, remote Releases/tags, pushing, or changing GitHub archive settings.
- Committing pre-existing user work or removing generic local AI tooling.
