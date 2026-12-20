"""Run with Python 3 and sh/curl (Git for Windows also works).

Uses only a loopback HTTP server and temporary dummy credentials/configuration.
"""

import json
import os
from pathlib import Path
import shutil
import socket
import subprocess
import tempfile
import threading
import unittest
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit


ROOT = Path(__file__).resolve().parents[1]
SHELL = os.environ.get("AUTH_TEST_SHELL") or shutil.which("sh")
REDIRECT_BODY = "<html>A nonempty redirect body must not become the HTTP status.</html>"
LOGIN_FORM = '<form><input name="execution" value="private-execution"><input name="password" value="private-password"></form>'


class PortalHandler(BaseHTTPRequestHandler):
    def log_message(self, *_args):
        pass

    def respond(self, status, body, location=None, cookie=None):
        encoded = body.encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(encoded)))
        if location is not None:
            self.send_header("lOcAtIoN", location)
        if cookie:
            self.send_header("Set-Cookie", cookie + "; Path=/")
        self.end_headers()
        self.wfile.write(encoded)

    def handle_request(self):
        case = self.server.case
        path = urlsplit(self.path).path
        body = self.rfile.read(int(self.headers.get("Content-Length", "0")))
        case.requests.append((self.command, self.path, self.headers.get("Cookie", ""), body))
        if case.settings.get("drop_path") == path:
            self.connection.shutdown(socket.SHUT_RDWR)
            self.connection.close()
            return
        if path == "/portal":
            payload = {"result": 1, "authorize_uri": case.authorize_uri}
            payload.update(case.settings.get("portal_payload", {}))
            response = "jsonpReturn(" + json.dumps(payload).replace("/", "\\/") + ");"
            self.respond(case.settings.get("portal_status", 200), response)
        elif path == "/cas/login" and self.command == "POST":
            status = case.settings.get("post_status", 200)
            location = case.ticket_uri if status in (302, 303) else None
            self.respond(status, case.settings.get("post_body", "successRedirectUrl"), location, "CAS_SESSION=private-cookie")
        elif path == "/cas/authorize":
            if "CAS_SESSION=private-cookie" not in self.headers.get("Cookie", ""):
                self.respond(200, LOGIN_FORM)
                return
            self.respond(
                case.settings.get("ticket_status", 302),
                case.settings.get("ticket_body", REDIRECT_BODY),
                case.settings.get("location", case.ticket_uri),
                "TICKET_SESSION=private-ticket-cookie",
            )
        elif path == "/verify":
            self.respond(case.settings.get("verify_status", 302), REDIRECT_BODY, "/online")
        else:
            self.respond(404, "Unexpected request")

    do_GET = handle_request
    do_POST = handle_request


@unittest.skipUnless(SHELL, "A sh executable is required")
class AuthFlowTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(prefix="drcom-auth-test-")
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        for filename in ("hscas_login.sh", "get_auth_url.sh", "auto_login_and_verify.sh"):
            (self.root / filename).write_bytes((ROOT / filename).read_bytes())
        self.settings = {}
        self.requests = []
        self.server = ThreadingHTTPServer(("127.0.0.1", 0), PortalHandler)
        self.server.case = self
        thread = threading.Thread(target=self.server.serve_forever, kwargs={"poll_interval": 0.02}, daemon=True)
        thread.start()
        self.addCleanup(self.server.server_close)
        self.addCleanup(self.server.shutdown)
        self.base = "http://127.0.0.1:" + str(self.server.server_port)
        self.authorize_uri = self.base + "/cas/authorize?service=http%3A%2F%2Fportal%2Flogin%3Fstate%3Dtest&locale=zh"
        self.ticket_uri = self.base + "/verify?state=test&ticket=ST-private-ticket"
        config = '''SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
USER_AGENT="drcom-test-agent"
HSCAS_LOGIN_URL="@BASE@/cas/login"
AUTHORIZATION_API="@BASE@/portal"
LOGIN_POSTBODY="username=test-user&password=private-password&execution=private-execution"
LOGIN_METHOD=1
TERM_IP=192.0.2.10
TERM_IPV6=
TERM_MAC=02:00:00:00:00:10
WLAN_AC_IP=192.0.2.1
WLAN_AC_NAME=test-ac
AUTHEX_ENABLE=1
MAC_TYPE=0
JS_VERSION=4.X
CURL_CONNECT_TIMEOUT=2
CURL_MAX_TIME=3
LOG_DIR="$SCRIPT_DIR/logs"
LOG_FILE="$LOG_DIR/drcom_log.txt"
STATUS_LOG_FILE="$LOG_DIR/drcom_status_log.txt"
COOKIE_DIR="$SCRIPT_DIR/info"
COOKIE_FILE="$COOKIE_DIR/cookie.txt"
HEADERS_FILE="$COOKIE_DIR/headers.txt"
RESPONSE_DIR="$SCRIPT_DIR/responses"
POST_RESPONSE_CONTENT="$RESPONSE_DIR/post_response.html"
GET_RESPONSE_CONTENT="$RESPONSE_DIR/get_response.html"
THIRD_GET_RESPONSE_CONTENT="$RESPONSE_DIR/third_get_response.html"
output_status() {
    mkdir -p "$(dirname "$1")"
    printf '%s\\n' "$2" | tee -a "$1"
}
output_status "$LOG_FILE" "configuration log must not pollute authorize URL stdout"
'''.replace("@BASE@", self.base)
        (self.root / "config.sh").write_text(config, encoding="utf-8", newline="\n")

    def run_script(self, script="hscas_login.sh", args=None):
        env = dict(os.environ)
        env["NO_PROXY"] = "127.0.0.1,localhost"
        env["no_proxy"] = env["NO_PROXY"]
        result = subprocess.run(
            [SHELL, (self.root / script).as_posix(), *(args or [])],
            cwd=self.root, env=env, capture_output=True, text=True,
            encoding="utf-8", errors="replace", timeout=20,
        )
        output = result.stdout + result.stderr
        self.assertNotIn("integer expected", output)
        self.assertNotIn("integer expression expected", output)
        self.assertNotIn("no URL specified", output)
        for secret in ("private-password", "private-execution", "private-cookie", "ST-private-ticket"):
            self.assertNotIn(secret, output)
        return result, output

    def test_no_argument_fetches_url_and_handles_redirect_body(self):
        result, output = self.run_script()
        self.assertEqual(result.returncode, 0, output)
        self.assertIn("[TICKET GET] curl_exit=0 HTTP=302", output)
        self.assertIn("remote_ip=127.0.0.1", output)
        self.assertIn("ticket=[redacted]", output)
        self.assertEqual((self.root / "responses/get_response.html").read_text(), REDIRECT_BODY)
        self.assertEqual([urlsplit(r[1]).path for r in self.requests], ["/portal", "/cas/login", "/cas/authorize", "/verify"])
        self.assertIn("TICKET_SESSION=private-ticket-cookie", self.requests[-1][2])

    def test_explicit_url_skips_portal(self):
        result, output = self.run_script(args=[self.authorize_uri])
        self.assertEqual(result.returncode, 0, output)
        self.assertEqual(self.requests[0][0:2], ("POST", "/cas/login"))

    def test_url_helper_has_clean_stdout_and_uses_configuration(self):
        result, output = self.run_script("get_auth_url.sh")
        self.assertEqual(result.returncode, 0, output)
        self.assertEqual(result.stdout, self.authorize_uri + "\n")
        query = parse_qs(urlsplit(self.requests[0][1]).query)
        self.assertEqual(query["wlan_user_mac"], ["02:00:00:00:00:10"])
        self.assertEqual(query["mac_type"], ["0"])

    def test_empty_or_invalid_authorize_url_stops_before_login(self):
        for uri in ("", "file:///etc/passwd", "https://invalid.example/has a space"):
            with self.subTest(uri=uri):
                self.requests.clear()
                self.settings["portal_payload"] = {"authorize_uri": uri}
                result, output = self.run_script()
                self.assertEqual(result.returncode, 2, output)
                self.assertEqual(len(self.requests), 1)
                self.assertIn("CAS login was not attempted", output)

    def test_http_error_from_portal_stops_before_login(self):
        self.settings["portal_status"] = 503
        result, output = self.run_script("auto_login_and_verify.sh")
        self.assertEqual(result.returncode, 1, output)
        self.assertIn("HTTP=503", output)
        self.assertEqual(len(self.requests), 1)

    def test_login_page_instead_of_ticket_is_reported(self):
        self.settings.update(ticket_status=200, ticket_body=LOGIN_FORM, location=None)
        result, output = self.run_script()
        self.assertEqual(result.returncode, 2, output)
        self.assertIn("Response contains a CAS login form", output)
        self.assertIn("received HTTP 200", output)
        self.assertNotIn("Log In hstc Successful", output)

    def test_bad_login_response_is_reported(self):
        self.settings.update(post_status=403, post_body="Access denied")
        result, output = self.run_script()
        self.assertEqual(result.returncode, 1, output)
        self.assertIn("POST returned HTTP 403", output)
        self.assertEqual(len(self.requests), 2)

    def test_missing_location_or_ticket_is_not_verified(self):
        for location in (None, self.base + "/cas/login", self.base + "/verify?ticket="):
            with self.subTest(location=location):
                self.requests.clear()
                self.settings["location"] = location
                result, output = self.run_script()
                self.assertEqual(result.returncode, 2, output)
                self.assertEqual(len(self.requests), 3)
                self.assertIn("Failed to obtain ticket", output)

    def test_transport_failures_report_curl_and_ignore_stale_body(self):
        for path, expected_exit, body_file in (
            ("/cas/login", 1, "post_response.html"),
            ("/cas/authorize", 2, "get_response.html"),
            ("/verify", 3, "third_get_response.html"),
        ):
            with self.subTest(path=path):
                self.settings["drop_path"] = path
                saved_body = self.root / "responses" / body_file
                saved_body.parent.mkdir(exist_ok=True)
                saved_body.write_text("successRedirectUrl: stale successful response")
                result, output = self.run_script()
                self.assertEqual(result.returncode, expected_exit, output)
                self.assertRegex(output, r"curl_exit=[1-9][0-9]* HTTP=000")
                self.assertIn("curl error:", output)
                self.assertEqual(saved_body.read_text(), "")
                self.assertTrue(Path(str(saved_body) + ".curl-error.txt").read_text())

    def test_post_can_return_ticket_directly(self):
        self.settings["post_status"] = 303
        result, output = self.run_script()
        self.assertEqual(result.returncode, 0, output)
        self.assertEqual([urlsplit(r[1]).path for r in self.requests], ["/portal", "/cas/login", "/verify"])

    def test_wrapper_preserves_ticket_verification_failure(self):
        self.settings["verify_status"] = 500
        result, output = self.run_script("auto_login_and_verify.sh")
        self.assertEqual(result.returncode, 3, output)
        self.assertIn("received HTTP 500", output)
        self.assertIn("Authentication flow finished: exit_code=3", output)


if __name__ == "__main__":
    unittest.main(verbosity=2)
