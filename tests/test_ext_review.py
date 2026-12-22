"""Tests for tools/ext_review.py and external reviewer support in tools/ticket_review.py."""
# guards: tools/ext_review.py tools/ticket_review.py
import contextlib
import io
import json
import os
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT / "tools"))

import ext_review
import land_stages
import task_index
import ticket_review
from tests.test_accept import write_record


class ExtReviewTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.enterContext(mock.patch.dict(os.environ, {"MUME_STORAGE": folder.name, "INDEMMA_SESSION_ID": "worker"}))
        self.enterContext(mock.patch("status_store.session", side_effect=lambda: {"session": os.environ["INDEMMA_SESSION_ID"]}))
        self.enterContext(mock.patch.object(ext_review.records, "fresh", return_value=None))
        self.enterContext(mock.patch.object(ext_review.records, "write", side_effect=lambda *a, **k: contextlib.nullcontext()))
        (self.root / "tests").mkdir()
        (self.root / "tests/test_step.py").write_text("")
        self.topic = self.root / "docs" / "plan" / "test.md"
        self.topic.parent.mkdir(parents=True)
        self.topic.write_text("## Topic acceptance\n\n- Steps exchange pieces cleanly.\n", encoding="utf-8")

    def get(self, ident="FIX.1"):
        return next(r for r in task_index.load(self.root) if r["id"] == ident)

    def make_ticket(self, checks, ident="FIX.1", extra="", prove=True, land=True):
        write_record(
            self.root,
            ident,
            "fix",
            body=(
                f"## Goal and scope\n\n{extra}\n\n"
                "## Acceptance\n\n- The edited step runs once.\n\n"
                "## Validation\n\ntest_step.py\n"
            ),
        )
        row = self.get(ident)
        for key, value in {
            "verification": checks,
            "topic_plan": self.topic.relative_to(self.root).as_posix(),
            "fast_check": "run unit test",
            "deep_check": "run full gate",
        }.items():
            task_index.set_field(self.root, row, key, value)
        if land:
            task_index.set_stage(self.root, self.get(ident), "gate")
            land_stages.stage_one(self.root, self.get(ident), "abcdef123456", "2026-12-19", "shots", "legacy")
            if prove and "test" in checks:
                task_index.close_proven(self.root, self.get(ident), "abcdef123456 2026-12-19 test_step.py")
        return self.get(ident)

    def test_github_url_normalization_and_branch_pinning(self):
        self.assertEqual(ext_review.normalize_github_url("git@github.com:lachupe/indemma.git"), "https://github.com/lachupe/indemma")
        self.assertEqual(ext_review.normalize_github_url("ssh://git@github.com/lachupe/indemma.git"), "https://github.com/lachupe/indemma")
        self.assertEqual(ext_review.normalize_github_url("https://github.com/lachupe/indemma.git"), "https://github.com/lachupe/indemma")
        self.assertEqual(ext_review.normalize_github_url("https://example.com/lachupe/indemma.git"), "")
        self.assertEqual(
            ext_review.github_blob_url("https://github.com/lachupe/indemma", "code123", "led456", "docs/tasks/backlog/fixes/FIX.1.md"),
            "https://github.com/lachupe/indemma/blob/led456/docs/tasks/backlog/fixes/FIX.1.md",
        )
        self.assertEqual(
            ext_review.github_blob_url("https://github.com/lachupe/indemma", "code123", "led456", "docs/adr/INDEX.md"),
            "https://github.com/lachupe/indemma/blob/led456/docs/adr/INDEX.md",
        )
        self.assertEqual(
            ext_review.github_blob_url("https://github.com/lachupe/indemma", "code123", "led456", "tools/ext_review.py"),
            "https://github.com/lachupe/indemma/blob/code123/tools/ext_review.py",
        )

    def test_pack_ticket_formal_and_unready_behavior(self):
        self.make_ticket({"test": "check step"}, ident="FIX.1", prove=True)
        self.make_ticket({"test": "check step"}, ident="FIX.2", prove=False, land=False)
        with mock.patch.object(ext_review, "origin_github_url", return_value="https://github.com/lachupe/indemma"), \
                mock.patch.object(ext_review, "ref_shas", return_value=("mainsha123456", "ledsha654321")), \
                mock.patch.object(ext_review, "sha_on_origin", return_value=True), \
                mock.patch.object(ext_review, "commit_diff_info", return_value=("stat line", "diff --git a/x b/x\n+ok\n", ["tools/x.py"])), \
                mock.patch.object(ext_review, "covering_tests", return_value=["test_x.py"]):
            with mock.patch("sys.stdout", new_callable=io.StringIO):
                rc = ext_review.main(["pack", "ticket", "FIX.1"], root=self.root)
            self.assertEqual(rc, 0)
            runs = list((self.root / "reports" / "ext-review").iterdir())
            self.assertEqual(len(runs), 1)
            run_dir = runs[0]
            bundle = (run_dir / "bundle.md").read_text(encoding="utf-8")
            manifest = json.loads((run_dir / "manifest.json").read_text(encoding="utf-8"))
            self.assertFalse((self.root / "docs" / "ext-review").exists())
            self.assertEqual(manifest["mode"], "ticket")
            self.assertIn(f"INDEMMA-REVIEW-BEGIN:{manifest['run_id']}", bundle)
            self.assertIn(f"INDEMMA-REVIEW-END:{manifest['run_id']}", bundle)
            self.assertIn("/blob/ledsha654321/docs/tasks/backlog/fixes/FIX.1.md", bundle)
            self.assertIn("/blob/abcdef123456/tools/x.py", bundle)
            self.assertIn(manifest["prepared"]["FIX.1"]["scope"], bundle)

            stderr = io.StringIO()
            with mock.patch("sys.stderr", stderr):
                rc_bad = ext_review.main(["pack", "ticket", "FIX.2"], root=self.root)
            self.assertEqual(rc_bad, 1)
            self.assertIn("--advisory", stderr.getvalue())

            with mock.patch("sys.stdout", new_callable=io.StringIO):
                rc_adv = ext_review.main(["pack", "ticket", "FIX.2", "--advisory"], root=self.root)
            self.assertEqual(rc_adv, 0)
            self.assertEqual(len(list((self.root / "reports" / "ext-review").iterdir())), 2)

    def test_pack_diff_on_temp_git_repo_and_truncation(self):
        repo = self.root / "repo"
        repo.mkdir()
        env = {
            **os.environ,
            "GIT_AUTHOR_NAME": "Test",
            "GIT_AUTHOR_EMAIL": "test@example.com",
            "GIT_COMMITTER_NAME": "Test",
            "GIT_COMMITTER_EMAIL": "test@example.com",
        }
        subprocess.run(["git", "init", "-q"], cwd=repo, check=True, env=env)
        target = repo / "sample.py"
        target.write_text("value = 1\n", encoding="utf-8")
        subprocess.run(["git", "add", "sample.py"], cwd=repo, check=True, env=env)
        subprocess.run(["git", "commit", "-q", "-m", "initial"], cwd=repo, check=True, env=env)
        base = subprocess.run(["git", "rev-parse", "HEAD"], cwd=repo, capture_output=True, text=True, check=True).stdout.strip()
        target.write_text("".join(f"line_{i} = {i}\n" for i in range(150)), encoding="utf-8")
        subprocess.run(["git", "add", "sample.py"], cwd=repo, check=True, env=env)
        subprocess.run(["git", "commit", "-q", "-m", "second change"], cwd=repo, check=True, env=env)

        out = self.root / "out"
        with mock.patch("sys.stdout", new_callable=io.StringIO):
            rc = ext_review.main(["pack", "diff", base, "HEAD", "--out", str(out), "--max-diff-kb", "1"], root=repo)
        self.assertEqual(rc, 0)
        bundle = next(out.glob("*/bundle.md")).read_text(encoding="utf-8")
        self.assertIn("second change", bundle)
        self.assertIn("sample.py", bundle)
        self.assertIn("diff --git a/sample.py b/sample.py", bundle)
        self.assertIn("[TRUNCATED at 1 KB", bundle)
        self.assertIn("local-only", bundle)

    def test_pack_logs_explicit_and_last_failure(self):
        tmp_dir = self.root / "tmp"
        tmp_dir.mkdir()
        old_fail = tmp_dir / "old.log"
        old_fail.write_text("FAILED old check\n", encoding="utf-8")
        os.utime(old_fail, (time.time() - 120, time.time() - 120))
        new_fail = tmp_dir / "new.log"
        new_fail.write_text("ok line\nTraceback (most recent call last):\nAssertionError: boom\n", encoding="utf-8")
        os.utime(new_fail, (time.time() - 10, time.time() - 10))
        newer_ok = tmp_dir / "clean.log"
        newer_ok.write_text("everything green\n", encoding="utf-8")

        out = self.root / "out"
        with mock.patch("sys.stdout", new_callable=io.StringIO):
            rc = ext_review.main(["pack", "logs", "--last-failure", "--out", str(out)], root=self.root)
        self.assertEqual(rc, 0)
        bundle = next(out.glob("*/bundle.md")).read_text(encoding="utf-8")
        self.assertIn("new.log", bundle)
        self.assertIn("AssertionError: boom", bundle)
        self.assertNotIn("clean.log", bundle)

        explicit_out = self.root / "out2"
        with mock.patch("sys.stdout", new_callable=io.StringIO):
            rc2 = ext_review.main(["pack", "logs", str(newer_ok), "--out", str(explicit_out)], root=self.root)
        self.assertEqual(rc2, 0)
        bundle2 = next(explicit_out.glob("*/bundle.md")).read_text(encoding="utf-8")
        self.assertIn("everything green", bundle2)

    def test_pack_adr_audit_selects_matching_adrs(self):
        (self.root / "AGENTS.md").write_text("# Agents\nKeep rules tight.\n", encoding="utf-8")
        adr_dir = self.root / "docs" / "adr"
        adr_dir.mkdir(parents=True)
        (adr_dir / "INDEX.md").write_text(
            "- [0001 — Review rule](0001-review.md) · accepted · process, review\n"
            "- [0002 — Water rule](0002-water.md) · accepted · bake, water\n",
            encoding="utf-8",
        )
        (adr_dir / "0001-review.md").write_text("# 0001 — Review rule\nAlways review.\n", encoding="utf-8")
        (adr_dir / "0002-water.md").write_text("# 0002 — Water rule\nWater first.\n", encoding="utf-8")
        with mock.patch.object(ext_review, "origin_github_url", return_value="https://github.com/lachupe/indemma"), \
                mock.patch.object(ext_review, "ref_shas", return_value=("code1", "led1")), \
                mock.patch("sys.stdout", new_callable=io.StringIO):
            rc = ext_review.main(["pack", "adr-audit", "review"], root=self.root)
        self.assertEqual(rc, 0)
        bundle = next((self.root / "reports" / "ext-review").glob("*/bundle.md")).read_text(encoding="utf-8")
        self.assertIn("Keep rules tight.", bundle)
        self.assertIn("Always review.", bundle)
        self.assertNotIn("Water first.", bundle)
        self.assertIn("/blob/led1/docs/adr/0001-review.md", bundle)

    def test_refuse_docs_and_mismatched_review_before_writing(self):
        source = self.root / "review.md"
        link = self.root / "linked"
        link.symlink_to(self.root / "docs", target_is_directory=True)
        for run in ("wrong", "right"):
            payload = {"run_id": run, "summary": "ok", "findings": []}
            source.write_text(f"<!-- INDEMMA-REVIEW-BEGIN:right -->\n{json.dumps(payload)}\n<!-- INDEMMA-REVIEW-END:right -->")
            commands = [["ingest", str(source)]] if run == "wrong" else [
                ["pack", "logs", str(source), "--out", str(link)],
                ["ingest", str(source), "--out", str(self.root / "docs")],
            ]
            for args in commands:
                with self.subTest(args=args), mock.patch("sys.stderr", new_callable=io.StringIO) as errors:
                    self.assertEqual(ext_review.main(args, root=self.root), 1)
                    self.assertIn("run_id" if run == "wrong" else "docs", errors.getvalue())
        self.assertFalse((ext_review.default_out_dir() / "right").exists())
        self.assertEqual(list(link.iterdir()), [link / "plan"])

    def test_ingest_checks_manifest_and_output_links_before_saving(self):
        source = self.root / "review.md"
        source.write_text('<!-- INDEMMA-REVIEW-BEGIN:abc -->\n{"summary":"ok","findings":[]}\n<!-- INDEMMA-REVIEW-END:abc -->')
        directory = ext_review.default_out_dir() / "abc"
        directory.mkdir(parents=True)
        manifest = directory / "manifest.json"
        manifest.write_text('{"run_id":"different"}')
        with mock.patch("sys.stderr", new_callable=io.StringIO) as errors:
            self.assertEqual(ext_review.main(["ingest", str(source)], root=self.root), 1)
            self.assertIn("manifest run_id", errors.getvalue())
        self.assertFalse((directory / "ingested.md").exists())
        manifest.write_text('{"run_id":"abc"}')
        (directory / "result.json").symlink_to(self.topic)
        original = self.topic.read_bytes()
        with mock.patch("sys.stderr", new_callable=io.StringIO):
            self.assertEqual(ext_review.main(["ingest", str(source)], root=self.root), 1)
        self.assertEqual(self.topic.read_bytes(), original)
        self.assertFalse((directory / "ingested.md").exists())

    def test_ingest_autodiscovery_formats_and_errors(self):
        downloads = self.root / "dl"
        downloads.mkdir()
        (downloads / "unrelated.md").write_text("just notes\n", encoding="utf-8")
        old_marked = downloads / "old.md"
        old_marked.write_text(
            "<!-- INDEMMA-REVIEW-BEGIN:run-old -->\n"
            '{"summary":"old","verdict":"comment","findings":[]}\n'
            "<!-- INDEMMA-REVIEW-END:run-old -->\n",
            encoding="utf-8",
        )
        os.utime(old_marked, (time.time() - 60, time.time() - 60))
        new_marked = downloads / "new.md"
        new_marked.write_bytes(
            (
                "Notes\r\n<!-- INDEMMA-REVIEW-BEGIN:run-new -->\r\n"
                '{"summary":"fresh finding","verdict":"comment","findings":[{"severity":"low","location":"a.py:1","issue":"minor"}]}\r\n'
                "<!-- INDEMMA-REVIEW-END:run-new -->\r\n"
            ).encode("utf-8")
        )
        stdout = io.StringIO()
        with mock.patch("sys.stdout", stdout):
            rc = ext_review.main(["ingest", "--from", str(downloads)], root=self.root)
        self.assertEqual(rc, 0)
        self.assertIn("run-new", stdout.getvalue())
        self.assertIn("fresh finding", stdout.getvalue())

        stderr = io.StringIO()
        with mock.patch("sys.stderr", stderr):
            rc_apply = ext_review.main(["ingest", str(new_marked), "--apply"], root=self.root)
        self.assertEqual(rc_apply, 1)
        self.assertIn("formal ticket", stderr.getvalue())

        with self.assertRaisesRegex(ValueError, "missing closing marker"):
            ext_review.extract_marked_payload("<!-- INDEMMA-REVIEW-BEGIN:abc -->\n{}\n")
        with self.assertRaisesRegex(ValueError, "no INDEMMA-REVIEW-BEGIN"):
            ext_review.extract_marked_payload("<!-- INDEMMA-REVIEW-BEGIN:abc -->\n{}\n<!-- INDEMMA-REVIEW-END:abc -->", expected_run="xyz")

    def test_ingest_formal_preview_apply_and_fail_reopen(self):
        self.make_ticket({"test": "check step"}, ident="FIX.1", prove=True)
        with mock.patch("sys.stdout", new_callable=io.StringIO):
            ext_review.main(["pack", "ticket", "FIX.1"], root=self.root)
        run_dir = next((self.root / "reports" / "ext-review").iterdir())
        manifest = json.loads((run_dir / "manifest.json").read_text(encoding="utf-8"))
        run_id = manifest["run_id"]
        payload = json.loads(json.dumps(manifest["prepared"]))
        for check in payload["FIX.1"]["checks"].values():
            check["verdict"] = "pass"
            check["evidence"] = "verified in bundled diff"

        review_file = self.root / "review.md"
        review_file.write_text(
            f"Summary\n<!-- INDEMMA-REVIEW-BEGIN:{run_id} -->\n```json\n"
            f"{json.dumps(payload)}\n```\n<!-- INDEMMA-REVIEW-END:{run_id} -->\n",
            encoding="utf-8",
        )
        altered = json.loads(json.dumps(payload))
        altered["FIX.1"]["checks"]["ticket-1"]["criterion"] = "changed"
        altered_file = self.root / "altered.md"
        altered_file.write_text(
            f"<!-- INDEMMA-REVIEW-BEGIN:{run_id} -->\n{json.dumps(altered)}\n<!-- INDEMMA-REVIEW-END:{run_id} -->\n",
            encoding="utf-8",
        )
        with mock.patch("sys.stderr", new_callable=io.StringIO):
            self.assertEqual(ext_review.main(["ingest", str(altered_file)], root=self.root), 1)

        empty_ev = json.loads(json.dumps(payload))
        empty_ev["FIX.1"]["checks"]["ticket-1"]["evidence"] = "   "
        empty_file = self.root / "empty.md"
        empty_file.write_text(
            f"<!-- INDEMMA-REVIEW-BEGIN:{run_id} -->\n{json.dumps(empty_ev)}\n<!-- INDEMMA-REVIEW-END:{run_id} -->\n",
            encoding="utf-8",
        )
        with mock.patch("sys.stderr", new_callable=io.StringIO):
            self.assertEqual(ext_review.main(["ingest", str(empty_file)], root=self.root), 1)

        preview_out = io.StringIO()
        with mock.patch("sys.stdout", preview_out):
            self.assertEqual(ext_review.main(["ingest", str(review_file)], root=self.root), 0)
        self.assertIn("Not applied yet", preview_out.getvalue())
        self.assertEqual(self.get("FIX.1")["status"], "needs-verification")

        with mock.patch("sys.stdout", new_callable=io.StringIO), mock.patch("sys.stderr", new_callable=io.StringIO):
            self.assertEqual(ext_review.main(["ingest", str(review_file), "--apply"], root=self.root), 1)
        self.assertEqual(self.get()["status"], "needs-verification")
        os.environ["INDEMMA_SESSION_ID"] = "independent"
        apply_out = io.StringIO()
        with mock.patch("sys.stdout", apply_out):
            self.assertEqual(
                ext_review.main(["ingest", str(review_file), "--apply", "--model=chatgpt-instant", "--reviewer=external:chatgpt-instant"], root=self.root),
                0,
            )
        self.assertEqual(self.get("FIX.1")["status"], "done")
        self.assertEqual(self.get("FIX.1")["review"]["reviewer"], "external:chatgpt-instant")

        with mock.patch.dict(os.environ, {"INDEMMA_SESSION_ID": "worker"}):
            self.make_ticket({"judgement": "feel"}, ident="FIX.2")
        with mock.patch("sys.stdout", new_callable=io.StringIO):
            ext_review.main(["pack", "ticket", "FIX.2"], root=self.root)
        run_dir2 = max((self.root / "reports" / "ext-review").iterdir(), key=lambda p: p.name if p != run_dir else "")
        manifest2 = json.loads((run_dir2 / "manifest.json").read_text(encoding="utf-8"))
        run_id2 = manifest2["run_id"]
        payload2 = json.loads(json.dumps(manifest2["prepared"]))
        for check in payload2["FIX.2"]["checks"].values():
            check["verdict"] = "pass"
            check["evidence"] = "ok"
        payload2["FIX.2"]["checks"]["regression"]["verdict"] = "fail"
        payload2["FIX.2"]["checks"]["regression"]["evidence"] = "breaks caller"
        fail_file = self.root / "fail.md"
        fail_file.write_text(
            f"<!-- INDEMMA-REVIEW-BEGIN:{run_id2} -->\n{json.dumps(payload2)}\n<!-- INDEMMA-REVIEW-END:{run_id2} -->\n",
            encoding="utf-8",
        )
        with mock.patch("sys.stdout", new_callable=io.StringIO):
            self.assertEqual(ext_review.main(["ingest", str(fail_file), "--apply"], root=self.root), 0)
        self.assertEqual(self.get("FIX.2")["status"], "open")
        self.assertNotIn("stage", self.get("FIX.2"))

    def test_propose_selects_non_visual_and_asks_non_blocking(self):
        self.make_ticket({"test": "check step"}, ident="FIX.1", prove=True)
        self.make_ticket({"visual": "door fits"}, ident="FIX.2", extra="Capture rooms: 123")
        stdout = io.StringIO()
        fake_done = subprocess.CompletedProcess([], 0, stdout="asked user 123", stderr="")
        with mock.patch("sys.stdout", stdout), mock.patch.object(ext_review.subprocess, "run", return_value=fake_done) as run_mock:
            rc = ext_review.main(["propose", "--ask", "--limit=5"], root=self.root)
        self.assertEqual(rc, 0)
        text = stdout.getvalue()
        self.assertIn("FIX.1", text)
        self.assertNotIn("FIX.2", text)
        self.assertEqual(self.get("FIX.1")["stage"], "live")
        self.assertNotIn("blocked_on", self.get("FIX.1"))
        args = run_mock.call_args.args[0]
        self.assertIn("ask", args)
        self.assertIn("--to=user", args)


if __name__ == "__main__":
    unittest.main()
