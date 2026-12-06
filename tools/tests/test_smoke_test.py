"""Tests for tools/smoke_test.py (the parts that don't need a server). Run: python3 -m unittest discover -s tools/tests"""
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import smoke_test as st  # noqa: E402

REPORT = "\n".join([
    "map\tc2m1_highway",
    "plugin\tadminmenu.smx\trunning\tAdmin Menu",
    "plugin\tlefordianos\\lef_votes.smx\trunning\tLefordianos Votes",
    "plugin\tlefordianos\\fixes\\broken_fix.smx\tfailed\tBroken",
    "plugin\tnextmap.smx\tfailed\tNextmap",
    "plugin\tlef_smoke_test.smx\trunning\thelper",
    "exts-begin",
    "[SM] Displaying 2 extensions:",
    "[01] Left 4 DHooks (1.0): fine",
    '[02] <FAILED> file "actions.ext.dll": too old',
    "exts-end",
    "done\tmap",
])


class SmokeTest(unittest.TestCase):
    def test_read_report(self):
        report = st.read_report(REPORT)
        self.assertEqual(report["map"], "c2m1_highway")
        self.assertEqual(report["done"], "map")
        self.assertEqual(report["plugins"]["lefordianos/lef_votes"], ("running", "Lefordianos Votes"))
        self.assertEqual(len(report["exts"]), 3)

    def test_plugins_on_disk_skips_folders_sourcemod_does_not_load(self):
        with tempfile.TemporaryDirectory() as tmp:
            for rel in ("adminmenu.smx", "lefordianos/Lef_Votes.smx", "lefordianos/fixes/a.smx",
                        "disabled/off.smx", "lefordianos/optional/later.smx", "notes.txt"):
                path = os.path.join(tmp, *rel.split("/"))
                os.makedirs(os.path.dirname(path), exist_ok=True)
                open(path, "w").close()
            self.assertEqual(st.plugins_on_disk(tmp), {"adminmenu", "lefordianos/lef_votes", "lefordianos/fixes/a"})

    def test_judge(self):
        on_disk = {"adminmenu", "lefordianos/lef_votes", "lefordianos/fixes/broken_fix",
                   "lefordianos/never_listed", "nextmap", "lef_smoke_test"}
        events = [
            {"kind": "load", "plugin": "broken_fix", "message": 'Could not find required plugin "x"',
             "where": "", "time": "21:00:00", "map": ""},
            {"kind": "error", "plugin": "lef_votes", "message": 'Language phrase "X" not found',
             "where": "lef_votes.sp::Show, line 9", "time": "21:00:01", "map": "c2m1_highway"},
            {"kind": "load", "plugin": "nextmap", "message": "Nextmap is incompatible with this game.",
             "where": "", "time": "21:00:00", "map": ""},
        ]
        problems = st.judge(on_disk, st.read_report(REPORT), events)
        self.assertEqual(len(problems), 4, problems)
        text = "\n".join(problems)
        self.assertIn("lefordianos/fixes/broken_fix.smx is 'failed', not running: Could not find required plugin", text)
        self.assertIn("lefordianos/never_listed.smx did not load", text)
        self.assertIn("actions.ext.dll", text)
        self.assertIn("lef_votes: Language phrase", text)
        self.assertNotIn("nextmap", text)          # SourceMod's own plugin that refuses L4D2: expected

    def test_all_good(self):
        report = st.read_report("plugin\ta.smx\trunning\tA\nexts-begin\n[01] Fine (1.0): ok\nexts-end\ndone\tmap\n")
        self.assertEqual(st.judge({"a", "lef_smoke_test"}, report, []), [])


if __name__ == "__main__":
    unittest.main()
