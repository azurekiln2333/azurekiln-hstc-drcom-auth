# Archive Scope Evidence

- Package documentation first appears at `65cca53` (2026-05-25); HEAD is `db8a3c1`.
- `openwrt/` is a legacy LuCI app and packager. `release/` is checked-in binary/debug output, not standalone-script distribution infrastructure.
- Root scripts and `tests/test_auth_flow.py` have no dependency on either directory. Test fixtures copy only three root auth scripts into a temporary directory.
- `check_connection.sh`, `check_loop.sh`, and `check_network.sh` require Bash. Root authentication entry points use `sh`.
- `origin/` contains original portal JavaScript/config references and remains in scope as reference material.
- Back up and remove misplaced tasks `10-14-auth-page-linkage` and `10-15-diagnostic-cas-account-isolation`; do not mark their work complete. The latter identifies the real app in adjacent `D:/MyNewProject/drcom/luci-drcom-auth`.
- Historical notes may mention LuCI. No active application source, package, or current spec should advertise UI work after cleanup.
- Main owns metadata/spec/journal work; implementer owns product-path removals, README and `.gitignore`; reviewer verifies both.
