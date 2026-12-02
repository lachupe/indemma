"""FIX.800: a landing merges the registry by row and regenerates its page (tools/facts.py merge, land_package.sh step 2).
w1202 dropped fix/way-records-795 and fix/walls-s2b-793: each added its own row to docs/contracts/facts.json, and the
generated page conflicted every time. Rows added on both sides are both kept; the same row changed differently on both
sides is still a real conflict."""
import json
import os
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import facts  # noqa: E402


def row(ident, **fields):
    base = {"id": ident, "sees": "a thing " + ident, "stage": "3", "owner": "bake/x.py", "state": "open", "ticket": "FIX.1"}
    base.update(fields)
    return base


def registry(*rows, known=()):
    return {"rows": list(rows), "mirror_phrases": {"pattern": "mirror of", "known": list(known)}, "unchecked_ceiling": 5}


class Merge3(unittest.TestCase):
    def test_rows_added_on_both_sides_are_both_kept_in_order(self):
        base = registry(row("a"), row("c"))
        ours = registry(row("a"), row("way"), row("c"))
        theirs = registry(row("a"), row("c"), row("wall"))
        merged = facts.merge3(base, ours, theirs)
        self.assertEqual([r["id"] for r in merged["rows"]], ["a", "way", "c", "wall"])

    def test_a_row_changed_on_one_side_is_taken_and_removed_on_one_side_goes(self):
        base = registry(row("a"), row("b"), row("c"))
        ours = registry(row("a", state="settled"), row("b"), row("c"))
        theirs = registry(row("a"), row("c"))
        merged = facts.merge3(base, ours, theirs)
        self.assertEqual([(r["id"], r["state"]) for r in merged["rows"]], [("a", "settled"), ("c", "open")])

    def test_the_same_row_changed_differently_is_a_real_conflict(self):
        base = registry(row("a"))
        with self.assertRaises(facts.MergeConflict) as caught:
            facts.merge3(base, registry(row("a", owner="bake/one.py")), registry(row("a", owner="bake/two.py")))
        self.assertIn("row a", str(caught.exception))

    def test_the_same_change_on_both_sides_is_no_conflict(self):
        base = registry(row("a"))
        same = registry(row("a", state="settled"))
        self.assertEqual(facts.merge3(base, same, json.loads(json.dumps(same)))["rows"][0]["state"], "settled")

    def test_known_mirror_phrases_merge_as_a_set(self):
        base = registry(known=["x.py", "y.py", "z.py"])
        ours = registry(known=["y.py", "z.py"])            # ours deleted x's copy
        theirs = registry(known=["x.py", "y.py", "z.py", "n.py"])   # theirs added one
        self.assertEqual(facts.merge3(base, ours, theirs)["mirror_phrases"]["known"], ["n.py", "y.py", "z.py"])


class Page(unittest.TestCase):
    PAGE = "# Where\n\nprose\n\n" + facts.TABLE_BEGIN + "\nold table\n" + facts.TABLE_END + "\n"

    def test_the_table_comes_from_the_merged_registry(self):
        merged = registry(row("way"), row("wall"))
        text = facts.merge_page(self.PAGE, self.PAGE.replace("old table", "ours"), self.PAGE.replace("old table", "theirs"), merged)
        self.assertIn("`way`", text)
        self.assertIn("`wall`", text)
        self.assertNotIn("ours", text)

    def test_prose_from_the_side_that_changed_it_and_both_is_a_conflict(self):
        merged = registry(row("a"))
        theirs = self.PAGE.replace("prose", "new prose")
        self.assertIn("new prose", facts.merge_page(self.PAGE, self.PAGE, theirs, merged))
        with self.assertRaises(facts.MergeConflict):
            facts.merge_page(self.PAGE, self.PAGE.replace("prose", "mine"), theirs, merged)


class InAGitMerge(unittest.TestCase):
    def test_two_branches_that_each_add_a_row_merge(self):
        with tempfile.TemporaryDirectory() as repo:
            def git(*args, check=True):
                return subprocess.run(["git", "-C", repo, "-c", "user.email=t@t", "-c", "user.name=t", *args],
                                      check=check, capture_output=True, text=True)

            def write(rows):
                os.makedirs(os.path.join(repo, "docs", "contracts"), exist_ok=True)
                os.makedirs(os.path.join(repo, "docs", "architecture"), exist_ok=True)
                data = registry(*rows)
                with open(os.path.join(repo, facts.REGISTRY), "w") as handle:
                    handle.write(json.dumps(data, indent=1) + "\n")
                with open(os.path.join(repo, facts.MAP_PAGE), "w") as handle:
                    handle.write(facts.page_with_table(Page.PAGE, data))
            git("init", "-q", "-b", "main")
            write([row("a")])
            git("add", "-A")
            git("commit", "-qm", "base")
            git("checkout", "-qb", "way")
            write([row("a"), row("way")])
            git("commit", "-qam", "way row")
            git("checkout", "-q", "main")
            write([row("a"), row("wall")])
            git("commit", "-qam", "wall row")
            self.assertNotEqual(git("merge", "--no-edit", "way", check=False).returncode, 0)   # git alone conflicts
            facts.merge_in_tree(repo)
            git("add", facts.REGISTRY, facts.MAP_PAGE)
            self.assertEqual(git("diff", "--name-only", "--diff-filter=U").stdout, "")
            with open(os.path.join(repo, facts.REGISTRY)) as handle:
                self.assertEqual([r["id"] for r in json.load(handle)["rows"]], ["a", "way", "wall"])
            with open(os.path.join(repo, facts.MAP_PAGE)) as handle:
                page = handle.read()
            self.assertIn("`way`", page)
            self.assertNotIn("<<<<<<<", page)


if __name__ == "__main__":
    unittest.main()
