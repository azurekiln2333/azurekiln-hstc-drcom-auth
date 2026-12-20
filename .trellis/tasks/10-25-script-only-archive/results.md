# Script-only Archive Cleanup

## Completed Changes

- Moved the 49 legacy product files out of the worktree: `openwrt/`, `release/`, and `CAS_AUTH_RESEARCH.md`.
- Moved 107 metadata files outside this repository: 106 files from two misplaced UI tasks and their diagnostic account spec.
- Updated README with script archive scope, deployment, dependencies, cron usage, diagnostics, and current CAS limitations.
- Added focused ignore rules for private config/runtime state, Python caches, legacy directories, and IPK output.
- Updated backend/frontend scope guidance and retained a relocation note in the historical journal.

## Preservation

External ZIP: `D:/MyNewProject/drcom/azurekiln-hstc-drcom-auth-luci-archive-20261025.zip`.

All 159 ZIP source files were individually verified by size and SHA256 before moving any content. ZIP SHA256: `fdc2f0469522c33421eb813c5707029ceac9094fd4c2ea5a8e798969b94d5845`.

Expanded archived files remain at `D:/MyNewProject/drcom/azurekiln-hstc-drcom-auth-luci-metadata-20261025/`.
Automatic review rejected recursive metadata deletion; reversible relocation succeeded instead.
All 14 preserved files match their pre-cleanup hashes, including the existing private config hash; private config content is not included in the ZIP.

## Verification

- Baseline: 11 offline authentication tests passed in 48.496 seconds.
- Implementer: preserved hashes, backup integrity, ignore positive/negative cases, controlled Chinese manual/inline checks, and whitespace checks passed.
- The requested `scripts/ste-lint-zh.py` command is unavailable because that script does not exist; no unrelated lint tool was added.
- Final independent review passed without product fixes (`review.md`). All 11 offline tests passed in 48.259 seconds, seven distributable scripts passed syntax checks, 159 ZIP source files and 156 relocated files matched their inventories, and all 14 preserved files remained byte-identical. Nine ignore-positive and six ignore-negative cases, spec links, and `git diff --check` passed.

## Git Scope

Working branch: `chore/script-only-archive`.
Pre-existing root script/test/reference changes were preserved without modification or staging.
No commit, push, remote release deletion, hosted repository archival, or adjacent application/router action has occurred.
