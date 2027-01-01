"""FIX.791 step 3: which hand specs a landing applies (tools/place_by_hand.py changed, the one decider of
tools/land_package.sh step 4). A spec only renamed or reformatted is unchanged; rs791 re-applied 127 renamed specs."""
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class ChangedSpecs(unittest.TestCase):
    """The specs a landing applies (tools/place_by_hand.py changed, land_package.sh step 4): a rename whose content differs
    only by the renamed specs' names is no change. rs791 re-applied the 127 renamed specs and an older one failed."""

    def test_a_rename_or_a_reformat_is_no_change_and_real_edits_are(self):
        import json
        import subprocess
        import sys
        import tempfile
        sys.path.insert(0, os.path.join(ROOT, "tools"))
        import place_by_hand
        with tempfile.TemporaryDirectory() as repo:
            folder = os.path.join(repo, "tools", "place_by_hand")
            os.makedirs(folder)

            def write(name, value):
                with open(os.path.join(folder, name), "w") as handle:
                    json.dump(value, handle, indent="\t")

            def git(*args):
                return subprocess.run(["git", "-C", repo, "-c", "user.email=t@t", "-c", "user.name=t", *args],
                                      check=True, capture_output=True, text=True).stdout
            git("init", "-q", "-b", "main")
            write("mapedit_1119_x.json", {"name": "mapedit-1119-x", "rooms": [{"room": "map:1", "at": [1, 2, 0],
                  "evidence": "after mapedit-1119-y (tools/place_by_hand/mapedit_1119_y.json)"}]})
            write("mapedit_1119_y.json", {"name": "mapedit-1119-y", "rooms": [{"room": "map:2", "at": [3, 4, 0]}]})
            write("reformatted.json", {"name": "reformatted", "rooms": [{"room": "map:3", "at": [89, 1, 0]}]})
            write("edited.json", {"name": "edited", "rooms": [{"room": "map:4", "at": [5, 5, 0]}]})
            write("house_waves.json", {"about": "data", "rows": []})
            git("add", "-A")
            git("commit", "-qm", "base")
            base = git("rev-parse", "HEAD").strip()
            git("mv", "tools/place_by_hand/mapedit_1119_x.json", "tools/place_by_hand/hand_20261119_x.json")
            git("mv", "tools/place_by_hand/mapedit_1119_y.json", "tools/place_by_hand/hand_20261119_y.json")
            write("hand_20261119_x.json", {"name": "hand-20261119-x", "rooms": [{"room": "map:1", "at": [1, 2, 0],
                  "evidence": "after hand-20261119-y (tools/place_by_hand/hand_20261119_y.json)"}]})
            write("hand_20261119_y.json", {"name": "hand-20261119-y", "rooms": [{"room": "map:2", "at": [3, 4, 0]}]})
            write("reformatted.json", {"name": "reformatted", "rooms": [{"room": "map:3", "at": [89.0, 1, 0]}]})
            write("edited.json", {"name": "edited", "rooms": [{"room": "map:4", "at": [6, 5, 0]}]})
            write("new.json", {"name": "new", "rooms": []})
            write("house_waves.json", {"about": "data", "rows": [1]})
            git("add", "-A")
            git("commit", "-qm", "rename and edits")
            changed = place_by_hand.changed_specs(base, "HEAD", root=repo)
            write("reformatted.json", {"name": "reformatted", "rooms": [{"room": "map:3", "at": [90, 1, 0]}]})
            working = place_by_hand.changed_specs(base, None, root=repo)
        self.assertEqual(sorted(changed), ["tools/place_by_hand/edited.json", "tools/place_by_hand/new.json"])
        self.assertEqual(sorted(working), sorted(changed + ["tools/place_by_hand/reformatted.json"]))


if __name__ == "__main__":
    unittest.main()
