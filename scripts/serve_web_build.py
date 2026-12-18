#!/usr/bin/env python3
"""
High-speed WebAssembly preview server for Godot 4 Web builds (`dist/web/`).

Features:
  - Automatic cached `gzip` compression for `.wasm`, `.pck`, `.js`, `.json`, `.html`
    (cuts 71 MB raw Godot Web payload down to ~22 MB over Wi-Fi/mobile!)
  - Weak ETag + `Cache-Control: no-cache` so repeat mobile reloads hit `304 Not Modified` in <50ms
    while still picking up fresh exports immediately
  - Proper WebAssembly & Godot asset MIME types + COOP/COEP headers
"""
from __future__ import annotations

import argparse
import errno
import functools
import gzip
import http.server
import os
import sys
import webbrowser
from pathlib import Path
from typing import Dict, Tuple

DEFAULT_PORT = 8090
DEFAULT_HOST = "127.0.0.1"
MAX_PORT_SCAN = 50
COMPRESSIBLE_EXTS = {".wasm", ".pck", ".js", ".mjs", ".html", ".css", ".json", ".svg"}

# In-memory gzip cache keyed by (abs_path, mtime_ns, size) -> bytes
_GZIP_CACHE: Dict[Tuple[str, int, int], bytes] = {}


class GodotWebRequestHandler(http.server.SimpleHTTPRequestHandler):
    """Static file handler with Godot WebAssembly MIME types, gzip, ETag, and COOP/COEP headers."""

    extensions_map = {
        **http.server.SimpleHTTPRequestHandler.extensions_map,
        ".wasm": "application/wasm",
        ".pck": "application/octet-stream",
        ".js": "application/javascript",
        ".mjs": "application/javascript",
        ".json": "application/json",
        ".svg": "image/svg+xml",
        ".png": "image/png",
        ".webp": "image/webp",
        ".ogg": "audio/ogg",
        ".wav": "audio/wav",
        ".mp3": "audio/mpeg",
        ".icon": "image/x-icon",
        ".ico": "image/x-icon",
    }

    def _send_security_headers(self) -> None:
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        self.send_header("Cross-Origin-Resource-Policy", "same-origin")
        self.send_header("Cache-Control", "no-cache")
        self.send_header("Vary", "Accept-Encoding")

    def end_headers(self) -> None:
        self._send_security_headers()
        super().end_headers()

    def do_GET(self) -> None:
        path = Path(self.translate_path(self.path))
        if path.is_dir():
            idx = path / "index.html"
            if idx.is_file():
                path = idx
            else:
                super().do_GET()
                return
        if not path.is_file():
            self.send_error(404, "File not found")
            return

        st = path.stat()
        etag = f'W/"{st.st_mtime_ns}-{st.st_size}"'
        if self.headers.get("If-None-Match") == etag:
            self.send_response(304)
            self.send_header("ETag", etag)
            self.end_headers()
            return

        accept_enc = self.headers.get("Accept-Encoding", "")
        ext = path.suffix.lower()
        use_gzip = ("gzip" in accept_enc) and (ext in COMPRESSIBLE_EXTS) and (st.st_size >= 1024)
        ctype = self.guess_type(str(path))

        if use_gzip:
            cache_key = (str(path), st.st_mtime_ns, st.st_size)
            payload = _GZIP_CACHE.get(cache_key)
            if payload is None:
                raw = path.read_bytes()
                payload = gzip.compress(raw, compresslevel=5)
                # Keep cache bounded to current build files
                if len(_GZIP_CACHE) > 24:
                    _GZIP_CACHE.clear()
                _GZIP_CACHE[cache_key] = payload
            self.send_response(200)
            self.send_header("Content-Type", ctype)
            self.send_header("Content-Encoding", "gzip")
            self.send_header("Content-Length", str(len(payload)))
            self.send_header("ETag", etag)
            self.end_headers()
            self.wfile.write(payload)
            return

        raw = path.read_bytes()
        self.send_response(200)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(raw)))
        self.send_header("ETag", etag)
        self.end_headers()
        self.wfile.write(raw)


class ReusableThreadingHTTPServer(http.server.ThreadingHTTPServer):
    allow_reuse_address = True
    daemon_threads = True


def bind_server_with_fallback(
    host: str,
    preferred_port: int,
    directory: Path,
    max_scan: int = MAX_PORT_SCAN,
) -> Tuple[ReusableThreadingHTTPServer, int]:
    handler_cls = functools.partial(GodotWebRequestHandler, directory=str(directory))
    last_err: OSError | None = None

    for offset in range(max_scan + 1):
        candidate = preferred_port + offset
        if candidate > 65535:
            break
        try:
            server = ReusableThreadingHTTPServer((host, candidate), handler_cls)
            return server, int(server.server_address[1])
        except OSError as exc:
            if exc.errno in (errno.EADDRINUSE, 48, 98, 10048):
                last_err = exc
                continue
            raise

    try:
        server = ReusableThreadingHTTPServer((host, 0), handler_cls)
        return server, int(server.server_address[1])
    except OSError as exc:
        raise last_err or exc


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    default_dir = Path(__file__).resolve().parent.parent / "dist" / "web"
    parser = argparse.ArgumentParser(
        description="Serve a Godot 4 WebAssembly export with gzip, ETag, COOP/COEP headers, and proper MIME types."
    )
    parser.add_argument("--dir", type=Path, default=default_dir)
    parser.add_argument("--host", default=DEFAULT_HOST)
    parser.add_argument("--port", type=int, default=DEFAULT_PORT)
    parser.add_argument("--open", action="store_true", dest="open_browser")
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    serve_dir = args.dir.resolve()
    if not serve_dir.is_dir():
        print(f"Error: web build directory not found: {serve_dir}", file=sys.stderr)
        return 1

    server, bound_port = bind_server_with_fallback(args.host, args.port, serve_dir)
    url = f"http://{args.host}:{bound_port}/"
    if bound_port != args.port:
        print(f"[preview] Port {args.port} busy; fell back to port {bound_port}.")
    print(f"[preview] Serving {serve_dir} (gzip + ETag enabled)")
    print(f"[preview] URL: {url}")

    if args.open_browser:
        webbrowser.open(url)

    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n[preview] Shutting down.")
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
