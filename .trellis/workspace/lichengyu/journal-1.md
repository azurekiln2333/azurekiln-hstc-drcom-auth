# Journal - lichengyu (Part 1)

> AI development session journal
> Started: 2026-10-12

---

## Archive relocation note (2026-10-25)

The UI task records and diagnostic account spec referenced below belong to the adjacent LuCI application.
They were preserved in `D:/MyNewProject/drcom/azurekiln-hstc-drcom-auth-luci-archive-20261025.zip` and moved outside this repository to `D:/MyNewProject/drcom/azurekiln-hstc-drcom-auth-luci-metadata-20261025/`.
The entries below are historical; they do not describe an active UI component of this script archive.

## 2026-10-15: Diagnostic CAS account isolation

Task: `.trellis/tasks/10-15-diagnostic-cas-account-isolation/`. Located the actual modern LuCI app in adjacent `D:/MyNewProject/drcom/luci-drcom-auth`; the current workspace contains an older app. Diagnosed the shared selector's `account_set_active` RPC writing `main.active_account`, resetting the account's lockout and regenerating global config. Implemented local diagnostic selection, explicit backend account/config routing, per-account diagnostic responses and stale A/B/A callback guards. Applied eight reviewed files to the adjacent repo with filesystem escalation; verified live bytes match the tested copy and `git diff --check` passes. Ten offline test scripts and source syntax checks pass; immutable baseline fails the new regression as expected. Added executable account-routing spec under backend/. No live CAS/router actions, commits or pushes. Changes are ready for review; task remains available before commit/archive.

### Follow-up: Router deployment by Pi

User explicitly requested deployment via the existing Pi agent. Handed off through Herdr `wS:p3`; Pi installed `luci-app-drcom-auth 2.3.1-1` on the existing Kwrt router, verified five deployed SHA256 hashes, shell syntax and five HTTP 200 resources, and preserved active account, credentials and disabled service state without real CAS requests or service restart. Backup: `/root/drcom-auth-backup-20261015-172744/`. Deployment report: task `deploy-result.md`. Code remains uncommitted; no pushes.

