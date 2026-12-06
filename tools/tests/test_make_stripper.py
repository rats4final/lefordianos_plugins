"""Tests for tools/make_stripper.py. Run: python3 -m unittest discover -s tools/tests"""
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import make_stripper as ms  # noqa: E402


def lines(text):
    return text.splitlines(keepends=True)


SAMPLE = """\
; ############  DIRECTOR AND EVENT CHANGES  ###########
; =====================================================
; ==                 EXPLOITS BLOCKED                ==
; ==      Block intentionally performed exploits     ==
; =====================================================
add:
; --- Block a roof
{
\t"classname" "env_physics_blocker"
\t"origin" "1 2 3"
}
; --- Block a fence
{
\t"classname" "env_physics_blocker"
\t"origin" "4 5 6"
}
; =====================================================
; ==                  NUISANCE CHANGES               ==
; =====================================================
; --- Fix the door
{
\t"classname" "prop_door_rotating"
}
modify:
; --- Slower elevator
{
\tmatch:
\t{
\t\t"targetname" "elevator"
\t}
\treplace:
\t{
\t\t"speed" "10"
\t}
}
"""


class SplitChunks(unittest.TestCase):
    def test_sections_and_blocks_are_named(self):
        chunks = ms.split_chunks(lines(SAMPLE))
        sections = [c["name"] for c in chunks if c["kind"] == "section"]
        self.assertEqual(sections, ["EXPLOITS BLOCKED", "NUISANCE CHANGES"])
        blocks = [(c["section"], c["name"]) for c in chunks if c["kind"] == "block"]
        self.assertEqual(blocks, [
            ("EXPLOITS BLOCKED", "Block a roof"),
            ("EXPLOITS BLOCKED", "Block a fence"),
            ("NUISANCE CHANGES", "Fix the door"),
            ("NUISANCE CHANGES", "Slower elevator"),
        ])

    def test_nothing_is_lost(self):
        chunks = ms.split_chunks(lines(SAMPLE))
        self.assertEqual("".join(l for c in chunks for l in c["lines"]), SAMPLE)

    def test_dashes_inside_an_entry_do_not_start_a_block(self):
        text = "add:\n; --- One\n{\n\t\"a\" \"b\"\n; --- not a title\n}\n"
        blocks = [c for c in ms.split_chunks(lines(text)) if c["kind"] == "block"]
        self.assertEqual(len(blocks), 1)

    def test_two_title_lines_are_one_block(self):
        text = "add:\n; --- First title\n; --- Second title\n{\n}\n"
        blocks = [c for c in ms.split_chunks(lines(text)) if c["kind"] == "block"]
        self.assertEqual(len(blocks), 1)
        self.assertEqual(blocks[0]["titles"], ["First title", "Second title"])


class FilterFile(unittest.TestCase):
    def test_no_rules_changes_nothing(self):
        new, removed = ms.filter_file(lines(SAMPLE), set(), [])
        self.assertEqual("".join(new), SAMPLE)
        self.assertEqual(removed, [])

    def test_removed_section_keeps_the_mode_of_what_follows(self):
        # "Fix the door" has no mode line of its own: it inherits "add:" from the removed section.
        new, removed = ms.filter_file(lines(SAMPLE), {"EXPLOITS BLOCKED"}, [])
        text = "".join(new)
        self.assertEqual(removed, ["section EXPLOITS BLOCKED"])
        self.assertNotIn("env_physics_blocker", text)
        door = text.index('"prop_door_rotating"')
        self.assertIn("add:\n{", text[:door])
        self.assertLess(text.index("add:"), door)
        ms.check_braces(new, "sample")

    def test_remove_one_block_by_title_prefix(self):
        new, removed = ms.filter_file(lines(SAMPLE), set(), ["block a FENCE"])
        text = "".join(new)
        self.assertEqual(removed, ['block "Block a fence"'])
        self.assertNotIn('"4 5 6"', text)
        self.assertIn('"1 2 3"', text)

    def test_removing_the_block_with_the_mode_line_reinserts_it(self):
        # "Slower elevator" follows "modify:"; drop "Fix the door" (whose chunk holds that line).
        new, _ = ms.filter_file(lines(SAMPLE), set(), ["Fix the door"])
        text = "".join(new)
        self.assertNotIn("prop_door_rotating", text)
        self.assertIn("modify:\n{\n\tmatch:", text)
        self.assertEqual(text.count("modify:"), 1)

    def test_unmatched_rule_removes_nothing(self):
        _, removed = ms.filter_file(lines(SAMPLE), {"NO SUCH SECTION"}, ["no such block"])
        self.assertEqual(removed, [])


class Helpers(unittest.TestCase):
    def test_mode_of(self):
        self.assertEqual(ms.mode_of("  Modify:  \n"), "modify")
        self.assertEqual(ms.mode_of("filter:\n"), "filter")
        self.assertIsNone(ms.mode_of('"add:" "x"\n'))
        self.assertIsNone(ms.mode_of("; add:\n"))

    def test_check_braces(self):
        ms.check_braces(lines("add:\n{\n}\n; } ignored in comments\n"), "ok")
        with self.assertRaises(SystemExit):
            ms.check_braces(lines("add:\n{\n"), "open")
        with self.assertRaises(SystemExit):
            ms.check_braces(lines("}\n"), "closed too early")

    def test_append_extras_adds_a_banner_per_plugin(self):
        out = ms.append_extras(["add:\n", "{\n", "}"], [("lef_x", ["add:\n", "{\n", "}\n"])])
        text = "".join(out)
        self.assertIn("}\n\n; ############  FROM PLUGIN lef_x  ###########\nadd:\n", text)
        # The banner resets the section, so a later rule can't swallow the plugin's entries.
        kinds = [c["kind"] for c in ms.split_chunks(out)]
        self.assertIn("banner", kinds)

    def test_read_rules(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "rules.txt")
            with open(path, "w", encoding="utf-8") as f:
                f.write("# comment\n[global-exclude-sections]\nPill Shifting\n"
                        "[map-exclude-sections]\nC8M1_Apartment: block street | other one\n"
                        "[map-exclude-blocks]\nc1m1_hotel: Fix the Door | Remove x\n")
            rules = ms.read_rules(path)
            self.assertEqual(rules["global-exclude-sections"], ["PILL SHIFTING"])
            self.assertEqual(rules["map-exclude-sections"], {"c8m1_apartment": ["BLOCK STREET", "OTHER ONE"]})
            self.assertEqual(rules["map-exclude-blocks"], {"c1m1_hotel": ["Fix the Door", "Remove x"]})
            with open(path, "w", encoding="utf-8") as f:
                f.write("[no-such-section]\n")
            with self.assertRaises(SystemExit):
                ms.read_rules(path)


if __name__ == "__main__":
    unittest.main()
