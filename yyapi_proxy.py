#!/usr/bin/env python3
"""Local YYAPI filter proxy for Codex Desktop.

The proxy removes tools that YYAPI rejects from POST /v1/responses requests,
then forwards the sanitized request to https://www.yyapi.cloud/v1.
"""

from __future__ import annotations

import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


HOST = os.environ.get("YYAPI_PROXY_HOST", "127.0.0.1")
PORT = int(os.environ.get("YYAPI_PROXY_PORT", "17891"))
UPSTREAM_BASE = os.environ.get("YYAPI_UPSTREAM_BASE", "https://www.yyapi.cloud/v1").rstrip("/")
BLOCKED_TOOL_TYPES = {"image_generation", "web_search", "web_search_preview"}
HOP_BY_HOP_HEADERS = {
    "connection",
    "keep-alive",
    "proxy-authenticate",
    "proxy-authorization",
    "te",
    "trailer",
    "transfer-encoding",
    "upgrade",
}


def _path_without_query(path: str) -> str:
    return urllib.parse.urlsplit(path).path.rstrip("/")


def filter_request_body(method: str, path: str, content_type: str, body: bytes) -> bytes:
    """Remove YYAPI-incompatible tools from POST /v1/responses JSON bodies."""
    if method.upper() != "POST" or _path_without_query(path) != "/v1/responses":
        return body
    if "application/json" not in content_type.lower():
        return body

    try:
        payload = json.loads(body.decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError):
        return body

    tools = payload.get("tools") if isinstance(payload, dict) else None
    if not isinstance(tools, list):
        return body

    payload["tools"] = [
        tool
        for tool in tools
        if not (isinstance(tool, dict) and tool.get("type") in BLOCKED_TOOL_TYPES)
    ]
    return json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")


def upstream_url_for(path: str) -> str:
    """Map local /v1 paths to the configured upstream /v1 base."""
    split = urllib.parse.urlsplit(path)
    upstream_path = split.path
    if upstream_path == "/v1":
        relative_path = ""
    elif upstream_path.startswith("/v1/"):
        relative_path = upstream_path[3:]
    else:
        relative_path = upstream_path

    query = f"?{split.query}" if split.query else ""
    return f"{UPSTREAM_BASE}{relative_path}{query}"


def copy_request_headers(handler: BaseHTTPRequestHandler, body_length: int) -> dict[str, str]:
    headers: dict[str, str] = {}
    for key, value in handler.headers.items():
        lower_key = key.lower()
        if lower_key in HOP_BY_HOP_HEADERS or lower_key in {"host", "content-length"}:
            continue
        headers[key] = value
    if body_length:
        headers["Content-Length"] = str(body_length)
    return headers


class YYAPIProxyHandler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, format: str, *args: object) -> None:  # noqa: A002
        return

    def do_GET(self) -> None:
        self._forward()

    def do_POST(self) -> None:
        self._forward()

    def do_PUT(self) -> None:
        self._forward()

    def do_PATCH(self) -> None:
        self._forward()

    def do_DELETE(self) -> None:
        self._forward()

    def do_HEAD(self) -> None:
        self._forward()

    def _forward(self) -> None:
        raw_body = self.rfile.read(int(self.headers.get("Content-Length", "0") or "0"))
        body = filter_request_body(
            self.command,
            self.path,
            self.headers.get("Content-Type", ""),
            raw_body,
        )
        request = urllib.request.Request(
            upstream_url_for(self.path),
            data=body if self.command != "GET" and self.command != "HEAD" else None,
            headers=copy_request_headers(self, len(body)),
            method=self.command,
        )

        try:
            with urllib.request.urlopen(request, timeout=120) as response:
                self._send_upstream_response(response.status, response.headers, response.read())
        except urllib.error.HTTPError as error:
            self._send_upstream_response(error.code, error.headers, error.read())
        except urllib.error.URLError as error:
            message = json.dumps(
                {"error": {"message": f"YYAPI upstream request failed: {error.reason}"}},
                ensure_ascii=False,
            ).encode("utf-8")
            self.send_response(502)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(message)))
            self.end_headers()
            if self.command != "HEAD":
                self.wfile.write(message)

    def _send_upstream_response(self, status: int, headers, body: bytes) -> None:
        self.send_response(status)
        for key, value in headers.items():
            if key.lower() in HOP_BY_HOP_HEADERS or key.lower() == "content-length":
                continue
            self.send_header(key, value)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)


def main() -> int:
    server = ThreadingHTTPServer((HOST, PORT), YYAPIProxyHandler)
    print(f"YYAPI Codex proxy listening on http://{HOST}:{PORT}/v1")
    print(f"Forwarding to {UPSTREAM_BASE}")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("Stopping YYAPI Codex proxy")
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
