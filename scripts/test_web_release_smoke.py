#!/usr/bin/env python3
"""Standard-library regressions for the headless Flutter Web smoke runner."""
from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

from smoke_flutter_web import (
    SmokeFailure,
    build_chrome_command,
    safe_static_path,
    validate_artifact,
    validate_smoke_result,
)


class WebReleaseSmokeTests(unittest.TestCase):
    def _artifact(self, root: Path) -> None:
        (root / "index.html").write_text(
            '<!doctype html><title>Nihongo Daily</title>'
            '<script src="flutter_bootstrap.js" async></script>',
            encoding="utf-8",
        )
        (root / "flutter_bootstrap.js").write_text("// TEST ONLY", encoding="utf-8")
        (root / "main.dart.js").write_text("// TEST ONLY", encoding="utf-8")

    def test_artifact_requires_bootstrap_and_compiled_entrypoint(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            self._artifact(root)
            resolved, entrypoints = validate_artifact(root)
            self.assertEqual(resolved, root.resolve())
            self.assertEqual(entrypoints, ("main.dart.js",))

    def test_artifact_without_compiled_entrypoint_fails_closed(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "index.html").write_text(
                '<title>Nihongo Daily</title><script src="flutter_bootstrap.js"></script>',
                encoding="utf-8",
            )
            (root / "flutter_bootstrap.js").write_text("// TEST ONLY", encoding="utf-8")
            with self.assertRaises(SmokeFailure):
                validate_artifact(root)

    def test_artifact_rejects_compiled_entrypoint_symlink_escape(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory) / "build"
            root.mkdir()
            self._artifact(root)
            outside = Path(directory) / "outside.js"
            outside.write_text("// TEST ONLY", encoding="utf-8")
            try:
                (root / "main.dart.js").unlink()
                (root / "main.dart.js").symlink_to(outside)
            except OSError:
                self.skipTest("symlink creation is unavailable")
            with self.assertRaises(SmokeFailure):
                validate_artifact(root)

    def test_requires_rendered_flutter_view_and_compiled_entrypoint(self) -> None:
        dom = (
            "<!doctype html><html><head><title>Nihongo Daily</title></head>"
            "<body><flutter-view id='flt-glass-pane'></flutter-view></body></html>"
        )
        responses = [
            ("/", 200),
            ("/flutter_bootstrap.js", 200),
            ("/main.dart.js", 200),
        ]
        validate_smoke_result(0, dom, responses, ("main.dart.js",))

    def test_missing_flutter_host_is_rejected(self) -> None:
        dom = "<html><title>Nihongo Daily</title><body></body></html>"
        responses = [("/", 200), ("/flutter_bootstrap.js", 200), ("/main.dart.js", 200)]
        with self.assertRaises(SmokeFailure):
            validate_smoke_result(0, dom, responses, ("main.dart.js",))

    def test_missing_compiled_entrypoint_response_is_rejected(self) -> None:
        dom = "<html><title>Nihongo Daily</title><flt-glass-pane></flt-glass-pane></html>"
        responses = [("/", 200), ("/flutter_bootstrap.js", 200)]
        with self.assertRaises(SmokeFailure):
            validate_smoke_result(0, dom, responses, ("main.dart.js",))

    def test_nonzero_browser_exit_is_rejected(self) -> None:
        with self.assertRaises(SmokeFailure):
            validate_smoke_result(1, "", [], ("main.dart.js",))

    def test_command_rejects_non_loopback_origins(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            with self.assertRaises(SmokeFailure):
                build_chrome_command(
                    "chromium",
                    Path(directory),
                    "https://example.com/",
                )

    def test_static_file_path_stays_inside_build_root(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            candidate = root / "index.html"
            candidate.write_text("TEST ONLY", encoding="utf-8")
            self.assertEqual(safe_static_path(root, candidate), candidate.resolve())

    def test_static_symlink_cannot_escape_build_root(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory) / "build"
            root.mkdir()
            outside = Path(directory) / "private.txt"
            outside.write_text("TEST ONLY", encoding="utf-8")
            link = root / "leak.txt"
            try:
                link.symlink_to(outside)
            except OSError:
                self.skipTest("symlink creation is unavailable")
            self.assertEqual(
                safe_static_path(root, link),
                root.resolve() / "__nihongo_web_smoke_blocked__",
            )


if __name__ == "__main__":
    unittest.main(verbosity=2)
