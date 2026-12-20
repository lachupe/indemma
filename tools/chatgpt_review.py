#!/usr/bin/env python3
"""Turnkey interactive wrapper for third-party ChatGPT reviews built on tools/ext_review.py."""
from __future__ import annotations

import argparse
import contextlib
import io
import json
import queue
import re
import sys
import threading
import time
from pathlib import Path

_repo = Path(__file__).resolve().parent.parent
if str(_repo) not in sys.path:
    sys.path.insert(0, str(_repo))
if str(_repo / "tools") not in sys.path:
    sys.path.insert(0, str(_repo / "tools"))

from bake.shared import paths as store_paths
import ext_review
import records
import task_index
import ticket_review
import verification_routes as routes

ROOT = Path(store_paths.ROOT)
PARTIAL_SUFFIXES = (".crdownload", ".part", ".tmp", ".download")
TICKET_PREFIX = re.compile(r"^(?:FEAT|FIX|PERF|MAPEDIT)\.\d+$")


def _quiet_pack(fn, root: Path, args: argparse.Namespace) -> dict:
    with contextlib.redirect_stdout(io.StringIO()):
        return fn(root, args)


def _compact_diff_lines(root: Path, manifest: dict) -> list[str]:
    base_sha = manifest["base_sha"]
    head_sha = manifest["code_sha"]
    ledger_sha = manifest.get("ledger_sha", "")
    repo_url = manifest.get("repo_url", "")
    pushed = ext_review.sha_on_origin(root, head_sha) and ext_review.sha_on_origin(root, base_sha)
    lines: list[str] = []
    if pushed and repo_url and base_sha != head_sha:
        lines.append(f"- **Compare link:** {ext_review.github_compare_url(repo_url, base_sha, head_sha)}")
    elif not pushed:
        lines.append("- **Note:** Commit is local-only; push the branch before sharing GitHub links.")
    if base_sha == head_sha:
        log_text = ""
        stat_text = ""
        changed: list[str] = []
    else:
        log_text = ext_review.run_git(root, "log", "--oneline", f"{base_sha}..{head_sha}").stdout.strip()
        stat_text = ext_review.run_git(root, "diff", "--stat", f"{base_sha}..{head_sha}").stdout.strip()
        changed = [f for f in ext_review.run_git(root, "diff", "--name-only", f"{base_sha}..{head_sha}").stdout.splitlines() if f]
    lines.extend(["", "### Commits", "```text", log_text or "(no commits ahead of base)", "```"])
    lines.extend(["", "### Diff Stat", "```text", stat_text or "(no differences)", "```"])
    if changed:
        lines.extend(["", "### Changed Files"])
        link_sha = head_sha if pushed else ""
        for rel in changed[:30]:
            allow_link = bool(link_sha) or rel.startswith(ext_review.LEDGER_PREFIXES) or rel in ext_review.LEDGER_FILES
            url = (
                ext_review.github_raw_url(repo_url, link_sha, ledger_sha, rel)
                or ext_review.github_blob_url(repo_url, link_sha, ledger_sha, rel)
            ) if allow_link else ""
            lines.append(f"- `{rel}`" + (f" — {url}" if url else ""))
    lines.append(f"\nFull diff saved locally at `{manifest['bundle_path']}` if you want me to attach it.")
    return lines


def _compact_ticket_lines(root: Path, manifest: dict) -> list[str]:
    targets = manifest.get("targets") or []
    repo_url = manifest.get("repo_url", "")
    code_sha = manifest.get("code_sha", "")
    ledger_sha = manifest.get("ledger_sha", "")
    with contextlib.suppress(Exception):
        records.fresh(root)
    rows: dict[str, dict] = {}
    with contextlib.suppress(Exception):
        rows = {r["id"]: r for r in task_index.load(root)}
    lines: list[str] = []
    for ident in targets:
        row = rows.get(ident)
        lines.append(f"### Ticket `{ident}`")
        if not row:
            lines.append(f"Full context saved locally at `{manifest['bundle_path']}`.")
            continue
        ticket_url = (
            ext_review.github_raw_url(repo_url, code_sha, ledger_sha, row["path"])
            or ext_review.github_blob_url(repo_url, code_sha, ledger_sha, row["path"])
        )
        if ticket_url:
            lines.append(f"- Ticket (`ledger`): {ticket_url}")
        topic_plan = row.get("topic_plan", "")
        if topic_plan and topic_plan != "self":
            topic_url = (
                ext_review.github_raw_url(repo_url, code_sha, ledger_sha, topic_plan)
                or ext_review.github_blob_url(repo_url, code_sha, ledger_sha, topic_plan)
            )
            if topic_url:
                lines.append(f"- Topic plan (`ledger`): {topic_url}")
        ticket_path = root / row["path"]
        if ticket_path.is_file():
            text = ticket_path.read_text(encoding="utf-8")
            goal = routes.section(text, "Goal and scope")
            acceptance = routes.section(text, "Acceptance")
            if goal:
                lines.extend(["", goal[:1200]])
            if acceptance:
                lines.extend(["", "#### Acceptance", acceptance[:1200]])
        landed_sha = row.get("landed", "").split()[0] if row.get("landed") else ""
        if landed_sha:
            if ext_review.sha_on_origin(root, landed_sha) and repo_url:
                lines.append(f"- Landed commit: {ext_review.github_commit_url(repo_url, landed_sha)}")
            stat, _, touched = ext_review.commit_diff_info(root, landed_sha, 10)
            if stat:
                lines.extend(["", "```text", stat[:1200], "```"])
            link_sha = landed_sha if ext_review.sha_on_origin(root, landed_sha) else code_sha
            for rel in touched[:20]:
                url = (
                    ext_review.github_raw_url(repo_url, link_sha, ledger_sha, rel)
                    or ext_review.github_blob_url(repo_url, link_sha, ledger_sha, rel)
                )
                lines.append(f"- `{rel}`" + (f" — {url}" if url else ""))
    lines.append(f"\nFull bundle saved locally at `{manifest['bundle_path']}` if you want me to attach it.")
    return lines


def _compact_adr_lines(root: Path, manifest: dict) -> list[str]:
    targets = set(manifest.get("targets") or [])
    repo_url = manifest.get("repo_url", "")
    code_sha = manifest.get("code_sha", "")
    ledger_sha = manifest.get("ledger_sha", "")
    lines = ["### Standing Rules and ADRs"]
    for rel in ("AGENTS.md", "docs/decisions/current-project-decisions.md", "docs/adr/INDEX.md"):
        url = (
            ext_review.github_raw_url(repo_url, code_sha, ledger_sha, rel)
            or ext_review.github_blob_url(repo_url, code_sha, ledger_sha, rel)
        )
        lines.append(f"- `{rel}`" + (f" — {url}" if url else ""))
    index_path = root / "docs" / "adr" / "INDEX.md"
    if index_path.is_file():
        for raw_line in index_path.read_text(encoding="utf-8").splitlines():
            match = ext_review.ADR_ENTRY.match(raw_line.strip())
            if not match:
                continue
            label = f"ADR-{match.group(1)}"
            if label not in targets:
                continue
            rel = f"docs/adr/{match.group(2)}"
            url = (
                ext_review.github_raw_url(repo_url, code_sha, ledger_sha, rel)
                or ext_review.github_blob_url(repo_url, code_sha, ledger_sha, rel)
            )
            lines.append(f"- `{label}`: {raw_line.strip()}" + (f" — {url}" if url else ""))
    lines.append(f"\nFull audit bundle saved locally at `{manifest['bundle_path']}` if you want me to attach it.")
    return lines


def build_paste_prompt(root: Path, manifest: dict, inline_limit_kb: int = 10) -> str:
    bundle_path = Path(manifest["bundle_path"])
    bundle_text = bundle_path.read_text(encoding="utf-8")
    limit_kb = max(1, int(inline_limit_kb))
    if len(bundle_text.encode("utf-8")) <= limit_kb * 1024:
        prompt_text = bundle_text
    else:
        run_id = manifest["run_id"]
        mode = manifest.get("mode", "advisory")
        targets = manifest.get("targets") or []
        repo_url = manifest.get("repo_url", "")
        code_sha = manifest.get("code_sha", "")
        ledger_sha = manifest.get("ledger_sha", "")
        lines = [
            f"# Indemma Review Request (`{run_id}`)",
            "",
            f"- **Mode:** `{mode}`",
            f"- **Targets:** {', '.join(f'`{t}`' for t in targets)}",
        ]
        if repo_url:
            lines.append(f"- **Repository:** {repo_url}")
        if code_sha:
            lines.append(f"- **Code ref:** `{code_sha[:12]}`")
        if ledger_sha:
            lines.append(f"- **Records ref (`ledger`):** `{ledger_sha[:12]}`")
        lines.extend([
            "",
            "Review focus: check correctness, acceptance gaps, likely regressions, and smallest fix.",
            "Do not fabricate evidence or pretend to have opened links you did not fetch.",
            "",
        ])
        if "base_sha" in manifest:
            lines.extend(_compact_diff_lines(root, manifest))
        elif targets and all(TICKET_PREFIX.fullmatch(t) for t in targets):
            lines.extend(_compact_ticket_lines(root, manifest))
        elif targets and all(t.startswith("ADR-") for t in targets):
            lines.extend(_compact_adr_lines(root, manifest))
        else:
            excerpt, _ = ext_review.truncate_bytes(bundle_text, limit_kb)
            lines.extend(["### Excerpt", "", excerpt.rstrip("\n")])
        lines.append("")
        template = manifest["prepared"] if mode == "ticket" and manifest.get("prepared") else ext_review.advisory_template(run_id, targets)
        lines.extend(ext_review.build_output_contract(run_id, mode, template))
        prompt_text = "\n".join(lines)
    prompt_path = bundle_path.parent / "prompt.md"
    prompt_path.write_text(prompt_text, encoding="utf-8")
    return prompt_text


def discover_menu(root: Path) -> tuple[list[dict], list[str]]:
    waiting_tickets: list[dict] = []
    formal_ready: list[dict] = []
    with contextlib.suppress(Exception):
        records.fresh(root)
        for row in routes.waiting(task_index.load(root)):
            if "visual" in (row.get("verification") or {}):
                continue
            waiting_tickets.append(row)
            try:
                ticket_review.prepare(root, row)
                formal_ready.append(row)
            except (ValueError, KeyError, OSError):
                continue
    if formal_ready:
        top = formal_ready[0]
        default_item = {
            "kind": "ticket",
            "id": top["id"],
            "advisory": False,
            "label": f"Formal review of {top['id']} ({top.get('title', '').strip()[:60]})",
        }
    else:
        ahead_raw = ext_review.run_git(root, "rev-list", "--count", "origin/main..HEAD").stdout.strip()
        ahead = int(ahead_raw) if ahead_raw.isdigit() else 0
        if ahead > 0:
            default_item = {
                "kind": "diff",
                "base": "origin/main",
                "head": "HEAD",
                "label": f"Current branch diff (origin/main..HEAD, {ahead} commit(s))",
            }
        elif ext_review.git_rev(root, "origin/main~1^{commit}"):
            subj = ext_review.run_git(root, "log", "-1", "--format=%h %s", "origin/main").stdout.strip()[:70]
            default_item = {
                "kind": "diff",
                "base": "origin/main~1",
                "head": "origin/main",
                "label": f"Latest landed commit ({subj})",
            }
        else:
            default_item = {"kind": "adr", "words": [], "label": "ADR & rules contradiction audit"}
    items = [
        default_item,
        {"kind": "ticket_prompt", "label": "Review a ticket by ID"},
        {"kind": "adr", "words": [], "label": "ADR & rules contradiction audit"},
        {"kind": "logs", "label": "Analyze the latest failure log"},
    ]
    hints = [f"{r['id']} — {r.get('title', '').strip()[:65]}" for r in waiting_tickets[:4]]
    return items, hints


def choose_target(root: Path, input_fn=input) -> dict:
    items, hints = discover_menu(root)
    print("Choose what to send to ChatGPT Instant:")
    for idx, item in enumerate(items, 1):
        suffix = " [default]" if idx == 1 else ""
        print(f"  [{idx}] {item['label']}{suffix}")
    if hints:
        print("Waiting non-visual tickets (or type an ID directly):")
        for hint in hints:
            print(f"  - {hint}")
    choice = input_fn("Selection [1]: ").strip()
    if not choice or choice == "1":
        return items[0]
    if choice == "3":
        return items[2]
    if choice == "4":
        return items[3]
    if TICKET_PREFIX.fullmatch(choice.upper()):
        return {"kind": "ticket", "id": choice.upper(), "advisory": None}
    if choice == "2":
        ident = input_fn("Ticket ID (e.g. FEAT.685): ").strip().upper()
        if not ident:
            raise ValueError("no ticket ID entered")
        return {"kind": "ticket", "id": ident, "advisory": None}
    raise ValueError(f"unknown choice: {choice}")


def _is_valid_marked_payload(text: str, run_id: str) -> bool:
    try:
        ext_review.extract_marked_payload(text, run_id)
    except ValueError:
        return False
    return True


def scan_downloads(run_id: str, download_dirs: list[Path], since_mtime: float) -> Path | None:
    candidates: list[tuple[float, Path]] = []
    for folder in download_dirs:
        if not folder.is_dir():
            continue
        for path in folder.iterdir():
            if path.is_symlink() or not path.is_file():
                continue
            if path.name.lower().endswith(PARTIAL_SUFFIXES) or path.suffix.lower() != ".md":
                continue
            try:
                stat = path.stat()
            except OSError:
                continue
            if stat.st_mtime < since_mtime or stat.st_size <= 0:
                continue
            candidates.append((stat.st_mtime, path))
    candidates.sort(key=lambda item: item[0], reverse=True)
    for _, path in candidates:
        try:
            text = path.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        if _is_valid_marked_payload(text, run_id):
            return path
    return None


def check_pasted_input(buffer_lines: list[str], run_id: str) -> tuple[str, str] | None:
    if not buffer_lines:
        return None
    if len(buffer_lines) == 1:
        raw_path = buffer_lines[0].strip()
        if len(raw_path) >= 2 and raw_path[0] == raw_path[-1] and raw_path[0] in ("'", '"'):
            raw_path = raw_path[1:-1]
        if raw_path and "INDEMMA-REVIEW-" not in raw_path:
            candidate = Path(raw_path).expanduser()
            if candidate.is_file():
                try:
                    content = candidate.read_text(encoding="utf-8", errors="replace")
                except OSError as err:
                    print(f"Ignoring {candidate}: could not read ({err}); keep waiting...", file=sys.stderr)
                    buffer_lines.clear()
                    return None
                if _is_valid_marked_payload(content, run_id):
                    return str(candidate), content
                print(
                    f"Ignoring {candidate}: missing valid review payload for {run_id}; keep waiting...",
                    file=sys.stderr,
                )
                buffer_lines.clear()
                return None
    joined = "".join(buffer_lines)
    if _is_valid_marked_payload(joined, run_id):
        return "pasted-stdin", joined
    return None


def _start_stdin_reader(stream) -> queue.Queue:
    lines: queue.Queue = queue.Queue()

    def reader() -> None:
        try:
            while True:
                line = stream.readline()
                if line == "":
                    break
                lines.put(line)
        except (OSError, ValueError):
            pass
        finally:
            lines.put(None)

    thread = threading.Thread(target=reader, daemon=True)
    thread.start()
    return lines


def wait_for_review(
    run_id: str,
    download_dirs: list[Path],
    started_at: float,
    poll_interval: float = 0.5,
    timeout_s: float = 0.0,
    stdin_stream=None,
) -> tuple[str, str]:
    found = scan_downloads(run_id, download_dirs, started_at)
    if found is not None:
        return str(found), found.read_text(encoding="utf-8", errors="replace")
    buffer_lines: list[str] = []
    line_queue = _start_stdin_reader(stdin_stream if stdin_stream is not None else sys.stdin)
    stdin_open = True
    deadline = (time.time() + timeout_s) if timeout_s > 0 else 0.0
    try:
        while True:
            found = scan_downloads(run_id, download_dirs, started_at)
            if found is not None:
                return str(found), found.read_text(encoding="utf-8", errors="replace")
            if deadline and time.time() >= deadline:
                raise TimeoutError(f"timed out waiting for review {run_id}")
            if not stdin_open:
                time.sleep(poll_interval)
                continue
            wait_s = poll_interval
            if deadline:
                wait_s = max(0.01, min(wait_s, deadline - time.time()))
            batch: list = []
            try:
                batch.append(line_queue.get(timeout=wait_s))
                while True:
                    try:
                        batch.append(line_queue.get_nowait())
                    except queue.Empty:
                        break
            except queue.Empty:
                pass
            for item in batch:
                if item is None:
                    stdin_open = False
                    if buffer_lines:
                        joined = "".join(buffer_lines)
                        buffer_lines.clear()
                        if _is_valid_marked_payload(joined, run_id):
                            return "pasted-stdin", joined
                        print(
                            f"Ignoring invalid pasted input (missing valid payload for {run_id}); keep waiting...",
                            file=sys.stderr,
                        )
                    break
                buffer_lines.append(item)
                parsed = check_pasted_input(buffer_lines, run_id)
                if parsed is not None:
                    return parsed
    except KeyboardInterrupt as err:
        raise ValueError(f"stopped waiting; resume anytime with: python3 tools/chatgpt_review.py --resume={run_id}") from err


def finish_ingest(
    root: Path,
    out_dir: Path,
    run_id: str,
    source_label: str,
    raw_text: str,
    model: str,
    reviewer: str,
    auto_apply: bool,
    input_fn=input,
) -> int:
    extracted_id, payload = ext_review.extract_marked_payload(raw_text, run_id)
    run_dir = out_dir / extracted_id
    manifest_path = run_dir / "manifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8")) if manifest_path.is_file() else {}
    mode = manifest.get("mode", "advisory")
    run_dir.mkdir(parents=True, exist_ok=True)
    ingested_md = run_dir / "ingested.md"
    result_json = run_dir / "result.json"
    if mode == "ticket":
        prepared = manifest.get("prepared")
        if not isinstance(prepared, dict) or not prepared:
            raise ValueError(f"run {extracted_id}: manifest is missing prepared ticket templates")
        summary_lines = ext_review.validate_formal(prepared, payload)
        ingested_md.write_text(raw_text, encoding="utf-8")
        result_json.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Ingested formal review {extracted_id} from {source_label}")
        print("\n".join(summary_lines))
        should_apply = auto_apply
        if not should_apply:
            answer = input_fn(f"Apply this review to ledger as {reviewer}? [y/N]: ").strip().lower()
            should_apply = answer in ("y", "yes")
        if not should_apply:
            print(
                "Not applied. To apply later, run:\n"
                f"  python3 tools/ext_review.py ingest {ingested_md} --apply "
                f"--model={model} --reviewer={reviewer}"
            )
            return 0
        records.fresh(root)
        with records.write(f"chatgpt_review.py apply {extracted_id}", root):
            rows = {r["id"]: r for r in task_index.load(root)}
            applied = ticket_review.apply(root, rows, payload, model=model, reviewer=reviewer)
        manifest["applied_at"] = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
        manifest["applied_model"] = model
        manifest["applied_reviewer"] = reviewer
        manifest["applied_results"] = applied
        manifest_path.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print("Applied:")
        for line in applied:
            print(f"  {line}")
        return 0
    summary_lines = ext_review.validate_advisory(payload)
    ingested_md.write_text(raw_text, encoding="utf-8")
    result_json.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Ingested advisory review {extracted_id} from {source_label}")
    print("\n".join(summary_lines))
    print(f"Saved: {ingested_md}")
    return 0


def _pack_selection(root: Path, selection: dict, args: argparse.Namespace, out_dir: Path) -> dict:
    kind = selection["kind"]
    if kind == "ticket":
        advisory = selection.get("advisory")
        if advisory is None:
            advisory = bool(args.advisory)
        pack_args = argparse.Namespace(
            ids=[selection["id"]],
            advisory=advisory,
            out=str(out_dir),
            copy=False,
            max_diff_kb=args.max_diff_kb,
        )
        try:
            return _quiet_pack(ext_review.pack_ticket, root, pack_args)
        except ValueError:
            if selection.get("advisory") is not None or args.advisory:
                raise
            pack_args.advisory = True
            return _quiet_pack(ext_review.pack_ticket, root, pack_args)
    if kind == "diff":
        pack_args = argparse.Namespace(
            base=selection["base"],
            head=selection["head"],
            title="",
            out=str(out_dir),
            copy=False,
            max_diff_kb=args.max_diff_kb,
        )
        return _quiet_pack(ext_review.pack_diff, root, pack_args)
    if kind == "adr":
        pack_args = argparse.Namespace(
            words=selection.get("words") or [],
            max_adrs=15,
            out=str(out_dir),
            copy=False,
            max_diff_kb=args.max_diff_kb,
        )
        return _quiet_pack(ext_review.pack_adr_audit, root, pack_args)
    pack_args = argparse.Namespace(
        paths=[],
        last_failure=True,
        tail=250,
        out=str(out_dir),
        copy=False,
        max_diff_kb=args.max_diff_kb,
    )
    return _quiet_pack(ext_review.pack_logs, root, pack_args)


def _selection_from_args(args: argparse.Namespace) -> dict | None:
    if args.branch:
        return {"kind": "diff", "base": "origin/main", "head": args.branch}
    if args.diff is not None:
        raw = args.diff.strip()
        if "..." in raw:
            base, head = raw.split("...", 1)
        elif ".." in raw:
            base, head = raw.split("..", 1)
        else:
            base, head = raw, "HEAD"
        return {"kind": "diff", "base": base or "origin/main", "head": head or "HEAD"}
    if args.adr:
        return {"kind": "adr", "words": list(args.words or [])}
    if args.logs:
        return {"kind": "logs"}
    if args.target:
        return {"kind": "ticket", "id": args.target.upper(), "advisory": True if args.advisory else None}
    return None


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Turnkey interactive wrapper for third-party ChatGPT reviews.")
    parser.add_argument("target", nargs="?", default=None)
    parser.add_argument("--diff", nargs="?", const="origin/main..HEAD", default=None)
    parser.add_argument("--branch", default=None)
    parser.add_argument("--adr", action="store_true")
    parser.add_argument("--words", nargs="*", default=[])
    parser.add_argument("--logs", action="store_true")
    parser.add_argument("--advisory", action="store_true")
    parser.add_argument("--prompt-only", action="store_true")
    parser.add_argument("--no-wait", action="store_true")
    parser.add_argument("--resume", default=None)
    parser.add_argument("--from", dest="from_dir", default=None)
    parser.add_argument("--out", default=None)
    parser.add_argument("--model", default="chatgpt-instant")
    parser.add_argument("--reviewer", default="external:chatgpt-instant")
    parser.add_argument("--max-diff-kb", type=int, default=80)
    parser.add_argument("--inline-kb", type=int, default=10)
    parser.add_argument("--yes", action="store_true")
    return parser


def main(argv: list[str] | None = None, root: Path = ROOT, input_fn=input) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    out_dir = Path(args.out) if args.out else ext_review.default_out_dir()
    download_dirs = [Path(args.from_dir)] if args.from_dir else ext_review.default_download_dirs()
    try:
        if args.resume:
            run_id = args.resume
            source_label, raw_text = wait_for_review(run_id, download_dirs, 0.0)
            return finish_ingest(root, out_dir, run_id, source_label, raw_text, args.model, args.reviewer, args.yes, input_fn)
        selection = _selection_from_args(args) or choose_target(root, input_fn)
        started_at = time.time() - 2.0
        manifest = _pack_selection(root, selection, args, out_dir)
        run_id = manifest["run_id"]
        prompt_text = build_paste_prompt(root, manifest, args.inline_kb)
        clipped = ext_review.copy_to_clipboard(prompt_text)
        clip_msg = f"copied via {clipped}" if clipped else "unavailable (copy the prompt below)"
        if args.prompt_only:
            print(f"Run ID: {run_id} | Clipboard: {clip_msg} | Bundle: {manifest['bundle_path']}", file=sys.stderr)
            print(f"Resume: python3 tools/chatgpt_review.py --resume={run_id}", file=sys.stderr)
            print(prompt_text, end="" if prompt_text.endswith("\n") else "\n")
            return 0
        print(f"Run ID: {run_id}")
        print(f"Clipboard: {clip_msg}")
        print(f"Full bundle: {manifest['bundle_path']}")
        print(f"Pasteable prompt: {Path(manifest['bundle_path']).parent / 'prompt.md'}")
        print("--- COPY BELOW INTO CHATGPT INSTANT ---")
        print(prompt_text, end="" if prompt_text.endswith("\n") else "\n")
        print("--- END COPY ---")
        if args.no_wait:
            print(f"Resume later: python3 tools/chatgpt_review.py --resume={run_id}")
            return 0
        watched = ", ".join(str(d) for d in download_dirs) or "(none)"
        print(f"Waiting for review-{run_id}.md in {watched} (or paste the reply / file path here, Ctrl+C to stop)...")
        source_label, raw_text = wait_for_review(run_id, download_dirs, started_at)
        return finish_ingest(root, out_dir, run_id, source_label, raw_text, args.model, args.reviewer, args.yes, input_fn)
    except (ValueError, KeyError, OSError, TimeoutError) as err:
        print(f"chatgpt_review: {err}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
