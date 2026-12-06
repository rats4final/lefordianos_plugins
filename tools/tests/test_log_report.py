"""Tests for tools/log_report.py. Run: python3 -m unittest discover -s tools/tests"""
import contextlib
import io
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import log_report as lr  # noqa: E402


def log(*entries):
    return [f"L 11/13/2026 - {clock}: {text}\n" for clock, text in entries]


def error(clock, plugin, message, frame):
    return [(clock, f"[SM] Exception reported: {message}"), (clock, f"[SM] Blaming: {plugin}"),
            (clock, "[SM] Call stack trace:"), (clock, "[SM]   [0] VFormat"), (clock, f"[SM]   [1] {frame}")]


START = "SourceMod error session started"
CLOSE = "Error log file session closed."
NIGHT = log(
    ("21:00:00", START), ("21:00:00", 'Info (map "c2m1_highway") (file "x")'),
    *error("21:00:05", "lefordianos\\fixes\\bequiet.smx", 'Language phrase "SurvivorSay" not found (arg 4)',
           "Line 141, C:\\Users\\Sir\\include\\colors.inc::CPrintToChat"),
    *error("21:00:09", "lefordianos\\fixes\\bequiet.smx", 'Language phrase "InfectedSay" not found (arg 4)',
           "Line 141, include\\colors.inc::CPrintToChat"),
    ("21:10:00", CLOSE),
    ("21:10:01", START), ("21:10:01", 'Info (map "c2m2_fairgrounds") (file "x")'),
    *error("21:15:00", "lefordianos/fix.smx", "Invalid Handle 3ac00cb8 (error 2)", "Line 121, fix.sp::Hook"),
    # no "session closed": the server died here
    ("21:20:00", START), ("21:20:00", 'Info (map "c2m2_fairgrounds") (file "x")'),
    ("21:20:01", '[SM] Unable to load plugin "lefordianos\\l4d_afk_commands.smx": Native "X" was not found'),
    ("21:20:02", "[lefordianos\\lef_steam_bans.smx] lef_bans_apikey is empty"),
    ("21:30:00", CLOSE),
)


class Parse(unittest.TestCase):
    def setUp(self):
        self.events, self.cuts = lr.parse_log(NIGHT)

    def test_events(self):
        self.assertEqual([(e["kind"], e["plugin"]) for e in self.events],
                         [("error", "bequiet"), ("error", "bequiet"), ("error", "fix"),
                          ("load", "l4d_afk_commands"), ("log", "lef_steam_bans")])
        self.assertEqual(self.events[0]["where"], "colors.inc::CPrintToChat, line 141")
        self.assertEqual(self.events[2]["map"], "c2m2_fairgrounds")

    def test_a_map_change_is_not_a_crash_but_a_missing_close_is(self):
        self.assertEqual(self.cuts, [("21:20:00", 3)])
        (clock, tail), = lr.before_cuts(self.events, self.cuts)
        self.assertEqual(tail[0]["plugin"], "fix")   # newest first: the clue is on top

    def test_same_problem_is_grouped(self):
        groups = list(lr.group(self.events).values())
        # The two phrases and the two build folders are one problem; so are two different handles.
        self.assertEqual([(g["plugin"], g["count"]) for g in groups],
                         [("bequiet", 2), ("fix", 1), ("l4d_afk_commands", 1), ("lef_steam_bans", 1)])
        self.assertEqual(lr.signature("fix", "Invalid Handle 3ac00cb8 (error 2)", "fix.sp::Hook, line 121"),
                         lr.signature("fix", "Invalid Handle c5300a22 (error 2)", "fix.sp::Hook, line 130"))

    def test_plugin_name_ignores_folders_and_slashes(self):
        self.assertEqual(lr.plugin_name("lefordianos\\fixes\\bequiet.smx"), "bequiet")
        self.assertEqual(lr.plugin_name("lefordianos/fixes/bequiet.smx"), "bequiet")


class Report(unittest.TestCase):
    def run_report(self, files, shown):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            result = lr.report(files, shown)
        return result, out.getvalue()

    def test_new_only_counts_against_older_logs(self):
        with tempfile.TemporaryDirectory() as tmp:
            old = os.path.join(tmp, "errors_20261112.log")
            new = os.path.join(tmp, "errors_20261113.log")
            with open(old, "w", encoding="utf-8") as f:
                f.writelines(log(("20:00:00", START), *error("20:00:01", "lefordianos\\fixes\\bequiet.smx",
                                 'Language phrase "X" not found (arg 4)', "Line 99, colors.inc::CPrintToChat")))
            with open(new, "w", encoding="utf-8") as f:
                f.writelines(NIGHT)
            self.assertEqual(lr.find_logs(tmp), tmp)
            (found_new, found_load), text = self.run_report([old, new], {new})
            self.assertTrue(found_new and found_load)
            self.assertNotIn("2026-11-12", text)             # older nights are not printed
            new_lines = [l for l in text.splitlines() if l.strip().startswith("NEW")]
            self.assertTrue(any("fix:" in l for l in new_lines))
            self.assertFalse(any("bequiet" in l for l in new_lines))   # seen the night before
            self.assertIn("server died 1 time(s)", text)

            (found_new, found_load), _ = self.run_report([old, new], {old})
            self.assertTrue(found_new)                       # the very first log: everything is new
            self.assertFalse(found_load)


if __name__ == "__main__":
    unittest.main()
