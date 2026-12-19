"""Prueba la configuración del archivo de log del receptor."""

from __future__ import annotations

import io
import logging
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

import log_config


class LogPathTest(unittest.TestCase):
    def test_windows_uses_localappdata(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            with mock.patch.object(log_config.sys, "platform", "win32"):
                with mock.patch.dict(
                    os.environ,
                    {"LOCALAPPDATA": temp_dir},
                    clear=False,
                ):
                    path = log_config.log_file_path()

        self.assertEqual(
            path,
            Path(temp_dir) / "CellphoneSpeaker" / "receptor.log",
        )

    def test_other_platforms_use_the_state_directory(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            with mock.patch.object(log_config.sys, "platform", "linux"):
                with mock.patch.dict(
                    os.environ,
                    {"XDG_STATE_HOME": temp_dir},
                    clear=False,
                ):
                    path = log_config.log_file_path()

        self.assertEqual(
            path,
            Path(temp_dir) / "CellphoneSpeaker" / "receptor.log",
        )


class ConfigureLoggingTest(unittest.TestCase):
    def test_writes_messages_to_the_log_file(self) -> None:
        root = logging.getLogger()
        previous_handlers = list(root.handlers)
        previous_level = root.level
        self.addCleanup(self._restore_root, previous_handlers, previous_level)
        root.handlers.clear()
        root.setLevel(logging.WARNING)
        log_config._configured = False
        self.addCleanup(setattr, log_config, "_configured", False)

        with tempfile.TemporaryDirectory() as temp_dir:
            log_path = Path(temp_dir) / "receptor.log"
            with mock.patch.object(log_config, "log_file_path", return_value=log_path):
                log_config.configure_logging(console=False)
                logging.getLogger("prueba").info("mensaje de arranque")
                for handler in root.handlers:
                    handler.flush()
                    handler.close()
                root.handlers.clear()

            content = log_path.read_text(encoding="utf-8")

        self.assertIn("INFO prueba: mensaje de arranque", content)

    def test_source_run_defaults_to_console_only(self) -> None:
        root = logging.getLogger()
        previous_handlers = list(root.handlers)
        previous_level = root.level
        self.addCleanup(self._restore_root, previous_handlers, previous_level)
        root.handlers.clear()
        root.setLevel(logging.WARNING)
        log_config._configured = False
        self.addCleanup(setattr, log_config, "_configured", False)

        stream = io.StringIO()
        with tempfile.TemporaryDirectory() as temp_dir:
            log_path = Path(temp_dir) / "receptor.log"
            with mock.patch.object(log_config, "log_file_path") as log_file_path:
                with mock.patch.object(
                    log_config.sys, "stderr", stream
                ), mock.patch.object(
                    log_config.sys, "frozen", False, create=True
                ):
                    log_config.configure_logging()
                    logging.getLogger("prueba").info("mensaje local")
                    for handler in root.handlers:
                        handler.flush()
                        handler.close()
                    root.handlers.clear()

            log_file_path.assert_not_called()
            self.assertFalse(log_path.exists())

        self.assertIn("INFO prueba: mensaje local", stream.getvalue())

    def test_frozen_run_defaults_to_file_only(self) -> None:
        root = logging.getLogger()
        previous_handlers = list(root.handlers)
        previous_level = root.level
        self.addCleanup(self._restore_root, previous_handlers, previous_level)
        root.handlers.clear()
        root.setLevel(logging.WARNING)
        log_config._configured = False
        self.addCleanup(setattr, log_config, "_configured", False)

        stream = io.StringIO()
        with tempfile.TemporaryDirectory() as temp_dir:
            log_path = Path(temp_dir) / "receptor.log"
            with mock.patch.object(log_config, "log_file_path", return_value=log_path):
                with mock.patch.object(
                    log_config.sys, "stderr", stream
                ), mock.patch.object(
                    log_config.sys, "frozen", True, create=True
                ):
                    log_config.configure_logging()
                    logging.getLogger("prueba").info("mensaje produccion")
                    for handler in root.handlers:
                        handler.flush()
                        handler.close()
                    root.handlers.clear()

            content = log_path.read_text(encoding="utf-8")

        self.assertIn("INFO prueba: mensaje produccion", content)
        self.assertEqual(stream.getvalue(), "")

    def _restore_root(
        self,
        handlers: list[logging.Handler],
        level: int,
    ) -> None:
        root = logging.getLogger()
        root.handlers.clear()
        root.handlers.extend(handlers)
        root.setLevel(level)


if __name__ == "__main__":
    unittest.main()
