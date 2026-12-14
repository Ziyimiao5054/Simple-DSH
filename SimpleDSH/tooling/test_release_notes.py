"""Tests for tooling/release_notes.py: one version's section of the changelog.

    python3 -m unittest discover -s tooling -p 'test_*.py'
"""

import unittest

import release_notes

CHANGELOG = """# 更新日志 · Changelog

intro

## 1.0.0 · 2026-12-15

### 中文

新增
一条

### English

Added
one

## 1.8.2 · 2026-12-11

old
"""


class ReleaseNotesTest(unittest.TestCase):
    def test_takes_only_the_named_section(self) -> None:
        body = release_notes.section(CHANGELOG, "1.0.0")
        self.assertTrue(body.startswith("### 中文\n"))
        self.assertIn("### English", body)
        self.assertIn("Added\none", body)
        self.assertNotIn("1.8.2", body)
        self.assertTrue(body.endswith("Added\none\n"))

    def test_a_prefix_does_not_match_another_version(self) -> None:
        with self.assertRaises(KeyError):
            release_notes.section(CHANGELOG, "1.0")
        with self.assertRaises(KeyError):
            release_notes.section(CHANGELOG, "1.8")
        with self.assertRaises(KeyError):
            release_notes.section(CHANGELOG, "2.0.0")

    def test_prerelease_versions_work_too(self) -> None:
        text = CHANGELOG.replace("## 1.0.0 · 2026-12-15", "## 1.0.0-beta.2 · 2026-12-15")
        self.assertIn("### 中文", release_notes.section(text, "1.0.0-beta.2"))

    def test_bad_arguments_exit_nonzero(self) -> None:
        self.assertEqual(2, release_notes.main(["release_notes.py"]))
        self.assertEqual(2, release_notes.main(["release_notes.py", "v1.0.0"]))
        self.assertEqual(1, release_notes.main(["release_notes.py", "9.9.9"]))


if __name__ == "__main__":
    unittest.main()
