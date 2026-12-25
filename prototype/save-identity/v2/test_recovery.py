"""Synthetic slots and temporary databases only."""
import contextlib
import io
import json
from types import SimpleNamespace
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import Mock, patch

import observe
from observe import apply_choice, hold, process_batch, spend_test_token
from records import StorageError, earlier_records, open_records, read_valid, recovery_target


def row(folder, version, key):
    return dict(directory=folder*24, version=version, revision=key*24)


EMPTY, OLD, KNOWN = "SARC0008", "SARC0009", "SARC0010"
PROFILE = "0"*24
START = dict(jason=4, lucia=4)
PREVIOUS = dict(jason=4, lucia=2)
CURRENT = dict(jason=4, lucia=1)


class RecoveryTests(unittest.TestCase):
    def setUp(self):
        self.enterContext(contextlib.redirect_stdout(io.StringIO()))
        self.path = Path(self.enterContext(TemporaryDirectory())) / "db.json"
        self.enterContext(patch.object(observe, "DB", self.path))
        self.slots = {EMPTY: row("a", "v1", "1"), OLD: row("b", "v2", "2"), KNOWN: row("c", "v2", "3")}
        db, _, _ = open_records(self.path, PROFILE, self.slots)
        hold(db, "test")
        self.db = db
        observe.remember(db, row("b", "v1", "4"), OLD, PREVIOUS.copy(), "test")
        observe.remember(db, self.slots[KNOWN], KNOWN, CURRENT.copy(), "test")
        self.load(KNOWN)

    def load(self, slot, historical=False, settle=True):
        lines = [f"save blob: {slot} read by the title (read_async, example), new generation"]
        if settle:
            lines.append("ACESAVE SETTLED lucia clock=0")
        process_batch(self.db, lines, self.slots, historical, 0, None)
        return recovery_target(self.db)

    def test_unbound_save_requires_confirmation(self):
        c = self.load(EMPTY)
        self.assertEqual(earlier_records(self.db, c), [])
        with self.assertRaises(SystemExit):
            spend_test_token(self.db, "lucia", 1)
        self.assertFalse(apply_choice(self.db, c, "lucia", "4"*24))
        self.assertTrue(apply_choice(self.db, c, "lucia", "initialize"))
        self.assertEqual(self.db["live"], START)
        self.assertFalse(apply_choice(self.db, c, "lucia", "initialize"))
        spend_test_token(self.db, "lucia", 4)
        self.assertIsNone(self.load(EMPTY))
        self.assertEqual(self.db["live"], START)
        self.assertIsNone(self.load(KNOWN))
        self.assertEqual(self.db["live"], CURRENT)

    def test_observer_rechecks_log_before_accepting_window_choice(self):
        root = self.path.parent
        (root / "bin").mkdir()
        log = root / "bin" / "vise.log"
        log.touch()
        observe.persist(self.db)
        self.enterContext(patch.object(observe, "HOME", root))
        self.enterContext(patch.object(observe, "inventory", return_value=(PROFILE, self.slots)))
        panel = Mock()
        panel.take.return_value = None
        args = SimpleNamespace(once=False, spend_token=None, confirm=None)

        def next_poll(seconds):
            poll = panel.wait.call_count
            if poll == 2:
                db = panel.sync.call_args.args[0]
                target = recovery_target(db)
                self.assertEqual(target["slot"], EMPTY)
                panel.take.return_value = (target, "lucia", "initialize")
            slot = EMPTY if poll == 1 else KNOWN
            with log.open("a") as f:
                f.write(f"save blob: {slot} read by the title (read_async, example), new generation\n")
                f.write("ACESAVE SETTLED lucia clock=0\n")

        panel.wait.side_effect = next_poll
        observe.observe(root, args, lambda: panel.wait.call_count >= 3, panel)
        result = read_valid(self.path, PROFILE)
        self.assertEqual(result["candidate"]["slot"], KNOWN)
        self.assertEqual(result["live"], CURRENT)
        self.assertNotIn("1"*24, result["snapshots"])

    def test_external_change_stops_writes(self):
        root = self.path.parent
        (root / "bin").mkdir()
        log = root / "bin" / "vise.log"
        log.touch()
        observe.persist(self.db)
        self.enterContext(patch.object(observe, "HOME", root))
        self.enterContext(patch.object(observe, "inventory", return_value=(PROFILE, self.slots)))
        panel = Mock()
        panel.take.return_value = None
        args = SimpleNamespace(once=False, spend_token=None, confirm=None)

        def external_edit(seconds):
            self.path.write_bytes(b"{partial")
            log.write_text("ACESAVE READY lucia\n")

        panel.wait.side_effect = external_edit
        with self.assertRaisesRegex(StorageError, "changed outside"):
            observe.observe(root, args, lambda: panel.wait.call_count >= 2, panel)
        self.assertEqual(self.path.read_bytes(), b"{partial")
        self.assertEqual(read_valid(self.path.with_suffix(".previous.json"), PROFILE)["snapshots"],
                         self.db["snapshots"])

    def test_confirm_copy_with_history_and_reload(self):
        c = self.load(OLD)
        sources = earlier_records(self.db, c)
        self.assertEqual([x["revision"] for x in sources], ["4"*24])
        self.assertTrue(apply_choice(self.db, c, "lucia", "4"*24))
        self.assertEqual(self.db["live"], PREVIOUS)
        self.db["live"]["lucia"] = 0
        observe.persist(self.db)
        self.db = read_valid(self.path, PROFILE)
        self.assertIsNone(self.load(OLD))
        self.assertEqual(self.db["live"], PREVIOUS)
        snaps = self.db["snapshots"]
        self.assertEqual(snaps["2"*24]["sourceRevision"], "4"*24)
        self.assertEqual(snaps["4"*24]["kit"], PREVIOUS)

    def test_defer_until_fresh_load(self):
        c = self.load(OLD)
        self.assertTrue(apply_choice(self.db, c, "lucia", "defer"))
        self.assertIsNone(recovery_target(self.db))
        slots = dict(self.slots, SARC0015=row("e", "v1", "6"))
        process_batch(self.db, ["ACESAVE SAVE-HELD auto?"], slots, False, 1, None)
        self.assertEqual(len(self.db["snapshots"]), 2)
        self.assertEqual(self.db["status"], "hold")
        self.assertIsNotNone(self.load(OLD))

    def test_new_load_and_player_switch_invalidate_choice(self):
        c = self.load(OLD)
        other = self.load(OLD)
        self.assertFalse(apply_choice(self.db, c, "lucia", "initialize"))
        process_batch(self.db, ["ACESAVE SWITCH lucia>jason"], self.slots, False, 1, None)
        self.assertFalse(apply_choice(self.db, other, "lucia", "initialize"))
        self.assertIsNone(recovery_target(self.db))

    def test_changed_slot_rejects_pending_choice(self):
        c = self.load(OLD)
        changed = dict(self.slots, SARC0009=row("b", "v3", "5"))
        process_batch(self.db, [], changed, False, 1, None)
        self.assertFalse(apply_choice(self.db, c, "lucia", "4"*24))
        self.assertEqual(len(self.db["snapshots"]), 2)

    def test_title_read_can_settle_as_other_protagonist(self):
        self.load(EMPTY, settle=False)
        process_batch(self.db, ["ACESAVE CLOCK-JUMP -198548 after 23805ms", "ACESAVE DOUBT clock-back",
                                "ACESAVE SWITCH lucia>jason"], self.slots, False, 1, None)
        self.assertIsNone(recovery_target(self.db))
        process_batch(self.db, ["ACESAVE SETTLED jason clock=5"], self.slots, False, 2, None)
        self.assertTrue(apply_choice(self.db, recovery_target(self.db), "jason", "initialize"))
        self.assertEqual(self.db["live"], START)
        self.load(KNOWN, settle=False)
        process_batch(self.db, ["ACESAVE SWITCH jason>lucia", "ACESAVE SETTLED lucia clock=8"],
                      self.slots, False, 3, None)
        self.assertEqual(self.db["status"], "matched")
        self.assertEqual(self.db["live"], CURRENT)

    def test_conflicting_player_during_load_stays_inactive(self):
        self.load(EMPTY, settle=False)
        process_batch(self.db, ["ACESAVE SWITCH lucia>jason", "ACESAVE SETTLED lucia clock=5"],
                      self.slots, False, 1, None)
        self.assertEqual(self.db["status"], "hold")
        self.assertIsNone(recovery_target(self.db))

    def test_multiple_switches_or_inconsistent_origin_during_load_cancel(self):
        for sequence in (["jason>lucia"], ["lucia>jason", "jason>lucia"]):
            self.db["player"] = "lucia"
            self.load(KNOWN, settle=False)
            lines = ["ACESAVE SWITCH " + event for event in sequence]
            process_batch(self.db, lines + ["ACESAVE SETTLED lucia clock=5"], self.slots, False, 1, None)
            self.assertIsNone(self.db["candidate"])
            self.assertEqual(self.db["status"], "hold")

    def test_switch_and_return_preserve_individual_spends(self):
        spend_test_token(self.db, "lucia", 1)
        process_batch(self.db, ["ACESAVE GAP swap", "ACESAVE GAP clear", "ACESAVE SWITCH lucia>jason",
                                "ACESAVE SETTLED jason clock=5"], self.slots, False, 1, None)
        self.assertEqual(self.db["live"], dict(jason=4, lucia=0))
        spend_test_token(self.db, "jason", 4)
        process_batch(self.db, ["ACESAVE SWITCH jason>lucia", "ACESAVE SETTLED lucia clock=8"],
                      self.slots, False, 2, None)
        self.assertEqual(self.db["player"], "lucia")
        self.assertEqual(self.db["live"], dict(jason=3, lucia=0))
        self.assertEqual(self.db["snapshots"]["3"*24]["kit"], CURRENT)
        self.load(KNOWN)
        self.assertEqual(self.db["live"], CURRENT)

    def test_no_choice_on_unknown_or_stale_read(self):
        self.assertIsNone(self.load("SARC0012"))
        self.assertIsNone(self.load(OLD, historical=True))
        self.assertIsNone(self.load(OLD, settle=False))
        process_batch(self.db, ["ACESAVE SETTLED unknown clock=0"], self.slots, False, 1, None)
        self.assertIsNone(recovery_target(self.db))

    def test_copy_cannot_inherit_and_intact_rename_can_match(self):
        self.slots["SARC0011"] = row("d", "v2", "5")
        self.assertFalse(earlier_records(self.db, self.load("SARC0011")))
        self.slots["SARC0012"] = self.slots.pop(KNOWN)
        self.assertIsNone(self.load("SARC0012"))
        self.assertEqual(self.db["status"], "matched")

    def test_corrupt_primary_and_valid_backup(self):
        observe.persist(self.db)
        observe.persist(self.db)
        self.path.write_bytes(b"{bad")
        restored, reason, protect = open_records(self.path, PROFILE, self.slots)
        self.assertTrue(protect)
        self.assertEqual(restored["snapshots"], self.db["snapshots"])
        self.assertIsNone(restored["live"])
        hold(restored, reason)
        observe.persist(restored, protect)
        self.assertEqual(read_valid(self.path, PROFILE)["status"], "hold")
        self.assertEqual(next(self.path.parent.glob("*.invalid-*.json")).read_bytes(), b"{bad")
        self.assertTrue(read_valid(self.path.with_suffix(".previous.json"), PROFILE))

    def test_bad_history_or_active_identity_uses_backup_without_live_kit(self):
        observe.persist(self.db)
        observe.persist(self.db)
        for invalid in ({"sourceRevision": []}, {"sourceRevision": "4"*24}, {"directory": "e"*24}):
            with self.subTest(invalid=invalid):
                data = json.loads(json.dumps(self.db))
                data["snapshots"]["3"*24].update(invalid)
                self.path.write_text(json.dumps(data))
                restored, _, protect = open_records(self.path, PROFILE, self.slots)
                self.assertTrue(protect)
                self.assertEqual(restored["snapshots"], self.db["snapshots"])
                self.assertIsNone(restored["live"])

    def test_changed_slot_during_settlement_cannot_restore(self):
        self.load(KNOWN, settle=False)
        changed = dict(self.slots, SARC0010=row("c", "v3", "5"))
        process_batch(self.db, ["ACESAVE SETTLED lucia clock=0"], changed, False, 1, None)
        self.assertEqual(self.db["status"], "hold")
        self.assertIsNone(recovery_target(self.db))

    def test_no_backup_fallback_for_wrong_schema_or_profile(self):
        observe.persist(self.db)
        observe.persist(self.db)
        for change in (dict(schema=9), dict(provider="different")):
            data = json.dumps(dict(self.db, **change))
            self.path.write_text(data)
            with self.assertRaises(StorageError):
                open_records(self.path, PROFILE, self.slots)
            self.assertEqual(self.path.read_text(), data)

    def test_invalid_backup_cannot_activate(self):
        self.db["snapshots"]["3"*24]["kit"]["lucia"] = -1
        observe.persist(self.db)
        observe.persist(self.db)
        with self.assertRaises(StorageError):
            open_records(self.path, PROFILE, self.slots)
