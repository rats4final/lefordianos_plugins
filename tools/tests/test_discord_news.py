"""Tests for tools/discord_news.py, with a pretend Discord (nothing is sent).
Run: python3 -m unittest discover -s tools/tests"""
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import discord_news as dn  # noqa: E402

NEWS = """# Novedades

Intro text that is never posted.

## 2026-12-13

- **!pedirtank**: pide el tank.
- **!revivir**: vuelve el que se mato.

## 2026-12-05

- **Taaannnk!!** nuevo modo.

## Como escribir esto

Notes for the owner, never posted.
"""


class Parse(unittest.TestCase):
    def test_sections_by_date_only(self):
        entries = dn.parse_news(NEWS)
        self.assertEqual([d for d, _ in entries], ["2026-12-13", "2026-12-05"])
        self.assertIn("!pedirtank", entries[0][1])
        self.assertNotIn("Notes for the owner", entries[1][1])
        self.assertNotIn("Intro", entries[0][1] + entries[1][1])

    def test_pending(self):
        entries = dn.parse_news(NEWS)
        self.assertEqual([d for d, _ in dn.pending(entries, None)], ["2026-12-13"])   # first time: newest only
        self.assertEqual([d for d, _ in dn.pending(entries, "2026-12-01")], ["2026-12-05", "2026-12-13"])
        self.assertEqual(dn.pending(entries, "2026-12-13"), [])

    def test_second_update_same_day(self):
        text = "## 2026-12-13 (2)\n\n- b\n\n" + NEWS
        entries = dn.parse_news(text)
        self.assertEqual([d for d, _ in dn.pending(entries, "2026-12-13")], ["2026-12-13 (2)"])
        self.assertIn("13/12/2026", dn.payloads("2026-12-13 (2)", "- b", "")[0]["embeds"][0]["title"])

    def test_split_keeps_lines_whole(self):
        text = "\n".join(f"- line {i} " + "x" * 50 for i in range(200))
        pieces = dn.split_text(text, 1000)
        self.assertTrue(all(len(p) <= 1000 for p in pieces))
        self.assertEqual("\n".join(pieces), text)

    def test_mentions(self):
        first = dn.payloads("2026-12-13", "- a", "@everyone")[0]
        self.assertEqual(first["content"], "@everyone")
        self.assertEqual(first["allowed_mentions"]["parse"], ["everyone"])
        role = dn.payloads("2026-12-13", "- a", "<@&123>")[0]
        self.assertEqual(role["allowed_mentions"]["roles"], ["123"])
        quiet = dn.payloads("2026-12-13", "- a", "")[0]
        self.assertNotIn("content", quiet)
        self.assertEqual(quiet["allowed_mentions"], {"parse": []})

    def test_last_message_has_the_time(self):
        import datetime
        when = datetime.datetime(2026, 12, 13, 22, 30, tzinfo=datetime.timezone.utc)
        messages = dn.payloads("2026-12-13", "\n".join("- " + "y" * 100 for _ in range(100)), "", now=when)
        self.assertEqual(messages[-1]["embeds"][0]["timestamp"], "2026-12-13T22:30:00+00:00")
        self.assertNotIn("timestamp", messages[0]["embeds"][0])

    def test_long_news_ping_once(self):
        messages = dn.payloads("2026-12-13", "\n".join("- " + "y" * 100 for _ in range(100)), "@everyone")
        self.assertGreater(len(messages), 1)
        self.assertEqual(sum("content" in m for m in messages), 1)
        self.assertIn("13/12/2026", messages[0]["embeds"][0]["title"])
        self.assertIn(dn.CHANGELOG_URL, messages[-1]["embeds"][0]["description"])


class Announce(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = os.path.join(tmp.name, "server")
        os.makedirs(self.root)
        self.news = os.path.join(tmp.name, "NEWS.es.md")
        with open(self.news, "w", encoding="utf-8") as f:
            f.write(NEWS)
        self.sent, self.said = [], []
        self.ok = True

    def secrets(self, text):
        with open(os.path.join(self.root, dn.SECRETS), "w", encoding="utf-8") as f:
            f.write(text)

    def send(self, webhook, message):
        self.sent.append((webhook, message))
        return (True, "") if self.ok else (False, "Discord answered 404")

    def run_it(self, **kw):
        return dn.announce(self.root, say=self.said.append, news_file=self.news, send=self.send, **kw)

    def test_not_set_up(self):
        self.assertEqual(self.run_it(), 2)
        self.assertEqual(self.sent, [])

    def test_posts_once(self):
        self.secrets('// comment\nwebhook "https://example.invalid/hook"\nmention "@everyone"\n')
        self.assertEqual(self.run_it(), 0)
        self.assertEqual(len(self.sent), 1)
        self.assertEqual(self.sent[0][0], "https://example.invalid/hook")
        self.assertEqual(self.run_it(), 0)               # nothing new the second time
        self.assertEqual(len(self.sent), 1)

    def test_failure_keeps_it_pending(self):
        self.secrets('webhook "https://example.invalid/hook"\n')
        self.ok = False
        self.assertEqual(self.run_it(), 1)
        self.assertFalse(os.path.exists(os.path.join(self.root, dn.STATE)))
        self.ok = True
        self.assertEqual(self.run_it(), 0)
        self.assertEqual(len(self.sent), 2)

    def test_dry_run_sends_nothing(self):
        self.assertEqual(self.run_it(dry_run=True), 0)
        self.assertEqual(self.sent, [])
        self.assertFalse(os.path.exists(os.path.join(self.root, dn.STATE)))

    def test_repost_a_date(self):
        self.secrets('webhook "https://example.invalid/hook"\n')
        self.assertEqual(self.run_it(only_date="2026-12-05"), 0)
        self.assertIn("Taaannnk", self.sent[0][1]["embeds"][0]["description"])
        self.assertFalse(os.path.exists(os.path.join(self.root, dn.STATE)))   # reposting doesn't move the mark


if __name__ == "__main__":
    unittest.main()
