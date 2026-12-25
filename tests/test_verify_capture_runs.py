"""tools/verify_capture.sh splits its views into runs that fit godot_slot.sh's light-job cap (FIX.985): a capture of
184 views ran past the 900 s cap in one Godot. Run here in a scratch checkout with a stub godot_slot.sh that records each
run's capture script and draws a picture for each view.

    python3 -m unittest tests.test_verify_capture_runs
"""
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STUB = r'''#!/usr/bin/env bash
if [[ "$1" == --package-wait=* ]]; then exit "${PACKAGE_RESULT:-0}"; fi
out="" script=""
for a in "$@"; do
  [[ "$a" == --out=* ]] && out="${a#--out=}"
  [[ "$a" == --capture-script=* ]] && script="${a#--capture-script=}"
done
{ echo "RUN"; cat "$script"; } >> "$STUB_LOG"
mkdir -p "$out/run"; echo log > "$out/run/godot.log"
run=1
[[ "$script" =~ capture-script\.([0-9]+)\.txt$ ]] && run="${BASH_REMATCH[1]}"
if [[ -n "${STUB_FAIL_RUN:-}" && "$run" == "$STUB_FAIL_RUN" ]]; then
  echo "stub failed run $run" >> "$out/run/godot.log"
  exit "${STUB_FAIL_CODE:-9}"
fi
if [[ -n "${STUB_REFUSE:-}" ]]; then
  first_view=0 replay=0
  while IFS= read -r line; do
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
    [[ "$line" == "## replayed set-up lines" ]] && { replay=1; continue; }
    [[ "$line" == "#view "* ]] && { first_view=1; replay=0; continue; }
    if [[ "$line" == "$STUB_REFUSE" && "$first_view" == 0 && "$replay" == 0 ]]; then
      echo "Capture console: refused set-up line $STUB_REFUSE: no layer figurez" >> "$out/run/godot.log"
      exit 6
    fi
  done < "$script"
fi
sed -n 's/^#view \([^:]*\):.*/\1/p' "$script" | grep -v '^warmup$' | while read -r name; do echo x > "$out/$name.png"; done
exit 0
'''


class CaptureRuns(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="capture-runs-test-"))
        self.addCleanup(shutil.rmtree, self.tmp, True)
        repo = self.repo = self.tmp / "repo"
        (repo / "tools").mkdir(parents=True)
        shutil.copy2(ROOT / "tools/verify_capture.sh", repo / "tools/verify_capture.sh")
        (repo / "map.conf").write_text("MUME_MAP=/nowhere/map.xml\n")
        (repo / "tools/machine.sh").write_text('machine_resolve() { machine_value=""; }\n')
        (repo / "tools/status.py").write_text("import sys\nprint(' '.join(sys.argv[1:]))\n")
        (repo / "tools/godot_slot.sh").write_text(STUB)
        (repo / "tools/godot_slot.sh").chmod(0o755)
        env = {k: v for k, v in os.environ.items() if not k.startswith(("GODOT_SLOT", "VERIFY", "GIT_"))}
        self.env = dict(env, STUB_LOG=str(self.tmp / "runs.log"), GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t",
                        GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")
        for args in (["init", "-q"], ["add", "-A"], ["commit", "-q", "-m", "first"]):
            subprocess.run(["git", *args], cwd=repo, env=self.env, check=True, capture_output=True)
        names = [f"FIX_1__{i}-close" for i in range(28)] + [f"FIX_2__{i}-close" for i in range(5)]
        lines = ["@hour 12.5", "@hide figure,particles,boats", "warmup:7049:orbit:0:1.1:120"]
        lines += [f"{n}:{100 + i}:orbit:0:0.9:16" for i, n in enumerate(names[:28])]
        lines += ["@hud show"] + [f"{n}:{200 + i}:orbit:0:0.9:16" for i, n in enumerate(names[28:])] + ["@hud hide"]
        self.names = names
        self.views = self.tmp / "views.txt"
        self.views.write_text("\n".join(lines) + "\n")

    def capture(self, **env):
        out = self.tmp / "out"
        done = subprocess.run(["bash", str(self.repo / "tools/verify_capture.sh"), str(self.views), str(out), str(self.repo)],
                              env={**self.env, **env}, capture_output=True, text=True, timeout=60)
        log = self.tmp / "runs.log"
        runs = log.read_text().split("RUN\n")[1:] if log.exists() else []
        return done, out, runs

    def test_wait_timeout_ends_before_a_capture_or_start_report(self):
        done, out, runs = self.capture(PACKAGE_RESULT="75")
        self.assertEqual(done.returncode, 75)
        self.assertFalse(out.exists())
        self.assertNotIn("notify", done.stdout)
        self.assertFalse(runs)

    def test_the_views_go_in_runs_that_fit_the_cap(self):
        done, out, runs = self.capture()
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(done.stdout.count("notify --report capture"), 2)
        self.assertEqual(len(runs), 3, "33 views at 14 a run (240 s + 45 s a view under 900 s)")
        viewed = []
        for n, run in enumerate(runs):
            views = [line.split()[1].split(":")[0] for line in run.splitlines() if line.startswith("#view ")]
            shown = [v for v in views if v != "warmup"]
            self.assertLessEqual(len(shown), 14, run)
            self.assertEqual(views[0], "warmup", f"run {n + 1} starts with its own warm-up view")
            self.assertIn("#hour 12.5", run.split("#view")[0], f"run {n + 1} replays the hour set before it")
            self.assertIn("#hide figure,particles,boats", run.split("#view")[0], f"run {n + 1} replays the layers left out")
            viewed += shown
        self.assertEqual(viewed, self.names, "every view once, in order")
        self.assertIn("#hud show", runs[2].split("#view")[0], "the last run replays the HUD set-up seen in the second")
        self.assertEqual(len(list(out.glob("*.png"))), 33)
        self.assertEqual(sorted(p.name for p in (out / "run").glob("godot.*.log")), ["godot.1.log", "godot.2.log", "godot.3.log"])

    def test_an_uncapped_capture_is_one_run(self):
        done, _out, runs = self.capture(GODOT_SLOT_UNCAPPED="1")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(len(runs), 1)

    def test_a_refused_set_up_line_fails_the_run_before_its_views(self):
        lines = self.views.read_text().splitlines()
        lines.insert(1, "@hide figurez")
        self.views.write_text("\n".join(lines) + "\n")
        done, out, runs = self.capture(STUB_REFUSE="#hide figurez")
        self.assertEqual(done.returncode, 6)
        self.assertEqual(len(runs), 1, "no later split run starts after a failed run")
        self.assertIn("#hide figurez", runs[0])
        self.assertIn("#view ", runs[0])
        self.assertEqual(list(out.glob("*.png")), [])
        self.assertIn("refused set-up line #hide figurez", (out / "run" / "godot.1.log").read_text())
        self.assertIn("Capture ended with rc=6, 0 of 34 pictures", done.stdout)

    def test_a_failed_split_run_still_runs_the_later_ones(self):
        done, out, runs = self.capture(STUB_FAIL_RUN="1", STUB_FAIL_CODE="9")
        self.assertEqual(done.returncode, 9)
        self.assertEqual(len(runs), 3)
        self.assertEqual(len(list(out.glob("*.png"))), 19)
        self.assertIn("Capture ended with rc=9, 19 of 34 pictures", done.stdout)

    def test_a_refused_set_up_line_after_the_first_view_is_tolerated_when_replayed(self):
        lines = self.views.read_text().splitlines()
        lines.insert(3, "@hide figurez")
        self.views.write_text("\n".join(lines) + "\n")
        done, out, runs = self.capture(STUB_REFUSE="#hide figurez")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(len(runs), 3)
        self.assertEqual(len(list(out.glob("*.png"))), 33)
        self.assertLess(runs[0].index("#view"), runs[0].index("#hide figurez"))
        self.assertIn("## replayed set-up lines", runs[1])
        self.assertLess(runs[1].index("## replayed set-up lines"), runs[1].index("#hide figurez"))
        self.assertLess(runs[1].index("#hide figurez"), runs[1].index("#view"))


if __name__ == "__main__":
    unittest.main()
