"""tools/machine.sh and store_paths.machine(): the one per-machine settings file (docs/setup.md, "Machine settings")."""
import os
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
from bake.shared import paths as store_paths  # noqa: E402


MACHINE_KEYS = tuple(re.search(r"for machine_key in (GODOT_SLOTS [A-Z_ ]+); do",
                                (ROOT / "tools/machine.sh").read_text()).group(1).split())


class MachineSettings(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="machine-test-"))
        self.conf = self.tmp / "machine.conf"
        # Every machine key the caller exported would beat this test's file (the verifier exports STAGGER): none is
        # inherited. The keys are machine.sh's own list, the one `--show` prints, so a new key cannot leak either.
        self.env = {k: v for k, v in os.environ.items() if k not in MACHINE_KEYS + ("TMPDIR",)}
        self.env["MUME_MACHINE_CONF"] = str(self.conf)

    def sh(self, snippet, **extra):
        env = {**self.env, **extra}
        return subprocess.run(["bash", "-c", f'source "{ROOT}/tools/machine.sh"; {snippet}'], env=env,
                              capture_output=True, text=True, check=True).stdout.strip()

    def test_defaults_without_a_file(self):
        self.assertEqual(self.sh('echo "$NICE|$GATE_JOBS|$BAKE_WORKERS"'), "0||")
        self.assertTrue(self.sh('echo "$SCRATCH"').endswith("/storage/tmp"))
        self.assertNotEqual(self.sh('echo "$TMPDIR"'), "/tmp")

    def test_file_values_and_environment_wins(self):
        scratch = self.tmp / "scratch"
        self.conf.write_text(f"# a comment\nNICE=10\nGATE_JOBS = 4\nSCRATCH={scratch}\nBAKE_WORKERS=\"3\"\nGODOT_SLOTS=7\nSTAGGER=5\n")
        self.assertEqual(self.sh('echo "$NICE|$GATE_JOBS|$BAKE_WORKERS|$TMPDIR|$(machine_slots)|$(machine_stagger)"'),
                         f"10|4|3|{scratch}|7|5")
        self.assertEqual(self.sh('echo "$NICE|$GATE_JOBS"', NICE="19", GATE_JOBS="2"), "19|2")
        self.assertTrue(scratch.is_dir())

    def test_python_reader_agrees(self):
        self.conf.write_text("NICE=12\nBAKE_WORKERS=6\n")
        old = dict(os.environ)
        try:
            for key in ("GATE_JOBS", "NICE", "SCRATCH", "BAKE_WORKERS"): os.environ.pop(key, None)
            os.environ.update(self.env)
            self.assertEqual(store_paths.machine("NICE"), "12")
            self.assertEqual(store_paths.nice(), "12")
            self.assertEqual(store_paths.machine("BAKE_WORKERS", ""), "6")
            self.assertEqual(store_paths.machine("GATE_JOBS", "x"), "x")
        finally:
            os.environ.clear()
            os.environ.update(old)

    def test_show_names_the_source(self):
        self.conf.write_text("GODOT_SLOTS=9\n")
        out = subprocess.run([str(ROOT / "tools/machine.sh"), "--show"], env=self.env, capture_output=True, text=True).stdout
        self.assertRegex(out, r"GODOT_SLOTS +9 ")
        self.assertIn(str(self.conf), out)


    def test_verify_timeout_is_a_machine_key_with_one_owner(self):
        self.assertEqual(self.sh("machine_resolve VERIFY_TIMEOUT; echo $machine_value"), "600")
        self.conf.write_text("VERIFY_TIMEOUT=1500\n")
        self.assertEqual(self.sh("machine_resolve VERIFY_TIMEOUT; echo $machine_value"), "1500")
        self.assertEqual(self.sh("machine_resolve VERIFY_TIMEOUT; echo $machine_value", VERIFY_TIMEOUT="90"), "90")
        out = subprocess.run([str(ROOT / "tools/machine.sh"), "--show"], env=self.env, capture_output=True, text=True).stdout
        self.assertRegex(out, r"VERIFY_TIMEOUT +1500 ")

    def test_no_tool_defaults_the_verify_timeout_itself(self):
        """The capture's time limit is decided by machine.sh alone; a tool may pass one it was given, never a default."""
        pattern = re.compile(r"\$\{VERIFY_TIMEOUT:-|VERIFY_TIMEOUT[\"']\)\s+or\b|TIMEOUT = int\(os\.environ")
        offenders = [str(path.relative_to(ROOT)) for path in (ROOT / "tools").rglob("*")
                     if path.suffix in (".py", ".sh") and path.is_file() and path.name != "machine.sh"
                     and "lib" not in path.parts and pattern.search(path.read_text(errors="replace"))]
        self.assertEqual(offenders, [])

    def test_test_host_is_one_helper(self):
        """orga review 9: the test machine's ssh name comes from TEST_HOST (environment, else the file), one fallback."""
        self.conf.write_text("TEST_HOST=boxa\n")
        self.assertEqual(self.sh("test_host"), "boxa")
        self.assertEqual(self.sh("test_host", TEST_HOST="boxb"), "boxb")
        out = subprocess.run([str(ROOT / "tools/machine.sh"), "--test-host"], env=self.env, capture_output=True, text=True)
        self.assertEqual(out.stdout.strip(), "boxa")
        out = subprocess.run([sys.executable, "-c", "import machine_host; print(machine_host.test_host())"],
                             cwd=ROOT / "tools", env=self.env, capture_output=True, text=True)
        self.assertEqual(out.stdout.strip(), "boxa")

    def test_no_tool_names_the_test_host_itself(self):
        """A tool that reaches the test machine takes test_host (tools/lib/machine.sh, tools/machine_host.py); a host
        written into a script or its default is the old way, forbidden across tools/ and bake/ (ratchet 0)."""
        pattern = re.compile(r"""["']ssh[ "',]+arch\b""")
        offenders = [str(path.relative_to(ROOT)) for folder in ("tools", "bake") for path in (ROOT / folder).rglob("*")
                     if path.suffix in (".py", ".sh") and path.is_file() and pattern.search(path.read_text(errors="replace"))]
        self.assertEqual(offenders, [])

    def test_landing_commands_refuse_a_non_integrator(self):
        """orga review 1: ROLE is enforced, not only documented: land.sh and land_package.sh exit 5 before any git step
        unless this machine's ROLE is integrator (a dry run still answers)."""
        self.conf.write_text("ROLE=worker\n")
        out = subprocess.run(["bash", "-c", f'source "{ROOT}/tools/lib/machine.sh"; require_integrator land.sh; echo went-on'],
                             env=self.env, capture_output=True, text=True)
        self.assertEqual(out.returncode, 5)
        self.assertNotIn("went-on", out.stdout)
        self.assertIn("ROLE", out.stderr)
        self.assertEqual(self.sh("require_integrator x; echo ok", ROLE="integrator"), "ok")
        self.conf.write_text("ROLE=integrator\n")
        self.assertEqual(self.sh("require_integrator x; echo ok"), "ok")
        for args in (["--session=t", "--gate"], ["pkg", "some/branch"]):
            tool = "land.sh" if args[0].startswith("--") else "land_package.sh"
            done = subprocess.run(["bash", str(ROOT / "tools" / tool), *args], env={**self.env, "ROLE": "worker"},
                                  cwd=self.tmp, capture_output=True, text=True, timeout=60)
            self.assertEqual(done.returncode, 5, tool + done.stdout + done.stderr)
            self.assertIn("not integrator", done.stderr, tool)

if __name__ == "__main__":
    unittest.main()
