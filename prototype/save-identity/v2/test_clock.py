"""Synthetic VISE log sequences. No game files or live observer data."""
import contextlib
import io
import unittest

from observe import process_batch, spend_test_token


NOON = "[INFO] [vise-menu] Time: Noon (12:00)"
BACK = "[INFO] ACESAVE CLOCK-JUMP -37535 after 27ms"
LOST = "[INFO] ACESAVE SAVE-LOST 19 unresolved"
DOUBT = "[INFO] ACESAVE DOUBT clock-back"
SETTLED = "[INFO] ACESAVE SETTLED lucia clock=1564574424 bank=available guess=- none"
WRITE = "[INFO] ACESAVE SAVE-HELD auto? clock=1564574860"
SLOT = "SARC0009"


class ClockTests(unittest.TestCase):
    def setUp(self):
        self.enterContext(contextlib.redirect_stdout(io.StringIO()))
        self.reset()

    def reset(self):
        self.change = None
        self.old = dict(version="v1", directory="slot", revision="old")
        self.slots = {SLOT: self.old}
        self.db = dict(
            slots=self.slots, status="matched", player="lucia", started=True, trace=[],
            live=dict(jason=4, lucia=2), snapshots={"old": dict(self.old, kit=dict(jason=4, lucia=2))},
            candidate=dict(slot=SLOT, atRead=self.old, historical=False, settled=True),
            skipWrite=False, pendingWrite=None, commit=None)
        spend_test_token(self.db, "lucia", 2)

    def feed(self, *lines, t=0, historical=False):
        self.change = process_batch(self.db, lines, self.slots, historical, t, self.change)

    def test_noon_then_overwrite(self):
        self.feed(NOON)
        self.feed(BACK, LOST, DOUBT, t=.4)
        self.assertEqual(self.db["status"], "hold")
        with self.assertRaises(SystemExit):
            spend_test_token(self.db, "lucia", 1)
        self.feed(SETTLED, t=2.4)
        self.assertEqual(self.db["status"], "matched")
        self.assertEqual(self.db["candidate"]["slot"], SLOT)
        self.slots = {SLOT: dict(self.old, version="v2", revision="new")}
        self.feed(t=10)
        self.feed(WRITE, t=17)
        self.assertEqual(self.db["snapshots"]["old"]["kit"], dict(jason=4, lucia=2))
        self.assertEqual(self.db["snapshots"]["new"]["kit"], dict(jason=4, lucia=1))
        self.feed(NOON, BACK, DOUBT, t=20)
        self.feed(SETTLED, t=22)
        self.assertEqual(self.db["status"], "matched")
        self.assertEqual(self.db["candidate"]["atRead"]["revision"], "old")
        self.assertEqual(self.db["live"]["lucia"], 1)

    def test_unbound_overwrite_cannot_use_time_exception(self):
        self.slots = {SLOT: dict(self.old, version="v2", revision="unbound")}
        self.feed(t=1)
        self.feed(t=65)
        self.feed(NOON, BACK, DOUBT, SETTLED, t=70)
        self.assertEqual(self.db["status"], "hold")

    def test_forward_preserves_existing_skip(self):
        self.db["skipWrite"] = True
        self.feed(NOON, BACK.replace("-37535", "+600"), DOUBT.replace("back", "forward"), SETTLED)
        self.assertEqual(self.db["status"], "matched")
        self.assertEqual(self.db["live"]["lucia"], 1)
        self.assertTrue(self.db["skipWrite"])

    def test_unverified_transitions(self):
        for lines in [
            [BACK, DOUBT, SETTLED],
            [NOON, DOUBT, SETTLED],
            [NOON, BACK.replace("27ms", "20000ms"), DOUBT, SETTLED],
            [NOON, BACK, DOUBT.replace("back", "forward"), SETTLED],
            [NOON, BACK, DOUBT, SETTLED.replace("lucia", "jason")],
            [NOON, BACK, DOUBT, SETTLED.replace("1564574424", "1564575424")],
            [NOON, BACK, DOUBT, WRITE, SETTLED],
            [NOON, BACK, DOUBT, "ACESAVE GAP load-pending", SETTLED],
            [NOON, BACK, DOUBT, "ACESAVE START schema=1", SETTLED],
        ]:
            with self.subTest(lines=lines):
                self.reset()
                self.feed(*lines)
                self.assertEqual(self.db["status"], "hold")

    def test_stale_or_interrupted(self):
        for kind in ("late", "historical", "slot", "restart", "pending", "already held"):
            with self.subTest(kind=kind):
                self.reset()
                if kind == "pending":
                    self.feed(WRITE)
                if kind == "already held":
                    self.feed(DOUBT)
                self.feed(NOON, BACK, LOST, DOUBT, historical=kind == "historical")
                if kind == "slot":
                    self.slots = {SLOT: dict(self.old, revision="replacement")}
                if kind == "restart":
                    self.change = None
                self.feed(SETTLED, t=9 if kind == "late" else 2)
                self.assertEqual(self.db["status"], "hold")

    def test_real_load_wins(self):
        other = dict(version="v1", directory="second", revision="other")
        self.slots["SARC0007"] = other
        self.db["snapshots"]["other"] = dict(other, kit=dict(jason=4, lucia=3))
        self.feed(NOON, BACK, LOST, DOUBT)
        self.feed("ACESAVE GAP load-pending",
                  "save blob: SARC0007 read by the title (read_async, example), new generation",
                  BACK, DOUBT, SETTLED, t=2)
        self.assertEqual(self.db["candidate"]["slot"], "SARC0007")
        self.assertEqual(self.db["live"]["lucia"], 3)


if __name__ == "__main__":
    unittest.main()
