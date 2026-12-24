"""Regression cases for the first autosave after a manual title read."""
import contextlib
import io
import unittest

from observe import process_batch

READ = "save blob: SARC0010 read by the title (read_async, example), new generation"
LOST = "ACESAVE SAVE-LOST 1 unresolved"
SETTLED = "ACESAVE SETTLED lucia clock=1564577052 bank=available guess=- none"
HELD = "ACESAVE SAVE-HELD auto? clock=1564577700"
MERGED = "ACESAVE SAVE-MERGED 2"


class AutosaveTests(unittest.TestCase):
    def setUp(self):
        self.enterContext(contextlib.redirect_stdout(io.StringIO()))
        manual = dict(version="v2", directory="manual", revision="saved")
        auto = dict(version="v705", directory="auto", revision="before")
        self.before = dict(SARC0010=manual, SARC0015=auto)
        self.after = dict(self.before, SARC0015=dict(auto, version="v706", revision="first"))
        self.db = dict(slots=self.before, status="matched", player="lucia", trace=[],
                       live=dict(jason=4, lucia=0), candidate=None, skipWrite=False,
                       pendingWrite=None, commit=None,
                       snapshots={"saved": dict(manual, kit=dict(jason=4, lucia=1))})

    def feed(self, *lines, slots=None, t=0, historical=False):
        process_batch(self.db, lines, slots or self.before, historical, t, None)

    def test_first_held_save_after_manual_load(self):
        self.feed(LOST, READ, SETTLED)
        self.assertEqual(self.db["live"]["lucia"], 1)
        self.feed(HELD, slots=self.after, t=60)
        self.assertIn("first", self.db["snapshots"])
        self.assertEqual(self.db["snapshots"]["first"]["kit"], dict(jason=4, lucia=1))

    def test_directory_then_signal(self):
        self.feed(LOST, READ, SETTLED)
        self.feed(slots=self.after, t=10)
        self.feed(HELD, slots=self.after, t=12)
        self.assertIn("first", self.db["snapshots"])

    def test_old_submission_cancelled_and_new_signal_then_directory(self):
        self.feed(HELD)
        self.feed(LOST)
        self.assertIsNone(self.db["pendingWrite"])
        self.feed(READ, SETTLED)
        self.feed(HELD, t=10)
        self.feed(slots=self.after, t=12)
        self.assertIn("first", self.db["snapshots"])

    def test_merged_submission_still_skipped(self):
        self.feed(LOST, READ, SETTLED)
        self.feed(MERGED)
        self.feed(HELD, slots=self.after, t=1)
        self.assertNotIn("first", self.db["snapshots"])
        self.assertFalse(self.db["skipWrite"])

    def test_old_directory_cannot_claim_the_new_signal(self):
        self.feed(slots=self.after)
        self.assertIsNotNone(self.db["commit"])
        self.feed(LOST, READ, SETTLED, slots=self.after, t=1)
        self.assertIsNone(self.db["commit"])
        self.feed(HELD, slots=self.after, t=2)
        self.assertNotIn("first", self.db["snapshots"])

    def test_delayed_autosave_still_expires(self):
        self.feed(LOST, READ, SETTLED)
        self.feed(slots=self.after, t=10)
        self.feed(HELD, slots=self.after, t=15)
        self.assertNotIn("first", self.db["snapshots"])

    def test_lost_does_not_cancel_a_merge_guard(self):
        self.feed(MERGED, LOST)
        self.assertTrue(self.db["skipWrite"])

    def test_no_pairing_before_settlement(self):
        self.feed(LOST, READ, HELD, SETTLED)
        self.feed(slots=self.after, t=1)
        self.assertNotIn("first", self.db["snapshots"])

    def test_no_pairing_on_historical_read(self):
        self.feed(LOST, READ, SETTLED, historical=True)
        self.feed(HELD, slots=self.after, t=1)
        self.assertNotIn("first", self.db["snapshots"])

    def test_no_pairing_without_snapshot(self):
        self.db["snapshots"].clear()
        self.feed(LOST, READ, SETTLED)
        self.feed(HELD, slots=self.after, t=1)
        self.assertNotIn("first", self.db["snapshots"])
