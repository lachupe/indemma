import json
import os
import re
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GIT_ENV = {
    "GIT_AUTHOR_NAME": "t",
    "GIT_AUTHOR_EMAIL": "t@t",
    "GIT_COMMITTER_NAME": "t",
    "GIT_COMMITTER_EMAIL": "t@t",
}


def git(cwd, *args):
    return subprocess.run(
        ["git", *args],
        cwd=cwd,
        capture_output=True,
        text=True,
        check=True,
        env={**os.environ, **GIT_ENV},
    )


def extract_full_log_path(stderr):
    match = re.search(r"full log: ([^)]+)\)", stderr)
    return Path(match.group(1)) if match else None


class SyncCheckoutStoreFailureTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.tmpdir = Path(self.tmp.name, "tmp")
        self.tmpdir.mkdir()
        self.repo = Path(self.tmp.name, "repo")
        (self.repo / "tools").mkdir(parents=True)
        (self.repo / "data").mkdir(parents=True)
        git(self.repo, "init", "-q", "-b", "main")
        shutil.copy2(ROOT / "tools/sync_checkout.sh", self.repo / "tools/sync_checkout.sh")
        (self.repo / "tools/sync_checkout.sh").chmod(0o755)
        (self.repo / "data/store.json").write_text('{"packs": {"world": {}}}\n', encoding="utf-8")
        git(self.repo, "add", "-A")
        git(self.repo, "commit", "-qm", "base")

    def run_sync(self, *args, extra_env=None):
        env = {**os.environ, **GIT_ENV, "TMPDIR": str(self.tmpdir)}
        if extra_env:
            env.update(extra_env)
        return subprocess.run(
            ["bash", "tools/sync_checkout.sh", *args],
            cwd=self.repo,
            capture_output=True,
            text=True,
            env=env,
        )

    def write_stub_store(self, body):
        path = self.repo / "tools/store.sh"
        path.write_text("#!/usr/bin/env bash\n" + body, encoding="utf-8")
        path.chmod(0o755)

    def test_failed_pull_prints_all_store_check_reasons_and_keeps_full_log(self):
        report = {
            "ok": False,
            "counts": {},
            "missing": [
                {
                    "where": "placed",
                    "store": "placed",
                    "path": "maps/ (sha256 deadbeef1234)",
                    "file": "adra.xml",
                    "why": "neither data/map nor a map of data/store.json has this sha256",
                },
                {
                    "where": "pack",
                    "store": "props",
                    "path": "bench.glb",
                    "file": "assets/props/bench.glb",
                },
            ],
            "differing": [
                {
                    "where": "pack",
                    "store": "sounds",
                    "path": "sheep.wav",
                    "file": "assets/sounds/sheep.wav",
                    "why": "sha256 differs",
                }
            ],
            "dropped": ["assets/props/obsolete.glb"],
            "extra": {"pack sounds": [f"assets/sounds/sheep_{i}.wav.import" for i in range(15)]},
            "notes": [
                "a release checkout: its packs hold the release set (data/release/)",
                "kept set 20261216-before-pull: 3 files as they were before a pull",
                "world.json names the grid sha256 aaaa1111bbbb, the world pack packs/world-12345678 holds cccc2222dddd",
            ],
        }
        report_file = Path(self.tmp.name, "report.json")
        report_file.write_text(json.dumps(report), encoding="utf-8")
        pull_lines = [
            "checkout: a release checkout",
            "missing:",
            "  [placed] maps/ (sha256 deadbeef1234)  (neither data/map nor a map of data/store.json has this sha256)",
            "extra:",
            *[f"  assets/sounds/sheep_{i}.wav.import" for i in range(20)],
            "NOT OK: files are missing, differ or were dropped by the current packs.",
        ]
        pull_file = Path(self.tmp.name, "pull.txt")
        pull_file.write_text("\n".join(pull_lines) + "\n", encoding="utf-8")
        self.write_stub_store(
            f'if [[ "$1" == check && "${{2:-}}" == --json ]]; then cat "{report_file}"; exit 1; fi\n'
            f'if [[ "$1" == check ]]; then exit 1; fi\n'
            f'if [[ "$1" == pull ]]; then cat "{pull_file}"; exit 1; fi\n'
            "exit 0\n"
        )

        done = self.run_sync("--no-import")
        self.assertEqual(done.returncode, 1)
        self.assertIn("NOT FINISHED", done.stderr)
        self.assertIn("neither data/map nor a map of data/store.json has this sha256", done.stderr)
        self.assertIn("maps/ (sha256 deadbeef1234)", done.stderr)
        self.assertIn("missing [pack props] (1): bench.glb", done.stderr)
        self.assertIn("differing [pack sounds] (1): sheep.wav (sha256 differs)", done.stderr)
        self.assertIn("dropped (1): assets/props/obsolete.glb", done.stderr)
        self.assertIn("world.json names the grid sha256 aaaa1111bbbb", done.stderr)
        self.assertNotIn("a release checkout:", done.stderr)
        self.assertNotIn("kept set 20261216-before-pull", done.stderr)

        log_path = extract_full_log_path(done.stderr)
        self.assertIsNotNone(log_path, done.stderr)
        self.assertTrue(log_path.is_file(), f"expected preserved log at {log_path}")
        log_text = log_path.read_text(encoding="utf-8")
        self.assertIn("maps/ (sha256 deadbeef1234)", log_text)
        self.assertIn("assets/sounds/sheep_19.wav.import", log_text)

    def test_failed_pull_on_real_store_world_seed_mismatch(self):
        store_repo = Path(self.tmp.name, "indemma-store")
        store_repo.mkdir()
        git(store_repo, "init", "-q", "-b", "main")
        (store_repo / "README.md").write_text("store\n", encoding="utf-8")
        git(store_repo, "add", "README.md")
        git(store_repo, "commit", "-qm", "init store")

        (self.repo / "data/world").mkdir(parents=True, exist_ok=True)
        (self.repo / "data/world/world.json").write_text(
            json.dumps({"map": {"sha256": "0" * 64, "file": "old-seed.xml"}}) + "\n",
            encoding="utf-8",
        )
        (self.repo / "data/store.json").write_text(
            json.dumps({"store": "local", "commit": "abc", "files": {}, "packs": {}}) + "\n",
            encoding="utf-8",
        )
        sounds_dir = self.repo / "assets/sounds"
        sounds_dir.mkdir(parents=True, exist_ok=True)
        for i in range(15):
            (sounds_dir / f"sheep_{i:02d}.wav.import").write_text("remap\n", encoding="utf-8")

        runner = Path(self.tmp.name, "store_runner.py")
        runner.write_text(
            "import json, sys\n"
            f"sys.path.insert(0, {str(ROOT)!r})\n"
            f"sys.path.insert(0, {str(ROOT / 'tools')!r})\n"
            "import store_check\n"
            f"root = {str(self.repo)!r}\n"
            "args = sys.argv[1:]\n"
            "cmd = args[0] if args else 'check'\n"
            "if cmd == 'check':\n"
            "    rep = store_check.report(root=root)\n"
            "    print(json.dumps(rep, indent=1) if '--json' in args else store_check.show(rep))\n"
            "    sys.exit(0 if rep['ok'] else 1)\n"
            "if cmd == 'pull':\n"
            "    sys.exit(store_check.pull(root=root, fetch='--local' not in args))\n"
            "sys.exit(2)\n",
            encoding="utf-8",
        )
        self.write_stub_store(f'exec python3 "{runner}" "$@"\n')

        done = self.run_sync(
            "--local",
            "--no-import",
            extra_env={"MUME_STORE_REPO": str(store_repo)},
        )
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("NOT FINISHED", done.stderr)
        self.assertIn("neither data/map nor a map of data/store.json has this sha256", done.stderr)
        self.assertIn("0" * 64, done.stderr)

        log_path = extract_full_log_path(done.stderr)
        self.assertIsNotNone(log_path, done.stderr)
        self.assertTrue(log_path.is_file(), f"expected preserved log at {log_path}")
        log_text = log_path.read_text(encoding="utf-8")
        self.assertGreater(len(log_text.splitlines()), 8)
        self.assertIn("sheep_14.wav.import", log_text)
        self.assertIn("neither data/map nor a map of data/store.json has this sha256", log_text)

    def test_failed_pull_stop_error_printed_and_log_preserved(self):
        self.write_stub_store(
            'if [[ "$1" == check ]]; then exit 1; fi\n'
            'echo "tools/store.sh pull: the store checkout cannot fast-forward"\n'
            'for i in $(seq 1 12); do echo "detail line $i"; done\n'
            "exit 1\n"
        )
        done = self.run_sync("--no-import")
        self.assertEqual(done.returncode, 1)
        self.assertIn("tools/store.sh pull: the store checkout cannot fast-forward", done.stderr)
        log_path = extract_full_log_path(done.stderr)
        self.assertIsNotNone(log_path, done.stderr)
        self.assertTrue(log_path.is_file())
        self.assertIn("detail line 12", log_path.read_text(encoding="utf-8"))

    def test_failed_pull_handles_large_check_json_over_arg_limit(self):
        missing = [
            {
                "where": "placed",
                "store": "placed",
                "path": "maps/ (sha256 deadbeef1234)",
                "file": "adra.xml",
                "why": "neither data/map nor a map of data/store.json has this sha256",
            }
        ]
        for i in range(2000):
            missing.append(
                {
                    "where": "pack",
                    "store": "props",
                    "path": f"nested/folder/prop_{i:04d}_with_long_name.glb",
                    "file": f"assets/props/nested/folder/prop_{i:04d}_with_long_name.glb",
                }
            )
        payload = json.dumps({"ok": False, "counts": {}, "missing": missing, "differing": [], "dropped": [], "notes": []})
        self.assertGreater(len(payload.encode("utf-8")), 150 * 1024)
        report_file = Path(self.tmp.name, "large_report.json")
        report_file.write_text(payload, encoding="utf-8")
        self.write_stub_store(
            f'if [[ "$1" == check && "${{2:-}}" == --json ]]; then cat "{report_file}"; exit 1; fi\n'
            'if [[ "$1" == check ]]; then exit 1; fi\n'
            'for i in $(seq 1 15); do echo "pull line $i"; done\n'
            "exit 1\n"
        )

        done = self.run_sync("--no-import")
        self.assertEqual(done.returncode, 1)
        self.assertNotIn("Argument list too long", done.stderr)
        self.assertIn("neither data/map nor a map of data/store.json has this sha256", done.stderr)
        self.assertIn("missing [pack props] (2000):", done.stderr)
        log_path = extract_full_log_path(done.stderr)
        self.assertIsNotNone(log_path, done.stderr)
        self.assertTrue(log_path.is_file())

    def test_successful_pull_removes_temp_log(self):
        self.write_stub_store(
            'if [[ "$1" == check ]]; then exit 1; fi\n'
            'echo "pulled ok"\n'
            "exit 0\n"
        )
        done = self.run_sync("--no-import")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("store pull done", done.stdout)
        self.assertEqual(list(self.tmpdir.iterdir()), [])


if __name__ == "__main__":
    unittest.main()
