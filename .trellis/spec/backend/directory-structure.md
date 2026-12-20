# Script Archive Scope

This repository archives the standalone shell implementation deployed to `/etc/drcom`.
It has no application frontend, UCI service, or IPK build/distribution pipeline.
Historical legacy package files remain recoverable from Git at `db8a3c1`.

## Layout and Commands

- Root `*.sh`: deployable scripts and `config_example.sh`, copied to private `config.sh` by the operator.
- `auto_login_and_verify.sh`, `get_auth_url.sh`, `hscas_login.sh`: authentication entry points using `sh`.
- `check_loop.sh`, `check_network.sh`, `check_connection.sh`: monitoring chain requiring Bash, including direct executable script calls.
- `crontab.txt`: example scheduler entry invoking `/etc/drcom/check_loop.sh`.
- `origin/`: original portal JavaScript and configuration captures, used only as reference material.
- `tests/test_auth_flow.py`: offline regression fixture with temporary configuration and loopback HTTP.
- `.trellis/` and platform helper directories: local development context, not deployable product files.

## Boundaries

`openwrt/`, `release/`, `*.ipk`, and IPK checksum output are excluded from the working distribution.
Do not copy source snapshots, package binaries, UI tasks, or account-routing specs from the adjacent modern LuCI application into this repository.
Historical journal references describe past work and do not establish current source ownership.

Keep `/etc/drcom`, script names, `config.sh` variables, and diagnostics compatible when changing the archive.
Private `config.sh`, `info/`, `logs/`, and `responses/` are runtime state and must remain ignored.
The standalone CAS implementation uses configured POST data; do not document dynamic RSA/public-key features that belong to a different implementation.

## Verification

Run `python tests/test_auth_flow.py`; its server and credentials are local test fixtures.
Use syntax-only `sh -n` or `bash -n` according to each script's actual shell requirements.
Check all scripts, tests, and portal references remain visible to Git while private state and package artifacts remain ignored.
No live campus request or router action is needed for repository layout cleanup.
