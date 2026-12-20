"""Tests for tools/chatgpt_review.py and clipboard/diff fixes in tools/ext_review.py."""
# guards: tools/chatgpt_review.py tools/ext_review.py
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

_repo = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(_repo))
sys.path.insert(0, str(_repo / "tools"))

import chatgpt_review
import ext_review
import land_stages
import task_index
import verification_routes as routes
from tests.test_accept import write_record


class ChatGptReviewTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.enterContext(mock.patch.dict(os.environ, {"MUME_STORAGE": folder.name, "INDEMMA_SESSION_ID": "worker"}))
        self.enterContext(mock.patch("status_store.session", side_effect=lambda: {"session": os.environ["INDEMMA_SESSION_ID"]}))
        self.enterContext(mock.patch.object(ext_review.records, "fresh", return_value=None))
        self.enterContext(mock.patch.object(ext_review.records, "write", side_effect=lambda *a, **k: contextlib.nullcontext()))
        self.topic = self.root / "docs" / "plan" / "test.md"
        self.topic.parent.mkdir(parents=True)
        self.topic.write_text("## Topic acceptance\n\n- Steps exchange pieces cleanly.\n", encoding="utf-8")

    def get(self, ident="FIX.1"):
        return next(r for r in task_index.load(self.root) if r["id"] == ident)

    def make_ticket(self, checks, ident="FIX.1"):
        write_record(
            self.root,
            ident,
            "fix",
            body="## Goal and scope\n\nFix step.\n\n## Acceptance\n\n- Runs once.\n\n## Validation\n\ntest_step.py\n",
        )
        row = self.get(ident)
        for key, value in {
            "verification": checks,
            "topic_plan": self.topic.relative_to(self.root).as_posix(),
            "fast_check": "run test",
            "deep_check": "run gate",
        }.items():
            task_index.set_field(self.root, row, key, value)
        task_index.set_stage(self.root, self.get(ident), "gate")
        land_stages.stage_one(self.root, self.get(ident), "abcdef123456", "2026-12-20", "shots", "legacy")
        if "test" in checks:
            task_index.close_proven(self.root, self.get(ident), "abcdef123456 2026-12-20 test_step.py")
        return self.get(ident)

    def test_copy_to_clipboard_avoids_capture_output_and_falls_back_to_osc52(self):
        fake_done = subprocess.CompletedProcess([], 0)
        with mock.patch.object(ext_review.shutil, "which", side_effect=lambda name: "/usr/bin/wl-copy" if name == "wl-copy" else None), \
                mock.patch.object(ext_review.subprocess, "run", return_value=fake_done) as run_mock:
            used = ext_review.copy_to_clipboard("hello")
        self.assertEqual(used, "wl-copy")
        kwargs = run_mock.call_args.kwargs
        self.assertNotIn("capture_output", kwargs)
        self.assertIs(kwargs["stdout"], subprocess.DEVNULL)
        self.assertIs(kwargs["stderr"], subprocess.DEVNULL)

        tty_buf = io.StringIO()
        tty_ctx = mock.MagicMock()
        tty_ctx.__enter__.return_value = tty_buf
        tty_ctx.__exit__.return_value = False
        with mock.patch.object(ext_review.shutil, "which", return_value=None), \
                mock.patch.object(sys.stdout, "isatty", return_value=True), \
                mock.patch("builtins.open", return_value=tty_ctx):
            fallback = ext_review.copy_to_clipboard("abc")
        self.assertEqual(fallback, "osc52")
        self.assertIn("\033]52;c;YWJj\a", tty_buf.getvalue())

    def test_pack_diff_uses_merge_base_no_reverse_diff(self):
        repo = self.root / "repo"
        repo.mkdir()
        env = {
            **os.environ,
            "GIT_AUTHOR_NAME": "Test",
            "GIT_AUTHOR_EMAIL": "test@example.com",
            "GIT_COMMITTER_NAME": "Test",
            "GIT_COMMITTER_EMAIL": "test@example.com",
        }
        subprocess.run(["git", "init", "-q", "-b", "main"], cwd=repo, check=True, env=env)
        (repo / "base.txt").write_text("one\n", encoding="utf-8")
        subprocess.run(["git", "add", "base.txt"], cwd=repo, check=True, env=env)
        subprocess.run(["git", "commit", "-q", "-m", "base commit"], cwd=repo, check=True, env=env)
        subprocess.run(["git", "checkout", "-q", "-b", "topic"], cwd=repo, check=True, env=env)
        (repo / "topic.txt").write_text("topic change\n", encoding="utf-8")
        subprocess.run(["git", "add", "topic.txt"], cwd=repo, check=True, env=env)
        subprocess.run(["git", "commit", "-q", "-m", "topic commit"], cwd=repo, check=True, env=env)
        subprocess.run(["git", "checkout", "-q", "main"], cwd=repo, check=True, env=env)
        (repo / "newer_on_main.txt").write_text("main moved forward\n", encoding="utf-8")
        subprocess.run(["git", "add", "newer_on_main.txt"], cwd=repo, check=True, env=env)
        subprocess.run(["git", "commit", "-q", "-m", "newer main commit"], cwd=repo, check=True, env=env)
        out = self.root / "out"
        with mock.patch("sys.stdout", new_callable=io.StringIO):
            rc = ext_review.main(["pack", "diff", "main", "topic", "--out", str(out)], root=repo)
        self.assertEqual(rc, 0)
        bundle = next(out.glob("*/bundle.md")).read_text(encoding="utf-8")
        self.assertIn("topic change", bundle)
        self.assertNotIn("main moved forward", bundle)
        self.assertNotIn("newer_on_main.txt", bundle)

    def test_build_paste_prompt_inlines_small_and_compacts_large(self):
        run_dir = self.root / "run"
        run_dir.mkdir()
        bundle_path = run_dir / "bundle.md"
        small = "# Small\nhello\n"
        bundle_path.write_text(small, encoding="utf-8")
        manifest = {
            "run_id": "r-small",
            "mode": "advisory",
            "targets": ["origin/main..HEAD"],
            "bundle_path": str(bundle_path),
            "code_sha": "aaa111",
            "base_sha": "bbb222",
            "ledger_sha": "ccc333",
            "repo_url": "https://github.com/lachupe/indemma",
        }
        prompt_small = chatgpt_review.build_paste_prompt(self.root, manifest, inline_limit_kb=10)
        self.assertEqual(prompt_small, small)
        self.assertEqual((run_dir / "prompt.md").read_text(encoding="utf-8"), small)

        bundle_path.write_text("x" * 15000, encoding="utf-8")
        fake_git = lambda r, *a: subprocess.CompletedProcess([], 0, stdout="123 fix\n" if "log" in a else "a.py\n")
        with mock.patch.object(ext_review, "run_git", side_effect=fake_git), \
                mock.patch.object(ext_review, "sha_on_origin", return_value=True):
            prompt_big = chatgpt_review.build_paste_prompt(self.root, manifest, inline_limit_kb=2)
        self.assertIn("/compare/bbb222...aaa111", prompt_big)
        self.assertIn("https://raw.githubusercontent.com/lachupe/indemma/aaa111/a.py", prompt_big)
        self.assertIn(str(bundle_path), prompt_big)
        self.assertIn("INDEMMA-REVIEW-BEGIN:r-small", prompt_big)
        self.assertLess(len(prompt_big), 4000)

    def test_scan_downloads_and_check_pasted_input(self):
        dl = self.root / "dl"
        dl.mkdir()
        now = time.time()
        partial = dl / "review-run1.md.crdownload"
        partial.write_text("<!-- INDEMMA-REVIEW-BEGIN:run1 -->\n{}\n<!-- INDEMMA-REVIEW-END:run1 -->\n", encoding="utf-8")
        incomplete = dl / "incomplete.md"
        incomplete.write_text("<!-- INDEMMA-REVIEW-BEGIN:run1 -->\n{}\n", encoding="utf-8")
        self.assertIsNone(chatgpt_review.scan_downloads("run1", [dl], now - 5))
        complete = dl / "review-run1.md"
        complete.write_text("<!-- INDEMMA-REVIEW-BEGIN:run1 -->\n{}\n<!-- INDEMMA-REVIEW-END:run1 -->\n", encoding="utf-8")
        self.assertEqual(chatgpt_review.scan_downloads("run1", [dl], now - 5), (str(complete), complete.read_text()))

        pasted = chatgpt_review.check_pasted_input(
            ["<!-- INDEMMA-REVIEW-BEGIN:run1 -->\n", "{}\n", "<!-- INDEMMA-REVIEW-END:run1 -->\n"],
            "run1",
        )
        self.assertEqual(pasted[0], "pasted-stdin")
        self.assertIn("INDEMMA-REVIEW-END:run1", pasted[1])

        by_path = chatgpt_review.check_pasted_input([f"'{complete}'\n"], "run1")
        self.assertEqual(by_path[0], str(complete))
        self.assertIn("INDEMMA-REVIEW-BEGIN:run1", by_path[1])

    def test_cli_rejects_confirmation_bypass(self):
        with mock.patch("sys.stderr", new_callable=io.StringIO), self.assertRaises(SystemExit) as failed:
            chatgpt_review.build_parser().parse_args(["--resume=run1", "--yes"])
        self.assertEqual(failed.exception.code, 2)

    def test_finish_ingest_formal_confirm_and_advisory(self):
        self.make_ticket({"test": "check step"}, ident="FIX.1")
        out_dir = self.root / "reports" / "ext-review"
        pack_args = chatgpt_review.argparse.Namespace(ids=["FIX.1"], advisory=False, out=str(out_dir), copy=False, max_diff_kb=80)
        with mock.patch("sys.stdout", new_callable=io.StringIO):
            manifest = ext_review.pack_ticket(self.root, pack_args)
        run_id = manifest["run_id"]
        payload = json.loads(json.dumps(manifest["prepared"]))
        for check in payload["FIX.1"]["checks"].values():
            check["verdict"] = "pass"
            check["evidence"] = "checked"
        raw = f"<!-- INDEMMA-REVIEW-BEGIN:{run_id} -->\n{json.dumps(payload)}\n<!-- INDEMMA-REVIEW-END:{run_id} -->\n"

        with mock.patch("sys.stdout", new_callable=io.StringIO):
            rc_no = chatgpt_review.finish_ingest(self.root, out_dir, run_id, "dl", raw, "chatgpt-instant", "external:chatgpt-instant", input_fn=lambda _: "n")
        self.assertEqual(rc_no, 0)
        self.assertEqual(self.get("FIX.1")["status"], "needs-verification")

        with mock.patch("sys.stdout", new_callable=io.StringIO):
            with self.assertRaisesRegex(ValueError, "implementer"):
                chatgpt_review.finish_ingest(self.root, out_dir, run_id, "dl", raw, "chatgpt-instant", "external:chatgpt-instant", input_fn=lambda _: "y")
            os.environ["INDEMMA_SESSION_ID"] = "independent"
            rc_yes = chatgpt_review.finish_ingest(self.root, out_dir, run_id, "dl", raw, "chatgpt-instant", "external:chatgpt-instant", input_fn=lambda _: "y")
        self.assertEqual(rc_yes, 0)
        self.assertEqual(self.get("FIX.1")["status"], "done")
        self.assertTrue(routes.reviewed(self.root, self.get("FIX.1")))

        adv_raw = '<!-- INDEMMA-REVIEW-BEGIN:adv-1 -->\n{"summary":"ok","verdict":"comment","findings":[]}\n<!-- INDEMMA-REVIEW-END:adv-1 -->\n'
        prompt_called = []
        with mock.patch("sys.stdout", new_callable=io.StringIO):
            rc_adv = chatgpt_review.finish_ingest(
                self.root, out_dir, "adv-1", "dl", adv_raw, "chatgpt-instant", "external:chatgpt-instant",
                input_fn=lambda _: prompt_called.append(1) or "y",
            )
        self.assertEqual(rc_adv, 0)
        self.assertEqual(prompt_called, [])
        self.assertTrue((out_dir / "adv-1" / "result.json").is_file())

    def test_cli_prompt_only_resume_and_default_menu(self):
        repo = self.root / "repo"
        repo.mkdir()
        env = {
            **os.environ,
            "GIT_AUTHOR_NAME": "Test",
            "GIT_AUTHOR_EMAIL": "test@example.com",
            "GIT_COMMITTER_NAME": "Test",
            "GIT_COMMITTER_EMAIL": "test@example.com",
        }
        subprocess.run(["git", "init", "-q", "-b", "main"], cwd=repo, check=True, env=env)
        (repo / "a.txt").write_text("base\n", encoding="utf-8")
        subprocess.run(["git", "add", "a.txt"], cwd=repo, check=True, env=env)
        subprocess.run(["git", "commit", "-q", "-m", "init"], cwd=repo, check=True, env=env)
        base = subprocess.run(["git", "rev-parse", "HEAD"], cwd=repo, capture_output=True, text=True, check=True).stdout.strip()
        (repo / "a.txt").write_text("updated\n", encoding="utf-8")
        subprocess.run(["git", "add", "a.txt"], cwd=repo, check=True, env=env)
        subprocess.run(["git", "commit", "-q", "-m", "update"], cwd=repo, check=True, env=env)

        out_dir = self.root / "out"
        stdout = io.StringIO()
        stderr = io.StringIO()
        with mock.patch("sys.stdout", stdout), mock.patch("sys.stderr", stderr), \
                mock.patch.object(ext_review, "copy_to_clipboard", return_value="wl-copy"):
            rc = chatgpt_review.main(["--diff", f"{base}..HEAD", "--prompt-only", "--out", str(out_dir)], root=repo)
        self.assertEqual(rc, 0)
        self.assertIn("wl-copy", stderr.getvalue())
        run_dir = next(out_dir.iterdir())
        run_id = run_dir.name
        self.assertTrue((run_dir / "prompt.md").is_file())
        self.assertIn(f"INDEMMA-REVIEW-BEGIN:{run_id}", stdout.getvalue())

        dl = self.root / "dl"
        dl.mkdir()
        (dl / f"review-{run_id}.md").write_text(
            f'<!-- INDEMMA-REVIEW-BEGIN:{run_id} -->\n{{"summary":"looks clean","verdict":"approve","findings":[]}}\n<!-- INDEMMA-REVIEW-END:{run_id} -->\n',
            encoding="utf-8",
        )
        res_out = io.StringIO()
        with mock.patch("sys.stdout", res_out):
            rc_res = chatgpt_review.main(["--resume", run_id, "--from", str(dl), "--out", str(out_dir)], root=repo)
        self.assertEqual(rc_res, 0)
        self.assertIn("looks clean", res_out.getvalue())

        with mock.patch("sys.stdout", new_callable=io.StringIO) as printed, mock.patch.object(
            ext_review, "copy_to_clipboard", return_value="wl-copy"
        ), mock.patch.object(chatgpt_review, "wait_for_review") as wait:
            rc = chatgpt_review.main(["--diff", f"{base}..HEAD", "--no-wait", "--out", str(out_dir)], root=repo)
            self.assertEqual(rc, 0)
            wait.assert_not_called()
            self.assertIn("--resume=", printed.getvalue())

        menu_out = io.StringIO()
        with mock.patch("sys.stdout", menu_out):
            picked = chatgpt_review.choose_target(repo, input_fn=lambda _: "")
        self.assertEqual(picked["kind"], "adr")

    def test_github_raw_url_for_code_and_ledger(self):
        self.assertEqual(
            ext_review.github_raw_url("https://github.com/lachupe/indemma", "code123", "led456", "tools/chatgpt_review.py"),
            "https://raw.githubusercontent.com/lachupe/indemma/code123/tools/chatgpt_review.py",
        )
        self.assertEqual(
            ext_review.github_raw_url("https://github.com/lachupe/indemma", "code123", "led456", "docs/adr/INDEX.md"),
            "https://raw.githubusercontent.com/lachupe/indemma/led456/docs/adr/INDEX.md",
        )
        self.assertEqual(
            ext_review.github_raw_url("https://example.com/lachupe/indemma", "code123", "led456", "tools/x.py"),
            "",
        )

    def test_scan_downloads_skips_malformed_and_out_of_order(self):
        dl = self.root / "dl"
        dl.mkdir()
        now = time.time()
        valid = dl / "valid.md"
        valid.write_text('<!-- INDEMMA-REVIEW-BEGIN:run1 -->\n{"ok":true}\n<!-- INDEMMA-REVIEW-END:run1 -->\n', encoding="utf-8")
        os.utime(valid, (now - 30, now - 30))
        bad_json = dl / "bad-json.md"
        bad_json.write_text("<!-- INDEMMA-REVIEW-BEGIN:run1 -->\n{not json}\n<!-- INDEMMA-REVIEW-END:run1 -->\n", encoding="utf-8")
        os.utime(bad_json, (now - 10, now - 10))
        reversed_markers = dl / "reversed.md"
        reversed_markers.write_text("<!-- INDEMMA-REVIEW-END:run1 -->\n{}\n<!-- INDEMMA-REVIEW-BEGIN:run1 -->\n", encoding="utf-8")
        os.utime(reversed_markers, (now - 5, now - 5))
        self.assertEqual(chatgpt_review.scan_downloads("run1", [dl], now - 60), (str(valid), valid.read_text()))
        valid.unlink()
        self.assertIsNone(chatgpt_review.scan_downloads("run1", [dl], now - 60))

    def test_download_keeps_validated_text_and_confirmation_input(self):
        reader, writer = os.pipe()
        with os.fdopen(reader, encoding="utf-8") as stream, os.fdopen(writer, "w") as reply:
            result = ("download.md", "validated content")
            with mock.patch.object(chatgpt_review, "scan_downloads", side_effect=[None, result]):
                self.assertEqual(chatgpt_review.wait_for_review(
                    "run", [], 0, poll_interval=0.01, timeout_s=1, stdin_stream=stream
                ), result)
            reply.write("yes\n")
            reply.close()
            self.assertEqual(stream.readline(), "yes\n")

    def test_wait_for_review_multiline_paste_via_pipe(self):
        empty = self.root / "empty"
        empty.mkdir()
        r_fd, w_fd = os.pipe()
        r_file = os.fdopen(r_fd, "r", encoding="utf-8")
        self.addCleanup(r_file.close)
        payload = (
            "Review summary\n"
            "<!-- INDEMMA-REVIEW-BEGIN:run-pipe -->\n"
            "```json\n"
            '{"summary":"ok","verdict":"approve","findings":[]}\n'
            "```\n"
            "<!-- INDEMMA-REVIEW-END:run-pipe -->\n"
        )
        try:
            os.write(w_fd, (payload + "yes\n").encode("utf-8"))
            source, text = chatgpt_review.wait_for_review(
                "run-pipe", [empty], time.time(), poll_interval=0.05, timeout_s=2.0, stdin_stream=r_file
            )
        finally:
            os.close(w_fd)
        self.assertEqual(r_file.readline(), "yes\n")
        self.assertEqual(source, "pasted-stdin")
        self.assertIn("INDEMMA-REVIEW-END:run-pipe", text)

    def test_wait_for_review_retries_after_invalid_pasted_path(self):
        empty = self.root / "empty"
        empty.mkdir()
        bad_file = self.root / "wrong.md"
        bad_file.write_text("<!-- INDEMMA-REVIEW-BEGIN:other -->\n{}\n<!-- INDEMMA-REVIEW-END:other -->\n", encoding="utf-8")
        good_file = self.root / "good.md"
        good_file.write_text(
            '<!-- INDEMMA-REVIEW-BEGIN:run-retry -->\n{"summary":"ok","verdict":"approve","findings":[]}\n<!-- INDEMMA-REVIEW-END:run-retry -->\n',
            encoding="utf-8",
        )
        r_fd, w_fd = os.pipe()
        r_file = os.fdopen(r_fd, "r", encoding="utf-8")
        self.addCleanup(r_file.close)
        stderr = io.StringIO()
        try:
            os.write(w_fd, f"{bad_file}\n{good_file}\n".encode("utf-8"))
            with mock.patch("sys.stderr", stderr):
                source, text = chatgpt_review.wait_for_review(
                    "run-retry", [empty], time.time(), poll_interval=0.05, timeout_s=2.0, stdin_stream=r_file
                )
        finally:
            os.close(w_fd)
        self.assertEqual(source, str(good_file))
        self.assertIn("INDEMMA-REVIEW-BEGIN:run-retry", text)
        self.assertIn("Ignoring", stderr.getvalue())


if __name__ == "__main__":
    unittest.main()
