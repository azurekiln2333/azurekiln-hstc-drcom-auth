# Design

## Boundary

Deployable code is the root shell scripts plus user-created `config.sh`. `origin/` contains original portal reference captures, not an application UI. Tests are development-only Python fixtures.

Remove `openwrt/`, `release/`, and `CAS_AUTH_RESEARCH.md`; update README and focused ignore rules. Preserve shell behavior and existing test work.

## Reversible Archival

Create `../azurekiln-hstc-drcom-auth-luci-archive-20261025.zip`, choosing a unique suffix if needed. Store repository-relative paths and an inventory with source HEAD, date, sizes, and SHA256 digests. Include the removed product paths, both old UI task trees, the diagnostic UI spec, and a copy of the historical journal. Verify every entry before removal. Do not change the adjacent repository.

The coordinator owns backup and local metadata/spec cleanup. The implementer owns product removals, README, and `.gitignore`. The reviewer checks all acceptance criteria. Retain the historical journal with a relocation note rather than erasing its history.

## Compatibility and Rollback

Keep `/etc/drcom`, filenames, config schema, and diagnostic instructions. Document Bash for monitor scripts and POSIX `sh` for authentication entry points. Static CAS POST data may expire; do not claim dynamic RSA features from the deleted package.

Restore removals from the ZIP, or restore tracked historical content from `db8a3c1`. Backup verification is required before deletion. Never restore or rewrite existing edited shell files.
