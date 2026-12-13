"""Tests for tools/update_server.py, with throwaway git repos and a pretend smoke test.
Run: python3 -m unittest discover -s tools/tests"""
import os
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import update_server as us  # noqa: E402


def git(cwd, *args):
    subprocess.run(["git", "-c", "user.name=test", "-c", "user.email=test@example.invalid",
                    "-c", "commit.gpgsign=false", "-c", "init.defaultBranch=main", *args],
                   cwd=cwd, check=True, capture_output=True)


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


class UpdateServer(unittest.TestCase):
    """origin = the server repo on GitHub, dev = where updates are made, live = the server's clone."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.origin = os.path.join(tmp.name, "origin.git")
        self.dev = os.path.join(tmp.name, "dev")
        self.live = os.path.join(tmp.name, "live")
        os.makedirs(self.origin)
        git(self.origin, "init", "--bare", "-q")
        git(tmp.name, "clone", "-q", self.origin, self.dev)
        write(os.path.join(self.dev, "plugins", "a.smx"), "a1")
        write(os.path.join(self.dev, "cfg", "custom.cfg"), "owner settings\n")
        git(self.dev, "add", ".")
        git(self.dev, "commit", "-q", "-m", "first")
        git(self.dev, "push", "-q", "origin", "HEAD:main")
        git(tmp.name, "clone", "-q", "-b", "main", self.origin, self.live)
        # The owner changed a setting on the server and never committed it.
        write(os.path.join(self.live, "cfg", "custom.cfg"), "owner settings\nchanged on the server\n")
        self.said = []

    def publish_update(self):
        write(os.path.join(self.dev, "plugins", "a.smx"), "a2")
        write(os.path.join(self.dev, "plugins", "new.smx"), "new")
        git(self.dev, "add", ".")
        git(self.dev, "commit", "-q", "-m", "second")
        git(self.dev, "push", "-q", "origin", "HEAD:main")

    def head(self):
        return us.git(self.live, "rev-parse", "HEAD")[1]

    def update(self, smoke_result, **kw):
        return us.update(self.live, lambda: smoke_result, say=self.said.append, **kw)

    def test_good_update_stays(self):
        before = self.head()
        self.publish_update()
        self.assertEqual(self.update(0), 0)
        self.assertNotEqual(self.head(), before)
        self.assertEqual(read(os.path.join(self.live, "plugins", "a.smx")), "a2")
        self.assertIn("changed on the server", read(os.path.join(self.live, "cfg", "custom.cfg")))

    def test_bad_update_is_rolled_back_and_local_changes_survive(self):
        before = self.head()
        self.publish_update()
        self.assertEqual(self.update(1), 1)
        self.assertEqual(self.head(), before)
        self.assertEqual(read(os.path.join(self.live, "plugins", "a.smx")), "a1")
        self.assertFalse(os.path.exists(os.path.join(self.live, "plugins", "new.smx")))
        self.assertIn("changed on the server", read(os.path.join(self.live, "cfg", "custom.cfg")))
        self.assertIn("went back to", self.said[-1])

    def test_untestable_update_is_rolled_back_too(self):
        before = self.head()
        self.publish_update()
        self.assertEqual(self.update(2), 1)
        self.assertEqual(self.head(), before)

    def test_no_rollback_keeps_the_new_version(self):
        before = self.head()
        self.publish_update()
        self.assertEqual(self.update(1, rollback=False), 1)
        self.assertNotEqual(self.head(), before)

    def test_nothing_new(self):
        before = self.head()
        self.assertEqual(self.update(0), 0)
        self.assertEqual(self.update(1), 1)          # the current version is broken: nothing to undo
        self.assertEqual(self.head(), before)

    def test_pull_that_would_overwrite_a_local_change_changes_nothing(self):
        before = self.head()
        write(os.path.join(self.dev, "cfg", "custom.cfg"), "owner settings\nchanged in the update\n")
        git(self.dev, "add", ".")
        git(self.dev, "commit", "-q", "-m", "touches the same file")
        git(self.dev, "push", "-q", "origin", "HEAD:main")
        smoke_ran = []
        code = us.update(self.live, lambda: smoke_ran.append(1) or 0, say=self.said.append)
        self.assertEqual(code, 2)
        self.assertEqual(self.head(), before)
        self.assertEqual(smoke_ran, [])              # never tested a half-updated server
        self.assertIn("changed on the server", read(os.path.join(self.live, "cfg", "custom.cfg")))

    def test_news_only_after_a_good_update(self):
        posted = []
        self.publish_update()
        self.assertEqual(self.update(1, announce=lambda: posted.append(1)), 1)
        self.assertEqual(posted, [])                 # a rolled-back update announces nothing
        self.assertEqual(self.update(0, announce=lambda: posted.append(1)), 0)
        self.assertEqual(posted, [1])

    def test_a_discord_failure_keeps_the_good_update(self):
        before = self.head()
        self.publish_update()

        def broken():
            raise RuntimeError("no internet")
        self.assertEqual(self.update(0, announce=broken), 0)
        self.assertNotEqual(self.head(), before)
        self.assertTrue(any("Discord" in line for line in self.said))

    def test_repo_root(self):
        self.assertEqual(us.repo_root(self.live), self.live)
        self.assertEqual(us.repo_root(os.path.join(self.live, "l4d2")), self.live)   # the game folder
        self.assertIsNone(us.repo_root(os.path.join(os.path.dirname(self.live), "elsewhere", "l4d2")))


if __name__ == "__main__":
    unittest.main()
