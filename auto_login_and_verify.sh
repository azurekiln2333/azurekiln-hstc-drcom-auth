#!/bin/sh
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)

CONFIG_FILE="$SCRIPT_DIR/config.sh"
if [ -f "$CONFIG_FILE" ]; then
    . "$CONFIG_FILE"
else
    printf '%s\n' "The config file $CONFIG_FILE is not found." >&2
    exit 1
fi

# The helper returns only the URL on stdout and sends diagnostics to stderr.
if ! AUTHORIZE_URI=$(/bin/sh "$SCRIPT_DIR/get_auth_url.sh"); then
    output_status "$STATUS_LOG_FILE" "Get authorize URL failed; CAS login was not attempted."
    exit 1
fi
if [ -z "$AUTHORIZE_URI" ]; then
    output_status "$STATUS_LOG_FILE" "Get authorize URL failed: empty URL; CAS login was not attempted."
    exit 1
fi

output_status "$STATUS_LOG_FILE" "Attempting to login to HSCAS..."
/bin/sh "$SCRIPT_DIR/hscas_login.sh" "$AUTHORIZE_URI"
LOGIN_EXIT=$?
output_status "$STATUS_LOG_FILE" "Authentication flow finished: exit_code=$LOGIN_EXIT (0=success, 1=CAS login, 2=ticket acquisition, 3=ticket verification)."
exit "$LOGIN_EXIT"
