# Implementation Plan

- [x] Inspect tracked content, history, current changes, dependencies, and UI task provenance.
- [x] Record converged requirements, design, acceptance criteria, and context manifests.
- [x] Present final cleanup summary for phase-transition approval (user: "执行", 2026-10-25).
- [x] Snapshot preserved-file hashes; create and verify the external ZIP and inventory (159 files; `backup.json`).
- [x] Activate the task and dispatch a scoped Trellis implementer (branch `chore/script-only-archive`).
- [x] Move misplaced UI task trees/spec outside the repository; update scope guidance and journal relocation note.
- [x] Independently review removals, backup, preserved hashes, README commands, and ignores.
- [x] Run offline tests, syntax checks, and `git diff --check`; capture results.
- [x] Record implementation and review results.
- [ ] Complete the workflow commit gate and task bookkeeping after user confirmation. Preserve pre-existing script/test/tooling work uncommitted.

## Validation

Run `python tests/test_auth_flow.py` with temporary configuration and loopback HTTP only. Parse root scripts with their correct shell, without execution. Compare preserved SHA256 values and ZIP inventory; verify no live LuCI/IPK content remains. Use `git check-ignore` to verify exclusions and normal source visibility.

## Risks

Untracked UI snapshots contain work belonging to another repository: back up before removal. Preserve existing shell bytes and edit README incrementally. Do not stage all changes, rewrite history, mutate remote state, or mark unrelated tasks complete.
