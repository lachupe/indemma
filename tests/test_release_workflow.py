# guards: .github/workflows/release.yml
"""The release workflow never writes the tag's release: the native libraries reach players only inside the engine's
chunks, and loose .so/.dll/.dylib files on a release page are noise (the user, 2026-12-05, on v0.0.1's draft). The
ci-native store is written by tools/release/native_store.py, not by a `gh release` line in the workflow."""
import os
import unittest

import yaml

WORKFLOW = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".github", "workflows", "release.yml")


class ReleaseWorkflow(unittest.TestCase):
    def test_no_step_writes_a_release(self):
        with open(WORKFLOW) as handle:
            jobs = yaml.safe_load(handle)["jobs"]
        found = [f"{name}: {step.get('name', '')}" for name, job in jobs.items() for step in job.get("steps", [])
                 if any(word in str(step.get("run", "")) for word in ("gh release create", "gh release upload",
                                                                         "gh release edit"))]
        self.assertEqual(found, [], "the workflow writes a release; the desktop's publish_base.py makes the draft")


if __name__ == "__main__":
    unittest.main()
