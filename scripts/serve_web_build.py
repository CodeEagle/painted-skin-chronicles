#!/usr/bin/env python3
"""
Local WebAssembly preview server for Godot 4 Web builds (`dist/web/`).

Zero-dependency Python 3 server featuring:
  - Proper WebAssembly & Godot asset MIME types (`.wasm`, `.pck`, `.js`, etc.)
  - Cross-Origin Isolation headers (`COOP: same-origin`, `COEP: require-corp`)
    required for SharedArrayBuffer / Godot 4 threaded WebAssembly builds
  - `Cache-Control: no-store` so iterative exports always load fresh assets
  - Automatic fallback to the next available port when `--port` is already in use
"""
from __future__ import annotations

import argparse
import errno
import functools
import http.server
import socketserver
import sys
import webbrowser
from pathlib import Path
from typing import Tuple

DEFAULT_PORT = 8090
DEFAULT_HOST = "127.0.0.1"
MAX_PORT_SCAN = 50


class GodotWebRequestHandler(http.server.SimpleHTTPRequestHandler):
    """Static file handler with Godot WebAssembly MIME types and COOP/COEP headers."""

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

    def end_headers(self) -> None:
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        self.send_header("Cross-Origin-Resource-Policy", "same-origin")
        self.send_header("Cache-Control", "no-store")
        super().end_headers()


class ReusableThreadingHTTPServer(http.server.ThreadingHTTPServer):
    allow_reuse_address = True
    daemon_threads = True


def bind_server_with_fallback(
    host: str,
    preferred_port: int,
    directory: Path,
    max_scan: int = MAX_PORT_SCAN,
) -> Tuple[ReusableThreadingHTTPServer, int]:
    """Bind to `preferred_port`, automatically falling back to the next free port if busy."""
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

    # Final fallback: let OS pick an ephemeral open port
    try:
        server = ReusableThreadingHTTPServer((host, 0), handler_cls)
        return server, int(server.server_address[1])
    except OSError as exc:
        raise last_err or exc


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    default_dir = Path(__file__).resolve().parent.parent / "dist" / "web"
    parser = argparse.ArgumentParser(
        description="Serve a Godot 4 WebAssembly export with COOP/COEP headers and proper MIME types."
    )
    parser.add_argument(
        "--dir",
        type=Path,
        default=default_dir,
        help=f"Directory containing the exported web build (default: {default_dir})",
    )
    parser.add_argument(
        "--host",
        default=DEFAULT_HOST,
        help=f"Host interface to bind (default: {DEFAULT_HOST})",
    )
    parser.add_argument(
        "--port",
        type=int,
        default=DEFAULT_PORT,
        help=f"Preferred TCP port; auto-falls back if busy (default: {DEFAULT_PORT})",
    )
    parser.add_argument(
        "--open",
        action="store_true",
        dest="open_browser",
        help="Open the preview URL in the default browser on startup.",
    )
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
    print(f"[preview] Serving {serve_dir}")
    print(f"[preview] URL: {url}")
    print("[preview] Headers: COOP=same-origin | COEP=require-corp | Cache-Control=no-store")
    print("[preview] Press Ctrl+C to stop.")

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
