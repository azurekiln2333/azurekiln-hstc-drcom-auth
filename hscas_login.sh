#!/bin/sh
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
umask 077

CONFIG_FILE="$SCRIPT_DIR/config.sh"
if [ -f "$CONFIG_FILE" ]; then
    . "$CONFIG_FILE"
else
    printf '%s\n' "The config file $CONFIG_FILE is not found." >&2
    exit 1
fi

mkdir -p "$LOG_DIR" "$COOKIE_DIR" "$RESPONSE_DIR" || exit 1

# Never print the POST body, cookies, or the service ticket in diagnostic logs.
redact_url() {
    printf '%s' "$1" | sed 's/\([?&]ticket=\)[^&#]*/\1[redacted]/g'
}

valid_http_url() {
    case "$1" in
        *[[:space:]]*) return 1 ;;
        http://?*|https://?*) return 0 ;;
        *) return 1 ;;
    esac
}

response_hints() {
    local body="$1"
    if [ ! -s "$body" ]; then
        output_status "$STATUS_LOG_FILE" "Response body is empty."
        return
    fi
    if grep -Eq "name=[\"'](execution|password)[\"']" "$body"; then
        output_status "$STATUS_LOG_FILE" "Response contains a CAS login form; an authenticated session has not been confirmed. Saved execution/password data may be expired."
    fi
    if grep -Eqi 'captcha|验证码|驗證碼' "$body"; then
        output_status "$STATUS_LOG_FILE" "Response contains captcha markers; inspect the saved page to see whether verification is required."
    fi
    if grep -q 'successRedirectUrl' "$body"; then
        output_status "$STATUS_LOG_FILE" "Response contains successRedirectUrl; this marker alone does not prove login succeeded."
    fi
}

# Keep body, headers, curl diagnostics, and status code separate. These globals
# always describe this request, even if curl fails before receiving a response.
http_request() {
    local stage="$1" body="$2" headers="$3" url="$4"
    shift 4
    local errors="${body}.curl-error.txt" metrics curl_exit remote_ip elapsed content_type bytes
    HTTP_CODE=000
    HTTP_LOCATION=
    if ! { : > "$body" && : > "$headers" && : > "$errors"; }; then
        output_status "$STATUS_LOG_FILE" "[$stage] Cannot write response files. Check storage space and permissions."
        return 1
    fi

    output_status "$STATUS_LOG_FILE" "[$stage] Request: $(redact_url "$url")"
    metrics=$(curl -sS --connect-timeout "${CURL_CONNECT_TIMEOUT:-10}" --max-time "${CURL_MAX_TIME:-30}" \
        -H "User-Agent: $USER_AGENT" -b "$COOKIE_FILE" -c "$COOKIE_FILE" \
        -D "$headers" -o "$body" \
        -w '%{http_code}|%{remote_ip}|%{time_total}|%{content_type}' \
        "$@" "$url" 2> "$errors")
    curl_exit=$?
    HTTP_CODE=${metrics%%|*}
    HTTP_CODE=${HTTP_CODE:-000}
    remote_ip=$(printf '%s' "$metrics" | cut -d '|' -f 2)
    elapsed=$(printf '%s' "$metrics" | cut -d '|' -f 3)
    content_type=$(printf '%s' "$metrics" | cut -d '|' -f 4)
    bytes=$(wc -c < "$body" | tr -d '[:space:]')
    HTTP_LOCATION=$(awk '
        /^HTTP\// { location = "" }
        tolower($1) == "location:" {
            sub(/^[^:]*:[ \t]*/, ""); sub(/\r$/, ""); location = $0
        }
        END { print location }
    ' "$headers")

    output_status "$STATUS_LOG_FILE" "[$stage] curl_exit=$curl_exit HTTP=$HTTP_CODE remote_ip=${remote_ip:-unknown} time=${elapsed:-unknown}s content_type=${content_type:-unknown} body_bytes=$bytes"
    output_status "$STATUS_LOG_FILE" "[$stage] Location: $(redact_url "${HTTP_LOCATION:-<none>}")"
    output_status "$STATUS_LOG_FILE" "[$stage] Saved body: $body; headers: $headers; curl errors: $errors"
    if [ -s "$errors" ]; then
        output_status "$STATUS_LOG_FILE" "[$stage] curl error: $(redact_url "$(head -c 1000 "$errors" | tr '\r\n' '  ')")"
    fi
    return "$curl_exit"
}

AUTHORIZE_URI=${1:-}
if [ -z "$AUTHORIZE_URI" ]; then
    output_status "$STATUS_LOG_FILE" "No authorize URL supplied; requesting one from Dr.COM."
    if ! AUTHORIZE_URI=$(/bin/sh "$SCRIPT_DIR/get_auth_url.sh"); then
        output_status "$STATUS_LOG_FILE" "Failed to obtain authorize URL; CAS login was not attempted."
        exit 2
    fi
fi
if ! valid_http_url "$AUTHORIZE_URI"; then
    output_status "$STATUS_LOG_FILE" "Invalid or empty authorize URL; expected one http(s) URL."
    exit 2
fi
if ! valid_http_url "$HSCAS_LOGIN_URL"; then
    output_status "$STATUS_LOG_FILE" "Invalid HSCAS_LOGIN_URL in config.sh."
    exit 1
fi
if [ -z "${LOGIN_POSTBODY:-}" ]; then
    output_status "$STATUS_LOG_FILE" "HSCAS login failed: LOGIN_POSTBODY is empty in config.sh."
    exit 1
fi

output_status "$LOG_FILE" "Received AUTHORIZE URI: $(redact_url "$AUTHORIZE_URI")"
if ! http_request 'CAS POST' "$POST_RESPONSE_CONTENT" "$COOKIE_DIR/post_headers.txt" "$HSCAS_LOGIN_URL" \
    --data "$LOGIN_POSTBODY"; then
    output_status "$STATUS_LOG_FILE" "HSCAS login failed: POST transport error (HTTP $HTTP_CODE); see curl diagnostics above."
    exit 1
fi

case "$HTTP_CODE" in
    302|303)
        # Some CAS deployments return the service ticket directly after POST.
        ;;
    200)
        if ! grep -Eq 'successRedirectUrl|登录成功|Log In Successful' "$POST_RESPONSE_CONTENT"; then
            response_hints "$POST_RESPONSE_CONTENT"
            output_status "$STATUS_LOG_FILE" "HSCAS login failed: HTTP 200 without a recognized success marker. Inspect $POST_RESPONSE_CONTENT"
            exit 1
        fi
        output_status "$STATUS_LOG_FILE" "CAS POST returned HTTP 200 with a success marker; checking for a service ticket."
        if ! http_request 'TICKET GET' "$GET_RESPONSE_CONTENT" "$HEADERS_FILE" "$AUTHORIZE_URI"; then
            output_status "$STATUS_LOG_FILE" "Failed to obtain ticket: GET transport error (HTTP $HTTP_CODE); see curl diagnostics above."
            exit 2
        fi
        case "$HTTP_CODE" in
            302|303) ;;
            *)
                response_hints "$GET_RESPONSE_CONTENT"
                output_status "$STATUS_LOG_FILE" "Failed to obtain ticket: expected HTTP 302/303 with Location, received HTTP $HTTP_CODE. Inspect $GET_RESPONSE_CONTENT"
                exit 2
                ;;
        esac
        ;;
    *)
        response_hints "$POST_RESPONSE_CONTENT"
        output_status "$STATUS_LOG_FILE" "HSCAS login failed: POST returned HTTP $HTTP_CODE. Inspect $POST_RESPONSE_CONTENT"
        exit 1
        ;;
esac

LOCATION=$HTTP_LOCATION
if ! valid_http_url "$LOCATION"; then
    output_status "$STATUS_LOG_FILE" "Failed to obtain ticket: HTTP $HTTP_CODE has a missing or invalid Location header."
    exit 2
fi
if ! printf '%s\n' "$LOCATION" | grep -Eq '[?&]ticket=[^&#[:space:]]+'; then
    output_status "$STATUS_LOG_FILE" "Failed to obtain ticket: redirect has no service ticket. CAS may have returned to login or another verification page."
    exit 2
fi

output_status "$STATUS_LOG_FILE" "Service ticket received; verifying with the Dr.COM portal."
if ! http_request 'TICKET VERIFY GET' "$THIRD_GET_RESPONSE_CONTENT" "$COOKIE_DIR/verify_headers.txt" "$LOCATION"; then
    output_status "$STATUS_LOG_FILE" "Ticket verification failed: transport error (HTTP $HTTP_CODE); see curl diagnostics above."
    exit 3
fi
case "$HTTP_CODE" in
    302|303)
        output_status "$STATUS_LOG_FILE" "Ticket verification successful (HTTP $HTTP_CODE)."
        exit 0
        ;;
    *)
        response_hints "$THIRD_GET_RESPONSE_CONTENT"
        output_status "$STATUS_LOG_FILE" "Ticket verification failed: expected HTTP 302/303, received HTTP $HTTP_CODE. Inspect $THIRD_GET_RESPONSE_CONTENT"
        exit 3
        ;;
esac
