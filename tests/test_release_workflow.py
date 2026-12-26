# guards: .github/workflows/release.yml tools/release/build.sh
"""The release workflow never writes the tag's release: the native libraries reach players only inside the engine's
chunks, and loose .so/.dll/.dylib files on a release page are noise (the user, 2026-12-05, on v0.0.1's draft). The
ci-native store is written by tools/release/native_store.py, not by a `gh release` line in the workflow."""
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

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


class ExportConfiguration(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.project = self.root / "project"
        self.original = b"original\r\n\xffno final newline"
        self.config = self.project / "project.godot"
        self.out = self.root / "output"
        self.trace = self.root / "calls"
        self.env = {**os.environ, "SCRATCH": str(self.root), "RELEASE_SIGNING_KEY": "stub", "INDEMMA_TIMEOUT": "5"}
        self.put("tools/machine.sh", "NICE=0\nexport BUILDER=$$\n")
        self.put("tools/store_paths.py", "print('.')\n")
        self.put("tools/release/macapp/launcher_app.py", "print('.')\n")
        for file in ("map.txt", "LICENSE", "docs/map-model.md", "linux_release.x86_64", "libstub.so"):
            self.put(file, "stub")
        for file in ("credits", "sign", "compress"):
            self.put(f"tools/release/{file}.py", "")
        self.put("tools/release/packer.py", """import sys
from pathlib import Path
def loose_files(*args):
    return []
if __name__ == "__main__":
    out = Path(sys.argv[sys.argv.index("--out") + 1])
    (out / "packs").mkdir()
    (out / "chunks").mkdir()
    (out / "packs/manifest.json").write_text('{"release":"stub","packs":[]}')
""")
        self.put("tools/xvfb.sh", '#!/bin/sh\nshift 2\nexec "$@"\n')
        self.put("tools/godot_slot.sh", '#!/bin/sh\nexec "$@"\n')
        self.put("run.sh", """#!/bin/bash
set -eu
out="${!#}"
name="${out##*/}"
cmp project.godot ../original
echo "$name" >> ../calls
echo changed > project.godot
if [[ "$name" == "$TARGET" ]]; then
  if [[ "$MODE" == interrupt ]]; then
    trap 'echo changed-again > project.godot; exit 1' TERM
    kill -TERM "$BUILDER"
    sleep 10
  fi
  exit 3
fi
echo pack > "$out"
""")
        self.config.write_bytes(self.original)
        (self.root / "original").write_bytes(self.original)
        shutil.copyfile(Path(__file__).resolve().parents[1] / "tools/release/build.sh", self.project / "tools/release/build.sh")

    def put(self, name, text):
        path = self.project / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
        if name.endswith(".sh"):
            path.chmod(0o755)

    def build(self, *args, target="", mode=""):
        return subprocess.run(["bash", "tools/release/build.sh", str(self.out), "--platforms=linux", "--native=.", *args],
                              cwd=self.project, env={**self.env, "TARGET": target, "MODE": mode}, capture_output=True, text=True, timeout=12)

    def test_every_export_restores_the_original_on_failure_and_interrupt(self):
        stages = ["indemma.pck", "mobile.pck", "launcher.pck"]
        for index, stage in enumerate(stages):
            for mode, code in (("fail", 1), ("interrupt", 143)):
                with self.subTest(stage=stage, mode=mode):
                    shutil.rmtree(self.out, ignore_errors=True)
                    self.trace.unlink(missing_ok=True)
                    done = self.build(target=stage, mode=mode)
                    self.assertEqual(done.returncode, code, done.stderr)
                    self.assertEqual(self.trace.read_text().splitlines(), stages[:index + 1])
                    self.assertEqual(self.config.read_bytes(), self.original)
                    self.assertEqual(list(self.root.glob("release-export.*")), [])

    def test_successful_exports_restore_between_stages_and_after_the_launcher(self):
        done = self.build()
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(self.trace.read_text().splitlines(), ["indemma.pck", "mobile.pck", "launcher.pck"])
        self.assertEqual(self.config.read_bytes(), self.original)

    def test_incomplete_backup_never_overwrites_the_project(self):
        copy = self.root / "cp"
        copy.write_text("""#!/bin/bash
if [[ "${!#}" == */project.godot ]]; then echo partial > "${!#}"; exit 1; fi
exec "$REAL_CP" "$@"
""")
        copy.chmod(0o755)
        self.env.update(REAL_CP=shutil.which("cp"), PATH=f"{self.root}:{self.env['PATH']}")
        done = self.build()
        self.assertNotEqual(done.returncode, 0)
        self.assertFalse(self.trace.exists())
        self.assertEqual(self.config.read_bytes(), self.original)
        self.assertEqual(list(self.root.glob("release-export.*")), [])

    def test_pre_exported_build_needs_no_project_configuration(self):
        self.config.unlink()
        for name in ("full.pck", "launcher.pck"):
            (self.root / name).write_bytes(b"pack")
        done = self.build(f"--test-exports={self.root}")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertFalse(self.trace.exists())
        self.assertFalse(self.config.exists())


if __name__ == "__main__":
    unittest.main()
