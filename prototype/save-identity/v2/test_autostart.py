"""Use disposable metadata and logs. No GTA process or real token file required."""
import contextlib
import io
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import Mock, patch

import autostart
import observe
from records import open_records, read_valid


READ = "save blob: SARC0010 read by the title (read_async, example), new generation\n"
READY = "ACESAVE START schema=1\nACESAVE SETTLED lucia clock=10\n"
KIT = dict(jason=4, lucia=1)


class StartupTests(unittest.TestCase):
    def setUp(self):
        self.enterContext(contextlib.redirect_stdout(io.StringIO()))
        base = Path(self.enterContext(TemporaryDirectory()))
        self.root = base / "offline game"
        self.log = self.root / "bin" / "vise.log"
        self.log.parent.mkdir(parents=True)
        self.folder = self.root / "data" / "a" / "saves" / "b" / "c" / "SARC0010~abc"
        (self.folder / "v2").mkdir(parents=True)
        self.home = base / "external"
        self.home.mkdir()
        self.path = self.home / "db.json"
        self.enterContext(patch.object(observe, "HOME", self.home))
        self.enterContext(patch.object(observe, "DB", self.path))
        self.profile, slots = observe.inventory(self.root)
        db, _, _ = open_records(self.path, self.profile, slots)
        observe.hold(db, "fixture")
        observe.remember(db, slots["SARC0010"], "SARC0010", KIT.copy(), "fixture")
        db["live"] = dict(jason=4, lucia=2)
        observe.persist(db)
        self.panel = self.enterContext(patch.object(autostart, "RecoveryPanel")).return_value
        self.panel.take.return_value = None
        self.proc = Mock(pid=1)
        self.proc.create_time.return_value = float("inf")

    def run_once(self, boundary, polls=1):
        self.proc.is_running.side_effect = [True] * polls + [False]
        autostart.session(self.root, self.proc, boundary, lambda: False)
        return read_valid(self.path, self.profile)

    def assert_restored(self, result):
        self.assertEqual(result["status"], "matched")
        self.assertFalse(result["candidate"]["historical"])
        self.assertEqual(result["live"], KIT)
        self.assertEqual(len(result["snapshots"]), 1)

    def test_new_log_already_contains_first_read(self):
        boundary = autostart.arm(self.root)
        self.log.write_text(READ + READY)
        self.assert_restored(self.run_once(boundary))

    def test_truncated_log_and_split_settlement(self):
        self.log.write_text("stale data\n" * 100)
        boundary = autostart.arm(self.root)
        self.log.write_text(READ)
        self.panel.wait.side_effect = lambda _: self.log.write_text(READ + READY)
        self.assert_restored(self.run_once(boundary, polls=2))

    def test_old_read_is_never_replayed(self):
        self.log.write_text(READ + READY)
        boundary = autostart.arm(self.root)
        result = self.run_once(boundary)
        self.assertEqual(result["status"], "hold")
        self.assertIsNone(result["candidate"])
        self.assertEqual(result["live"]["lucia"], 2)

    def test_appended_log_uses_only_new_bytes(self):
        self.log.write_text(READ + READY)
        boundary = autostart.arm(self.root)
        with self.log.open("a") as f:
            f.write("ACESAVE SETTLED lucia clock=99\n")
        self.assertIsNone(self.run_once(boundary)["candidate"])

    def test_late_start_stays_historical(self):
        boundary = autostart.arm(self.root)
        self.proc.create_time.return_value = boundary.time - 5
        self.log.write_text(READ + READY)
        result = self.run_once(boundary)
        self.assertEqual(result["status"], "hold")
        self.assertTrue(result["candidate"]["historical"])

    def test_changed_revision_before_attach_cannot_activate(self):
        boundary = autostart.arm(self.root)
        (self.folder / "v3").mkdir()
        self.log.write_text(READ + READY)
        result = self.run_once(boundary)
        self.assertEqual(result["status"], "hold")
        self.assertTrue(result["candidate"]["historical"])

    def test_restart_rearms_and_does_not_duplicate_a_session(self):
        second = Mock(pid=2)
        sequence = [[], [self.proc], [self.proc], [], [second]]
        with patch.object(autostart, "games", side_effect=lambda exe: sequence.pop(0)), \
                patch.object(autostart, "session") as run:
            autostart.supervise(self.root, lambda: not sequence, wait=lambda _: None)
        self.assertEqual([c.args[1].pid for c in run.call_args_list], [1, 2])
        first, last = [c.args[2] for c in run.call_args_list]
        self.assertIsNotNone(first)
        self.assertIsNotNone(last)
        self.assertIsNot(first, last)

    def test_only_same_executable_path(self):
        exe = self.root / "bin" / "larp.exe"
        self.proc.info = {"name": exe.name}
        other = Mock(info=self.proc.info)
        other.exe.return_value = str(self.home / exe.name)
        self.proc.exe.return_value = str(exe)
        zen = Mock(info={"name": "larp-znver5.exe"})
        zen.exe.return_value = str(exe.with_name("larp-znver5.exe"))
        with patch.object(autostart.psutil, "process_iter", return_value=[other, self.proc, zen]):
            self.assertEqual(autostart.games(exe.parent), [self.proc, zen])
