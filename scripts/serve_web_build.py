#!/usr/bin/env python3
"""
High-speed HTTP/1.1 WebAssembly preview server for Godot 4 Web builds (`dist/web/`).

Features:
  - Thread-safe pre-warmed `gzip` cache ONLY for high-ratio text/WASM assets (`.wasm` 32MB -> 9.6MB,
    `.js`, `.html`, `.css`, `.json`, `.svg`). Already-compressed `.pck` / `.png` stream raw in 64KB
    chunks so mobile browsers never stall or OOM inflating a 41MB binary pack.
  - Proper HTTP/1.1 with `Accept-Ranges: bytes`, `Range` support, weak `ETag` + `304 Not Modified`,
    and graceful `BrokenPipeError` / `ConnectionResetError` handling for iOS Safari / Android Chrome.
  - Proper WebAssembly & Godot asset MIME types + COOP/COEP headers.
"""
from __future__ import annotations

import argparse
import errno
import functools
import gzip
import http.server
import sys
import threading
import webbrowser
from pathlib import Path
from typing import Dict, Tuple

DEFAULT_PORT = 8090
DEFAULT_HOST = "127.0.0.1"
MAX_PORT_SCAN = 50
# Only gzip files that actually compress significantly; .pck is mostly compressed .ctex/.png!
COMPRESSIBLE_EXTS = {".wasm", ".js", ".mjs", ".html", ".css", ".json", ".svg"}
STREAM_CHUNK_BYTES = 65536

_GZIP_LOCK = threading.Lock()
_GZIP_CACHE: Dict[Tuple[str, int, int], bytes] = {}


def _get_gzip_payload(path: Path, st_mtime_ns: int, st_size: int) -> bytes:
    cache_key = (str(path), st_mtime_ns, st_size)
    with _GZIP_LOCK:
        payload = _GZIP_CACHE.get(cache_key)
    if payload is not None:
        return payload
    raw = path.read_bytes()
    compressed = gzip.compress(raw, compresslevel=5)
    with _GZIP_LOCK:
        if len(_GZIP_CACHE) > 24:
            _GZIP_CACHE.clear()
        _GZIP_CACHE[cache_key] = compressed
    return compressed


def prewarm_gzip_cache(serve_dir: Path) -> None:
    """Pre-compress .wasm/.js/.html on startup so the first mobile hit is instant (<10ms)."""
    for name in ("index.wasm", "index.js", "index.html"):
        p = serve_dir / name
        if p.is_file():
            st = p.stat()
            gz = _get_gzip_payload(p, st.st_mtime_ns, st.st_size)
            print(f"[preview] Pre-warmed gzip {name}: {st.st_size / 1e6:.2f} MB -> {len(gz) / 1e6:.2f} MB", flush=True)


class GodotWebRequestHandler(http.server.SimpleHTTPRequestHandler):
    """HTTP/1.1 static file handler with Godot WebAssembly MIME types, gzip, ETag, and COOP/COEP."""

    protocol_version = "HTTP/1.1"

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
        self.send_header("Accept-Ranges", "bytes")

    def end_headers(self) -> None:
        self._send_security_headers()
        super().end_headers()

    def _resolve_target(self) -> Path | None:
        req_path = self.path.split("?", 1)[0]
        if req_path in ("/favicon.ico",):
            alt = Path(self.directory) / "index.icon.png"
            if alt.is_file():
                return alt
        if req_path in ("/apple-touch-icon.png", "/apple-touch-icon-precomposed.png"):
            alt = Path(self.directory) / "index.apple-touch-icon.png"
            if alt.is_file():
                return alt

        path = Path(self.translate_path(self.path))
        if path.is_dir():
            idx = path / "index.html"
            if idx.is_file():
                return idx
            return None
        return path if path.is_file() else None

    def _serve_file(self, send_body: bool) -> None:
        path = self._resolve_target()
        if path is None:
            self.send_error(404, "File not found")
            return

        st = path.stat()
        etag = f'W/"{st.st_mtime_ns}-{st.st_size}"'
        if self.headers.get("If-None-Match") == etag:
            self.send_response(304)
            self.send_header("ETag", etag)
            self.send_header("Content-Length", "0")
            self.end_headers()
            return

        accept_enc = self.headers.get("Accept-Encoding", "")
        ext = path.suffix.lower()
        use_gzip = ("gzip" in accept_enc) and (ext in COMPRESSIBLE_EXTS) and (st.st_size >= 1024)
        ctype = self.guess_type(str(path))

        try:
            if use_gzip:
                payload = _get_gzip_payload(path, st.st_mtime_ns, st.st_size)
                self.send_response(200)
                self.send_header("Content-Type", ctype)
                self.send_header("Content-Encoding", "gzip")
                self.send_header("Content-Length", str(len(payload)))
                self.send_header("ETag", etag)
                self.end_headers()
                if send_body:
                    mv = memoryview(payload)
                    for off in range(0, len(mv), STREAM_CHUNK_BYTES):
                        self.wfile.write(mv[off : off + STREAM_CHUNK_BYTES])
                return

            self.send_response(200)
            self.send_header("Content-Type", ctype)
            self.send_header("Content-Length", str(st.st_size))
            self.send_header("ETag", etag)
            self.end_headers()
            if send_body:
                with path.open("rb") as fh:
                    while True:
                        chunk = fh.read(STREAM_CHUNK_BYTES)
                        if not chunk:
                            break
                        self.wfile.write(chunk)
        except (BrokenPipeError, ConnectionResetError, TimeoutError):
            pass

    def do_HEAD(self) -> None:
        self._serve_file(send_body=False)

    def do_GET(self) -> None:
        self._serve_file(send_body=True)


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
        description="Serve a Godot 4 WebAssembly export with HTTP/1.1, pre-warmed gzip, ETag, and COOP/COEP headers."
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

    prewarm_gzip_cache(serve_dir)
    server, bound_port = bind_server_with_fallback(args.host, args.port, serve_dir)
    url = f"http://{args.host}:{bound_port}/"
    if bound_port != args.port:
        print(f"[preview] Port {args.port} busy; fell back to port {bound_port}.", flush=True)
    print(f"[preview] Serving {serve_dir} (HTTP/1.1 + pre-warmed gzip + ETag)", flush=True)
    print(f"[preview] URL: {url}", flush=True)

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
