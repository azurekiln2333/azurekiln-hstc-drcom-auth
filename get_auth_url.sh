#!/bin/sh
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
umask 077

CONFIG_FILE="$SCRIPT_DIR/config.sh"
if [ -f "$CONFIG_FILE" ]; then
    # stdout is the URL-only interface used by both login entry points.
    . "$CONFIG_FILE" >&2
else
    printf '%s\n' "The config file $CONFIG_FILE is not found." >&2
    exit 1
fi
mkdir -p "$LOG_DIR" "$COOKIE_DIR" "$RESPONSE_DIR" || exit 1

log_status() {
    output_status "$STATUS_LOG_FILE" "$1" >&2
}

BODY_FILE="$RESPONSE_DIR/authorize_response.json"
AUTHORIZE_HEADERS="$COOKIE_DIR/authorize_headers.txt"
ERROR_FILE="$RESPONSE_DIR/authorize_curl_error.txt"
if ! { : > "$BODY_FILE" && : > "$AUTHORIZE_HEADERS" && : > "$ERROR_FILE"; }; then
    log_status 'Cannot write authorize response files. Check storage space and permissions.'
    exit 1
fi

case "$AUTHORIZATION_API" in
    *[[:space:]]*|'') log_status 'Invalid AUTHORIZATION_API in config.sh.'; exit 1 ;;
    http://?*|https://?*) ;;
    *) log_status 'Invalid AUTHORIZATION_API in config.sh.'; exit 1 ;;
esac

log_status "[AUTHORIZE GET] Sending identity_login request: $AUTHORIZATION_API"
HTTP_CODE=$(curl -sS --connect-timeout "${CURL_CONNECT_TIMEOUT:-10}" --max-time "${CURL_MAX_TIME:-30}" \
    -H "User-Agent: $USER_AGENT" -G "$AUTHORIZATION_API" \
    -D "$AUTHORIZE_HEADERS" -o "$BODY_FILE" -w '%{http_code}' \
    --data-urlencode "login_method=$LOGIN_METHOD" \
    --data-urlencode "wlan_user_ip=$TERM_IP" \
    --data-urlencode "wlan_user_ipv6=$TERM_IPV6" \
    --data-urlencode "wlan_user_mac=$TERM_MAC" \
    --data-urlencode "wlan_ac_ip=$WLAN_AC_IP" \
    --data-urlencode "wlan_ac_name=$WLAN_AC_NAME" \
    --data-urlencode "authex_enable=$AUTHEX_ENABLE" \
    --data-urlencode "mac_type=$MAC_TYPE" \
    --data-urlencode "jsVersion=$JS_VERSION" 2> "$ERROR_FILE")
CURL_EXIT=$?
log_status "[AUTHORIZE GET] curl_exit=$CURL_EXIT HTTP=${HTTP_CODE:-000}; body: $BODY_FILE; headers: $AUTHORIZE_HEADERS; curl errors: $ERROR_FILE"
if [ "$CURL_EXIT" -ne 0 ]; then
    log_status "Get authorize URL failed: $(head -c 1000 "$ERROR_FILE" | tr '\r\n' '  ')"
    exit 1
fi
if [ "$HTTP_CODE" != 200 ]; then
    log_status "Get authorize URL failed: expected HTTP 200, received HTTP ${HTTP_CODE:-000}. Inspect $BODY_FILE"
    exit 1
fi

# Match the JSON fields in either JSON or JSONP without decoding the service URL.
JSON=$(tr -d '\r\n' < "$BODY_FILE")
RESULT=$(printf '%s\n' "$JSON" | grep -o '"result"[[:space:]]*:[[:space:]]*[^,}]*' | head -n 1 | cut -d ':' -f 2- | tr -d ' "[:space:]')
log_status "[AUTHORIZE GET] result=${RESULT:-<missing>}"
if [ "$RESULT" != 1 ] && [ "$RESULT" != ok ]; then
    MSG=$(printf '%s\n' "$JSON" | sed -n 's/.*"msg"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -c 300)
    log_status "Get authorize URL failed: ${MSG:-missing or unsuccessful result field}. Inspect $BODY_FILE"
    exit 1
fi

AUTHORIZE_URI=$(printf '%s\n' "$JSON" | sed -n 's/.*"authorize_uri"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | sed 's#\\/#/#g; s/\\u0026/\&/g; s/\\u003[dD]/=/g')
case "$AUTHORIZE_URI" in
    *[[:space:]]*|'') log_status 'Get authorize URL failed: result succeeded but authorize_uri is empty or invalid.'; exit 1 ;;
    http://?*|https://?*) ;;
    *) log_status 'Get authorize URL failed: authorize_uri is not an http(s) URL.'; exit 1 ;;
esac
log_status "Successfully obtained authorize URL: $AUTHORIZE_URI"
printf '%s\n' "$AUTHORIZE_URI"
