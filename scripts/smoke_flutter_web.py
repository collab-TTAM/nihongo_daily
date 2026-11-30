#!/usr/bin/env python3
"""Launch the exact built Flutter Web preview in headless Chromium (CI only)."""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
import threading
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

_ENTRYPOINT_NAMES = ("main.dart.js", "main.dart.mjs", "main.dart.wasm")
_BROWSER_TIMEOUT_SECONDS = 30
_VIRTUAL_TIME_BUDGET_MS = 8000


class SmokeFailure(RuntimeError):
    """A bounded, redacted Web preview launch failure."""


def validate_artifact(build_dir: Path) -> tuple[Path, tuple[str, ...]]:
    try:
        root = build_dir.resolve(strict=True)
    except OSError:
        raise SmokeFailure("Web build directory is unavailable") from None
    if not root.is_dir():
        raise SmokeFailure("Web build directory is unavailable")

    index = root / "index.html"
    bootstrap = root / "flutter_bootstrap.js"
    if not index.is_file() or not bootstrap.is_file():
        raise SmokeFailure("Flutter Web bootstrap files are incomplete")
    try:
        html = index.read_text(encoding="utf-8")
    except OSError:
        raise SmokeFailure("Flutter Web index is unreadable") from None
    if "<title>Nihongo Daily</title>" not in html or "flutter_bootstrap.js" not in html:
        raise SmokeFailure("Flutter Web index does not identify the expected app")

    entrypoints = tuple(
        name for name in _ENTRYPOINT_NAMES if (root / name).is_file()
    )
    if not entrypoints:
        raise SmokeFailure("Compiled Flutter Web entrypoint is missing")
    return root, entrypoints


def find_chrome() -> str:
    configured = os.environ.get("CHROME_EXECUTABLE")
    if configured:
        if Path(configured).is_file():
            return configured
        raise SmokeFailure("Configured Chromium executable is unavailable")
    for name in ("google-chrome", "chromium", "chromium-browser"):
        executable = shutil.which(name)
        if executable:
            return executable
    raise SmokeFailure("Chromium is unavailable on the CI runner")


def build_chrome_command(
    chrome: str, profile_dir: Path, url: str
) -> list[str]:
    parsed = urlsplit(url)
    try:
        port = parsed.port
    except ValueError:
        port = None
    if (
        parsed.scheme != "http"
        or parsed.hostname != "127.0.0.1"
        or port is None
        or parsed.username is not None
        or parsed.password is not None
        or parsed.path != "/"
        or parsed.query
        or parsed.fragment
    ):
        raise SmokeFailure("Web smoke URL must be a local loopback origin")
    return [
        chrome,
        "--headless=new",
        "--no-sandbox",
        "--disable-dev-shm-usage",
        "--disable-background-networking",
        "--disable-extensions",
        "--no-first-run",
        "--no-default-browser-check",
        "--window-size=1280,800",
        f"--user-data-dir={profile_dir}",
        f"--virtual-time-budget={_VIRTUAL_TIME_BUDGET_MS}",
        "--dump-dom",
        url,
    ]


def validate_smoke_result(
    return_code: int,
    dom: str,
    responses: list[tuple[str, int]],
    entrypoints: tuple[str, ...],
) -> None:
    if return_code != 0:
        raise SmokeFailure("Chromium did not complete the Web launch")
    lower_dom = dom.lower()
    if "<title>nihongo daily</title>" not in lower_dom:
        raise SmokeFailure("Web page title was not rendered")
    if not any(
        marker in lower_dom
        for marker in ("<flutter-view", "<flt-glass-pane", "<canvas")
    ):
        raise SmokeFailure("Flutter host element was not mounted")

    successful_paths = {
        path for path, status in responses if status == 200
    }
    if "/flutter_bootstrap.js" not in successful_paths:
        raise SmokeFailure("Flutter bootstrap did not load over loopback")
    if not any(
        f"/{name}" in successful_paths for name in entrypoints
    ):
        raise SmokeFailure("Compiled Flutter entrypoint did not load over loopback")


class _RecordingHandler(SimpleHTTPRequestHandler):
    def __init__(self, *args, directory: str, responses: list[tuple[str, int]], **kwargs):
        self._responses = responses
        self._request_path = "/"
        super().__init__(*args, directory=directory, **kwargs)

    def do_GET(self) -> None:
        self._request_path = urlsplit(self.path).path
        super().do_GET()

    def send_response(self, code: int, message: str | None = None) -> None:
        self._responses.append((self._request_path, code))
        super().send_response(code, message)

    def log_message(self, format: str, *args: object) -> None:
        return


def smoke_release(build_dir: Path) -> None:
    root, entrypoints = validate_artifact(build_dir)
    chrome = find_chrome()
    responses: list[tuple[str, int]] = []
    handler = partial(
        _RecordingHandler,
        directory=str(root),
        responses=responses,
    )
    server = ThreadingHTTPServer(("127.0.0.1", 0), handler)
    server.daemon_threads = True
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    try:
        url = f"http://127.0.0.1:{server.server_port}/"
        with tempfile.TemporaryDirectory(prefix="nihongo-web-smoke-") as profile:
            command = build_chrome_command(chrome, Path(profile), url)
            try:
                result = subprocess.run(
                    command,
                    capture_output=True,
                    text=True,
                    timeout=_BROWSER_TIMEOUT_SECONDS,
                    check=False,
                )
            except (OSError, subprocess.TimeoutExpired):
                raise SmokeFailure("Chromium launch timed out or could not start") from None
        validate_smoke_result(
            result.returncode,
            result.stdout,
            responses,
            entrypoints,
        )
    finally:
        server.shutdown()
        thread.join(timeout=5)
        server.server_close()
    print(
        "Web release smoke passed: headless Chromium loaded the Flutter host, "
        "bootstrap and compiled entrypoint over loopback."
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("build_dir", type=Path)
    args = parser.parse_args()
    try:
        smoke_release(args.build_dir)
    except SmokeFailure as failure:
        print(f"Web release smoke failed: {failure}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
