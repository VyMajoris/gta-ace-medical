"""Simulate Windows sharing errors against disposable files only."""
import json
import os
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

import observe


class PersistTests(unittest.TestCase):
    def setUp(self):
        folder = self.enterContext(TemporaryDirectory())
        self.db = Path(folder) / "test.json"
        self.enterContext(patch.object(observe, "DB", self.db))
        self.enterContext(patch.object(observe.time, "sleep"))
        self.locked = PermissionError("file in use")
        self.locked.winerror = 5
        observe.persist({"count": 2})

    def test_temporary_denial_on_both_replacements(self):
        replace = os.replace
        attempted = set()

        def deny_once(src, dest):
            if dest not in attempted:
                attempted.add(dest)
                raise self.locked
            replace(src, dest)

        with patch.object(os, "replace", side_effect=deny_once):
            observe.persist({"count": 1})
        self.assertEqual(json.loads(self.db.read_text()), {"count": 1})
        self.assertEqual(json.loads(self.db.with_suffix(".previous.json").read_text()), {"count": 2})

    def test_persistent_denial_keeps_original(self):
        with patch.object(os, "replace", side_effect=self.locked) as replace:
            with self.assertRaises(PermissionError):
                observe.persist({"count": 1})
            self.assertEqual(replace.call_count, 8)
        self.assertEqual(json.loads(self.db.read_text()), {"count": 2})
