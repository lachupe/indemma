#!/usr/bin/env python3
"""Pack self-contained review bundles with pinned GitHub links for third-party
reviewers and ingest marked downloadable Markdown results."""
from __future__ import annotations

import argparse
import base64
import json
import os
import re
import shutil
import subprocess
import sys
import time
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))
if str(ROOT / "tools") not in sys.path:
    sys.path.insert(0, str(ROOT / "tools"))

from bake.shared import paths as store_paths
import records
import task_index
import ticket_review
import verification_routes as routes

MARKER_BEGIN = re.compile(r"<!--\s*INDEMMA-REVIEW-BEGIN:([A-Za-z0-9_-]+)\s*-->")
MARKER_END_FMT = "<!-- INDEMMA-REVIEW-END:{run_id} -->"
LEDGER_PREFIXES = ("docs/tasks/", "docs/adr/", "docs/plan/", "docs/decisions/")
LEDGER_FILES = ("TODO.md",)
LOG_NAMES = ("results.txt", "failed.txt")
LOG_SUFFIXES = (".log", ".status")
FAIL_PATTERN = re.compile(r"\b(FAIL|FAILED|ERROR|Traceback|AssertionError)\b")
ADR_ENTRY = re.compile(r"^- \[(\d{4}) — .*?\]\(([^)]+)\)\s*·\s*accepted\b.*$")
FENCE_RE = re.compile(r"^\s*```(?:json)?\s*\n(.*?)\n```\s*$", re.S | re.I)
SEVERITIES = ("critical", "high", "medium", "low", "info")
GITHUB_SSH = re.compile(r"^(?:ssh://)?git@github\.com[:/]([^/]+/[^/]+?)(?:\.git)?/?$")
GITHUB_HTTP = re.compile(r"^https?://github\.com/([^/]+/[^/]+?)(?:\.git)?/?$")
NONZERO_STATUS = re.compile(r"\b(?:exit|code|rc|status)[=:\s]+([1-9]\d*)\b", re.I)


def default_out_dir() -> Path:
    return Path(store_paths.reports("ext-review"))


def default_download_dirs() -> list[Path]:
    candidates = [Path.home() / "Downloads", Path(store_paths.downloads())]
    seen: set[Path] = set()
    dirs: list[Path] = []
    for path in candidates:
        resolved = path.expanduser()
        if resolved not in seen and resolved.is_dir():
            seen.add(resolved)
            dirs.append(resolved)
    return dirs


def normalize_github_url(raw: str) -> str:
    text = (raw or "").strip()
    match = GITHUB_SSH.fullmatch(text) or GITHUB_HTTP.fullmatch(text)
    if not match:
        return ""
    slug = match.group(1).removesuffix(".git").strip("/")
    return f"https://github.com/{slug}" if slug else ""


def github_blob_url(repo_url: str, code_sha: str, ledger_sha: str, rel_path: str) -> str:
    clean = rel_path.lstrip("./").replace("\\", "/")
    is_ledger = clean in LEDGER_FILES or clean.startswith(LEDGER_PREFIXES)
    sha = ledger_sha if is_ledger else code_sha
    if not repo_url or not sha or not clean:
        return ""
    return f"{repo_url}/blob/{sha}/{clean}"


def github_raw_url(repo_url: str, code_sha: str, ledger_sha: str, rel_path: str) -> str:
    clean = rel_path.lstrip("./").replace("\\", "/")
    is_ledger = clean in LEDGER_FILES or clean.startswith(LEDGER_PREFIXES)
    sha = ledger_sha if is_ledger else code_sha
    if not repo_url.startswith("https://github.com/") or not sha or not clean:
        return ""
    slug = repo_url.removeprefix("https://github.com/").strip("/")
    return f"https://raw.githubusercontent.com/{slug}/{sha}/{clean}" if slug else ""


def github_commit_url(repo_url: str, sha: str) -> str:
    return f"{repo_url}/commit/{sha}" if repo_url and sha else ""


def github_compare_url(repo_url: str, base: str, head: str) -> str:
    return f"{repo_url}/compare/{base}...{head}" if repo_url and base and head else ""


def truncate_bytes(text: str, max_kb: int) -> tuple[str, bool]:
    limit = max(1, int(max_kb)) * 1024
    raw = text.encode("utf-8")
    if len(raw) <= limit:
        return text, False
    lines: list[str] = []
    total = 0
    for line in text.splitlines(keepends=True):
        size = len(line.encode("utf-8"))
        if total + size > limit:
            break
        lines.append(line)
        total += size
    if not lines:
        head = raw[:limit].decode("utf-8", errors="ignore")
        body = head
    else:
        body = "".join(lines)
    note = f"\n[TRUNCATED at {max_kb} KB; check the pinned GitHub URL for omitted lines.]\n"
    return body + note, True


def copy_to_clipboard(text: str) -> str | None:
    commands = (
        ("wl-copy", ["wl-copy"]),
        ("xclip", ["xclip", "-selection", "clipboard"]),
        ("xsel", ["xsel", "--clipboard", "--input"]),
    )
    for name, cmd in commands:
        if not shutil.which(name):
            continue
        try:
            done = subprocess.run(
                cmd,
                input=text,
                text=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=10,
                check=False,
            )
            if done.returncode == 0:
                return name
        except (OSError, subprocess.SubprocessError):
            continue
    raw = text.encode("utf-8")
    if len(raw) <= 100 * 1024 and sys.stdout.isatty():
        encoded = base64.b64encode(raw).decode("ascii")
        try:
            with open("/dev/tty", "w", encoding="ascii") as tty:
                tty.write(f"\033]52;c;{encoded}\a")
                tty.flush()
            return "osc52"
        except OSError:
            return None
    return None


def run_git(root: Path, *args: str) -> subprocess.CompletedProcess:
    return subprocess.run(["git", *args], cwd=root, capture_output=True, text=True, check=False)


def git_rev(root: Path, ref: str) -> str:
    done = run_git(root, "rev-parse", ref)
    return done.stdout.strip() if done.returncode == 0 else ""


def origin_github_url(root: Path) -> str:
    done = run_git(root, "remote", "get-url", "origin")
    return normalize_github_url(done.stdout) if done.returncode == 0 else ""


def ref_shas(root: Path) -> tuple[str, str]:
    code_sha = git_rev(root, "origin/main") or git_rev(root, "HEAD")
    ledger_sha = git_rev(root, "origin/ledger") or git_rev(root, "ledger")
    return code_sha, ledger_sha


def sha_on_origin(root: Path, sha: str) -> bool:
    if not sha:
        return False
    done = run_git(root, "branch", "-r", "--contains", sha)
    if done.returncode != 0:
        return False
    return any(line.strip().startswith("origin/") for line in done.stdout.splitlines())


def covering_tests(root: Path, files: list[str]) -> list[str]:
    clean = [f for f in files if f and not f.startswith(("docs/tasks/", "docs/adr/", "docs/plan/", "docs/decisions/"))]
    if not clean:
        return []
    script = root / "tools" / "pick_tests.py"
    if not script.is_file():
        return []
    try:
        done = subprocess.run(
            [sys.executable, str(script), "--python-modules", f"--files={','.join(clean[:20])}"],
            cwd=root,
            capture_output=True,
            text=True,
            timeout=60,
            check=False,
        )
    except (OSError, subprocess.SubprocessError):
        return []
    if done.returncode != 0:
        return []
    return [line.strip() for line in done.stdout.splitlines() if line.strip()][:12]


def reviewer_rubric(root: Path) -> str:
    path = root / "docs" / "agents" / "types" / "reviewer.md"
    if not path.is_file():
        return ""
    text = path.read_text(encoding="utf-8")
    if text.startswith("---\n"):
        parts = text.split("---\n", 2)
        if len(parts) == 3:
            text = parts[2]
    return text.strip()


def new_run_id() -> str:
    return f"{time.strftime('%Y%m%d-%H%M%S')}-{uuid.uuid4().hex[:6]}"


def advisory_template(run_id: str, targets: list[str]) -> dict:
    return {
        "run_id": run_id,
        "mode": "advisory",
        "targets": targets,
        "reviewer_model": "chatgpt-instant",
        "summary": "",
        "verdict": "comment",
        "findings": [
            {
                "severity": "medium",
                "location": "path/to/file:line",
                "issue": "",
                "suggestion": "",
            }
        ],
        "open_questions": [],
    }


def build_header(run_id: str, mode: str, targets: list[str], repo_url: str, code_sha: str, ledger_sha: str) -> list[str]:
    lines = [
        f"# Indemma External Review Bundle (`{run_id}`)",
        "",
        f"- **Mode:** `{mode}`",
        f"- **Date:** `{time.strftime('%Y-%m-%d %H:%M:%S')}`",
        f"- **Targets:** {', '.join(f'`{t}`' for t in targets)}",
    ]
    if repo_url:
        lines.append(f"- **Repository:** {repo_url}")
    if code_sha:
        lines.append(f"- **Code ref (`main`):** `{code_sha[:12]}`")
    if ledger_sha:
        lines.append(f"- **Records ref (`ledger`):** `{ledger_sha[:12]}`")
    lines.append("")
    return lines


def build_output_contract(run_id: str, mode: str, template_obj: dict) -> list[str]:
    end_marker = MARKER_END_FMT.format(run_id=run_id)
    lines = [
        "## Output Contract",
        "",
        f"Generate a downloadable Markdown file named `review-{run_id}.md` (use your file/Python output tool so nothing truncates in chat).",
        "Include a short human-readable review at the top, followed by the exact marked JSON block below:",
        "",
        f"<!-- INDEMMA-REVIEW-BEGIN:{run_id} -->",
        "```json",
        json.dumps(template_obj, indent=2, ensure_ascii=False),
        "```",
        end_marker,
        "",
        "Rules for your response:",
        "- Never fabricate evidence or pretend to have opened a GitHub link you did not actually fetch.",
        "- State explicitly which claims are based only on the inlined bundle and which files or checks you could not verify.",
    ]
    if mode == "ticket":
        lines.extend([
            "- Keep every ticket key, `scope`, `landed`, `topic`, `ticket`, check key, and `criterion` string exactly unchanged.",
            "- Set every check's `verdict` to `\"pass\"` or `\"fail\"` and provide a non-empty `evidence` string pointing to concrete lines or facts in this bundle.",
            "- Leave a check as `\"fail\"` if the bundled evidence cannot substantiate it.",
        ])
    else:
        lines.extend([
            "- Keep `summary` non-empty and list concrete findings in `findings` with `severity` in `critical|high|medium|low|info`, `location`, and `issue`.",
            "- Set `verdict` to one of `approve`, `comment`, or `changes_requested`.",
        ])
    lines.append("")
    return lines


def review_directory(root: Path, out_dir: Path, run_id: str) -> Path:
    directory = out_dir / run_id
    docs = root / "docs"
    if directory.absolute().is_relative_to(docs.absolute()) or directory.resolve().is_relative_to(docs.resolve()):
        raise ValueError("review output cannot be under docs")
    for name in ("bundle.md", "manifest.json", "ingested.md", "result.json"):
        if (directory / name).is_symlink():
            raise ValueError(f"refusing linked review output: {name}")
    return directory


def write_bundle(
    root: Path,
    out_dir: Path,
    run_id: str,
    mode: str,
    targets: list[str],
    bundle_text: str,
    manifest: dict,
    copy_clip: bool,
) -> dict:
    run_dir = review_directory(root, out_dir, run_id)
    run_dir.mkdir(parents=True, exist_ok=True)
    bundle_path = run_dir / "bundle.md"
    manifest_path = run_dir / "manifest.json"
    bundle_path.write_text(bundle_text, encoding="utf-8")
    manifest_data = {
        "run_id": run_id,
        "mode": mode,
        "targets": targets,
        "created_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "bundle_path": str(bundle_path),
        **manifest,
    }
    manifest_path.write_text(json.dumps(manifest_data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    clipped = copy_to_clipboard(bundle_text) if copy_clip else None
    size_kb = bundle_path.stat().st_size / 1024.0
    print(f"Bundle: {bundle_path} ({size_kb:.1f} KB)")
    print(f"Run ID: {run_id}")
    if copy_clip:
        print(f"Clipboard: copied via {clipped}" if clipped else "Clipboard: unavailable (copy file manually)")
    print(f"Ingest: python3 tools/ext_review.py ingest --run={run_id}")
    return manifest_data


def commit_diff_info(root: Path, sha: str, max_kb: int) -> tuple[str, str, list[str]]:
    if not sha or not git_rev(root, f"{sha}^{{commit}}"):
        return "", "", []
    parents = run_git(root, "rev-list", "--parents", "-n", "1", sha).stdout.split()
    if len(parents) > 2:
        stat = run_git(root, "diff", "--stat", f"{parents[1]}..{sha}").stdout.strip()
        diff_raw = run_git(root, "diff", f"{parents[1]}..{sha}").stdout
        files = [f for f in run_git(root, "diff", "--name-only", f"{parents[1]}..{sha}").stdout.splitlines() if f]
        header = run_git(root, "show", "-s", "--format=fuller", sha).stdout.strip()
        stat = f"{header}\n\n{stat}" if stat else header
    else:
        stat = run_git(root, "show", "--stat", "--format=fuller", sha).stdout.strip()
        diff_raw = run_git(root, "show", "--format=", sha).stdout
        files = [f for f in run_git(root, "diff-tree", "--no-commit-id", "--name-only", "-r", sha).stdout.splitlines() if f]
    diff_text, _ = truncate_bytes(diff_raw, max_kb)
    return stat, diff_text, files


def pack_ticket(root: Path, args: argparse.Namespace) -> dict:
    records.fresh(root)
    rows = {r["id"]: r for r in task_index.load(root)}
    ids = list(args.ids)
    prepared: dict[str, dict] = {}
    if not args.advisory:
        for ident in ids:
            if ident not in rows:
                raise ValueError(f"{ident}: ticket not found (pass --advisory for an informal review)")
            try:
                prepared[ident] = ticket_review.prepare(root, rows[ident])
            except (ValueError, KeyError, OSError) as err:
                raise ValueError(f"{ident}: {err} (pass --advisory for an informal review)") from err
        mode = "ticket"
    else:
        for ident in ids:
            if ident not in rows:
                raise ValueError(f"{ident}: ticket not found")
        mode = "advisory"

    repo_url = origin_github_url(root)
    code_sha, ledger_sha = ref_shas(root)
    run_id = new_run_id()
    lines = build_header(run_id, mode, ids, repo_url, code_sha, ledger_sha)
    rubric = reviewer_rubric(root)
    if rubric:
        lines.extend(["## Reviewer Rubric", "", rubric, ""])

    for ident in ids:
        row = rows[ident]
        ticket_path = root / row["path"]
        ticket_text = ticket_path.read_text(encoding="utf-8") if ticket_path.is_file() else ""
        lines.extend([f"## Ticket `{ident}`", ""])
        ticket_url = github_blob_url(repo_url, code_sha, ledger_sha, row["path"])
        if ticket_url:
            lines.append(f"- Ticket link (`ledger`): {ticket_url}")
        topic_plan = row.get("topic_plan", "")
        if topic_plan and topic_plan != "self":
            topic_url = github_blob_url(repo_url, code_sha, ledger_sha, topic_plan)
            if topic_url:
                lines.append(f"- Topic plan (`ledger`): {topic_url}")
        landed_sha = row.get("landed", "").split()[0] if row.get("landed") else ""
        commit_url = github_commit_url(repo_url, landed_sha) if sha_on_origin(root, landed_sha) else ""
        if commit_url:
            lines.append(f"- Landed commit: {commit_url}")
        lines.extend(["", "### Ticket Record", "", ticket_text.strip(), ""])

        if topic_plan and topic_plan != "self":
            plan_file = root / topic_plan
            if plan_file.is_file():
                topic_section = routes.section(plan_file.read_text(encoding="utf-8"), "Topic acceptance")
                if topic_section:
                    lines.extend(["### Topic Acceptance", "", topic_section, ""])

        if landed_sha:
            stat, diff_text, touched = commit_diff_info(root, landed_sha, args.max_diff_kb)
            if stat:
                lines.extend(["### Landed Commit Stat", "", "```text", stat, "```", ""])
            if touched:
                lines.append("### Touched Files")
                lines.append("")
                file_code_sha = landed_sha if sha_on_origin(root, landed_sha) else code_sha
                for rel in touched[:40]:
                    url = github_blob_url(repo_url, file_code_sha, ledger_sha, rel)
                    lines.append(f"- `{rel}`" + (f" — {url}" if url else ""))
                lines.append("")
                tests = covering_tests(root, touched)
                if tests:
                    lines.extend(["### Covering Python Tests", "", *[f"- `{t}`" for t in tests], ""])
            if diff_text:
                lines.extend(["### Landed Diff", "", "```diff", diff_text.rstrip("\n"), "```", ""])
        else:
            lines.extend(["### Landed Diff", "", "No landed commit SHA recorded for this ticket.", ""])

    template = prepared if mode == "ticket" else advisory_template(run_id, ids)
    lines.extend(build_output_contract(run_id, mode, template))
    manifest = {"code_sha": code_sha, "ledger_sha": ledger_sha, "repo_url": repo_url}
    if mode == "ticket":
        manifest["prepared"] = prepared
    out_dir = Path(args.out) if args.out else default_out_dir()
    return write_bundle(root, out_dir, run_id, mode, ids, "\n".join(lines), manifest, args.copy)


def pack_diff(root: Path, args: argparse.Namespace) -> dict:
    base = args.base
    head = args.head
    base_sha = git_rev(root, f"{base}^{{commit}}")
    head_sha = git_rev(root, f"{head}^{{commit}}")
    if not base_sha:
        raise ValueError(f"base ref not found: {base}")
    if not head_sha:
        raise ValueError(f"head ref not found: {head}")

    repo_url = origin_github_url(root)
    code_sha, ledger_sha = ref_shas(root)
    run_id = new_run_id()
    label = f"{base}..{head}"
    lines = build_header(run_id, "advisory", [label], repo_url, code_sha, ledger_sha)
    if args.title:
        lines.extend([f"**Focus:** {args.title}", ""])
    rubric = reviewer_rubric(root)
    if rubric:
        lines.extend(["## Reviewer Rubric", "", rubric, ""])

    merge_base = run_git(root, "merge-base", base_sha, head_sha).stdout.strip() or base_sha
    pushed = sha_on_origin(root, head_sha) and sha_on_origin(root, merge_base)
    if pushed and repo_url and merge_base != head_sha:
        lines.extend([f"- **Compare link:** {github_compare_url(repo_url, merge_base, head_sha)}", ""])
    elif not pushed:
        lines.extend(["- **Note:** Commit is local-only; push the branch before sharing GitHub links.", ""])

    if merge_base == head_sha:
        log_text = ""
        stat_text = ""
        changed: list[str] = []
        diff_raw = ""
    else:
        log_text = run_git(root, "log", "--oneline", f"{merge_base}..{head_sha}").stdout.strip()
        stat_text = run_git(root, "diff", "--stat", f"{merge_base}..{head_sha}").stdout.strip()
        changed = [f for f in run_git(root, "diff", "--name-only", f"{merge_base}..{head_sha}").stdout.splitlines() if f]
        diff_raw = run_git(root, "diff", f"{merge_base}..{head_sha}").stdout
    diff_text, _ = truncate_bytes(diff_raw, args.max_diff_kb)

    lines.extend(["## Commits", "", "```text", log_text or "(no commits ahead of base)", "```", ""])
    lines.extend(["## Diff Stat", "", "```text", stat_text or "(no differences)", "```", ""])
    if changed:
        lines.extend(["## Changed Files", ""])
        link_sha = head_sha if pushed else ""
        for rel in changed[:50]:
            url = github_blob_url(repo_url, link_sha, ledger_sha, rel) if (link_sha or rel.startswith(LEDGER_PREFIXES) or rel in LEDGER_FILES) else ""
            lines.append(f"- `{rel}`" + (f" — {url}" if url else ""))
        lines.append("")
        tests = covering_tests(root, changed)
        if tests:
            lines.extend(["## Covering Python Tests", "", *[f"- `{t}`" for t in tests], ""])

    lines.extend(["## Diff", "", "```diff", diff_text.rstrip("\n") or "(empty diff)", "```", ""])
    lines.extend(build_output_contract(run_id, "advisory", advisory_template(run_id, [label])))
    manifest = {"code_sha": head_sha, "base_sha": merge_base, "ledger_sha": ledger_sha, "repo_url": repo_url}
    out_dir = Path(args.out) if args.out else default_out_dir()
    return write_bundle(root, out_dir, run_id, "advisory", [label], "\n".join(lines), manifest, args.copy)


def tail_lines(path: Path, count: int) -> str:
    text = path.read_text(encoding="utf-8", errors="replace")
    rows = text.splitlines()
    if len(rows) <= count:
        return "\n".join(rows)
    return "\n".join(rows[-count:])


def is_failure_log(path: Path, tail_count: int) -> bool:
    if path.name == "failed.txt":
        return True
    sample = tail_lines(path, min(tail_count, 250))
    if path.suffix == ".status":
        if re.search(r"\b(FAIL|FAILED|ERROR|KILLED)\b", sample, re.I):
            return True
        if NONZERO_STATUS.search(sample):
            return True
        stripped = sample.strip()
        return stripped.isdigit() and stripped != "0"
    return bool(FAIL_PATTERN.search(sample))


def find_recent_logs(storage_dir: Path, tail_count: int, require_failure: bool) -> list[Path]:
    found: list[tuple[bool, float, Path]] = []
    for sub in ("tmp", "jobs"):
        base = storage_dir / sub
        if not base.is_dir():
            continue
        for dirpath, _, filenames in os.walk(base):
            for name in filenames:
                if name not in LOG_NAMES and not name.endswith(LOG_SUFFIXES):
                    continue
                path = Path(dirpath) / name
                if path.is_symlink():
                    continue
                try:
                    stat = path.stat()
                except OSError:
                    continue
                if stat.st_size <= 0:
                    continue
                try:
                    failed = is_failure_log(path, tail_count)
                except OSError:
                    continue
                if require_failure and not failed:
                    continue
                found.append((not failed, -stat.st_mtime, path))
    found.sort(key=lambda item: (item[0], item[1]))
    return [item[2] for item in found[:3]]


def pack_logs(root: Path, args: argparse.Namespace) -> dict:
    tail_count = max(1, int(args.tail))
    if args.paths:
        selected: list[Path] = []
        for raw in args.paths:
            path = Path(raw)
            if not path.is_file():
                raise ValueError(f"log file not found: {path}")
            selected.append(path)
    else:
        storage_dir = Path(store_paths.storage())
        selected = find_recent_logs(storage_dir, tail_count, args.last_failure)
        if not selected and args.last_failure:
            raise ValueError(f"no failure logs found under {storage_dir}/tmp or {storage_dir}/jobs")
        if not selected:
            raise ValueError(f"no non-empty logs found under {storage_dir}/tmp or {storage_dir}/jobs")

    repo_url = origin_github_url(root)
    code_sha, ledger_sha = ref_shas(root)
    run_id = new_run_id()
    targets = [p.name for p in selected]
    lines = build_header(run_id, "advisory", targets, repo_url, code_sha, ledger_sha)
    lines.extend([
        "## Focus",
        "",
        "Analyze the log excerpt(s) below for the root cause, the failing check or command, and the smallest fix.",
        "",
    ])
    for path in selected:
        content, _ = truncate_bytes(tail_lines(path, tail_count), args.max_diff_kb)
        lines.extend([f"### `{path.name}` (last {tail_count} lines)", "", "```text", content, "```", ""])

    lines.extend(build_output_contract(run_id, "advisory", advisory_template(run_id, targets)))
    manifest = {"code_sha": code_sha, "ledger_sha": ledger_sha, "repo_url": repo_url}
    out_dir = Path(args.out) if args.out else default_out_dir()
    return write_bundle(root, out_dir, run_id, "advisory", targets, "\n".join(lines), manifest, args.copy)


def select_adrs(index_text: str, words: list[str], max_adrs: int) -> list[tuple[str, str, str]]:
    accepted: list[tuple[str, str, str]] = []
    for line in index_text.splitlines():
        match = ADR_ENTRY.match(line.strip())
        if not match:
            continue
        accepted.append((match.group(1), match.group(2), line.strip()))
    if words:
        needles = [w.lower() for w in words]
        chosen = [item for item in accepted if any(n in item[2].lower() for n in needles)]
        return chosen[: max(1, max_adrs)]
    latest = sorted(accepted, key=lambda item: int(item[0]), reverse=True)[: max(1, max_adrs)]
    return sorted(latest, key=lambda item: int(item[0]))


def pack_adr_audit(root: Path, args: argparse.Namespace) -> dict:
    records.fresh(root)
    index_path = root / "docs" / "adr" / "INDEX.md"
    if not index_path.is_file():
        raise ValueError("docs/adr/INDEX.md not found")
    index_text = index_path.read_text(encoding="utf-8")
    selected = select_adrs(index_text, list(args.words), args.max_adrs)
    if not selected:
        raise ValueError(f"no accepted ADRs matched: {', '.join(args.words)}")

    repo_url = origin_github_url(root)
    code_sha, ledger_sha = ref_shas(root)
    run_id = new_run_id()
    targets = [f"ADR-{num}" for num, _, _ in selected]
    lines = build_header(run_id, "advisory", targets, repo_url, code_sha, ledger_sha)
    lines.extend([
        "## Audit Focus",
        "",
        "Compare `AGENTS.md`, `docs/decisions/current-project-decisions.md`, and the ADRs below for:",
        "- Direct contradictions or unlinked partial supersessions.",
        "- Stale references, dead rules, or ambiguous ownership.",
        "- Missing links between standing summaries and accepted ADRs.",
        "",
    ])
    for rel, label in (
        ("AGENTS.md", "AGENTS.md"),
        ("docs/decisions/current-project-decisions.md", "Current Project Decisions"),
    ):
        file = root / rel
        if file.is_file():
            budget = max(20, args.max_diff_kb // 2) if rel.startswith("docs/") else args.max_diff_kb
            body, _ = truncate_bytes(file.read_text(encoding="utf-8"), budget)
            url = github_blob_url(repo_url, code_sha, ledger_sha, rel)
            lines.extend([f"## {label}" + (f" ({url})" if url else ""), "", body.strip(), ""])

    index_url = github_blob_url(repo_url, code_sha, ledger_sha, "docs/adr/INDEX.md")
    if index_url:
        lines.extend([f"- ADR index (`ledger`): {index_url}", ""])

    for num, filename, entry_line in selected:
        rel = f"docs/adr/{filename}"
        adr_file = root / rel
        url = github_blob_url(repo_url, code_sha, ledger_sha, rel)
        lines.extend([f"## ADR {num}", "", f"- {entry_line}"])
        if url:
            lines.append(f"- Link (`ledger`): {url}")
        if adr_file.is_file():
            body, _ = truncate_bytes(adr_file.read_text(encoding="utf-8"), max(12, args.max_diff_kb))
            lines.extend(["", body.strip()])
        lines.append("")

    lines.extend(build_output_contract(run_id, "advisory", advisory_template(run_id, targets)))
    manifest = {"code_sha": code_sha, "ledger_sha": ledger_sha, "repo_url": repo_url}
    out_dir = Path(args.out) if args.out else default_out_dir()
    return write_bundle(root, out_dir, run_id, "advisory", targets, "\n".join(lines), manifest, args.copy)


def extract_marked_payload(text: str, expected_run: str | None = None) -> tuple[str, object]:
    normalized = text.replace("\r\n", "\n").replace("\r", "\n")
    matched = None
    for candidate in MARKER_BEGIN.finditer(normalized):
        if expected_run is None or candidate.group(1) == expected_run:
            matched = candidate
            break
    if matched is None:
        if expected_run:
            raise ValueError(f"no INDEMMA-REVIEW-BEGIN marker found for run {expected_run}")
        raise ValueError("no INDEMMA-REVIEW-BEGIN marker found")
    run_id = matched.group(1)
    end_marker = MARKER_END_FMT.format(run_id=run_id)
    end_pos = normalized.find(end_marker, matched.end())
    if end_pos == -1:
        raise ValueError(f"missing closing marker {end_marker}")
    interior = normalized[matched.end():end_pos].strip()
    fence = FENCE_RE.fullmatch(interior)
    raw_json = fence.group(1).strip() if fence else interior
    try:
        payload = json.loads(raw_json)
    except json.JSONDecodeError as err:
        raise ValueError(f"invalid JSON inside markers for run {run_id}: {err}") from err
    if isinstance(payload, dict) and payload.get("run_id", run_id) != run_id:
        raise ValueError("payload run_id does not match the review markers")
    return run_id, payload


def find_latest_marked(dirs: list[Path], expected_run: str | None = None) -> Path:
    candidates: list[tuple[float, Path]] = []
    for folder in dirs:
        if not folder.is_dir():
            continue
        for path in folder.glob("*.md"):
            if not path.is_file():
                continue
            try:
                candidates.append((path.stat().st_mtime, path))
            except OSError:
                continue
    candidates.sort(key=lambda item: item[0], reverse=True)
    for _, path in candidates:
        try:
            text = path.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        for match in MARKER_BEGIN.finditer(text):
            if expected_run is None or match.group(1) == expected_run:
                return path
    searched = ", ".join(str(d) for d in dirs) or "(none)"
    target = f" for run {expected_run}" if expected_run else ""
    raise ValueError(f"no marked review .md file{target} found in: {searched}")


def validate_formal(prepared: dict, payload: object) -> list[str]:
    if not isinstance(payload, dict) or not payload:
        raise ValueError("formal review payload must be a non-empty JSON object")
    if set(payload) != set(prepared):
        raise ValueError(f"ticket mismatch: expected {sorted(prepared)}, got {sorted(payload)}")
    lines: list[str] = []
    for ident, expected in prepared.items():
        result = payload.get(ident)
        if not isinstance(result, dict):
            raise ValueError(f"{ident}: review entry must be an object")
        for key in ("scope", "landed", "topic", "ticket"):
            if result.get(key) != expected[key]:
                raise ValueError(f"{ident}: stale or altered field '{key}'")
        checks = result.get("checks")
        if not isinstance(checks, dict) or set(checks) != set(expected["checks"]):
            raise ValueError(f"{ident}: review must contain exact check keys {sorted(expected['checks'])}")
        passed = 0
        failed_lines: list[str] = []
        for check_key, exp_check in expected["checks"].items():
            item = checks.get(check_key)
            if not isinstance(item, dict):
                raise ValueError(f"{ident} {check_key}: check entry must be an object")
            if item.get("criterion") != exp_check["criterion"]:
                raise ValueError(f"{ident} {check_key}: criterion text was altered")
            verdict = item.get("verdict")
            evidence = item.get("evidence")
            if verdict not in ("pass", "fail"):
                raise ValueError(f"{ident} {check_key}: verdict must be 'pass' or 'fail'")
            if not isinstance(evidence, str) or not evidence.strip():
                raise ValueError(f"{ident} {check_key}: evidence must be a non-empty string")
            if verdict == "pass":
                passed += 1
            else:
                preview = " ".join(evidence.split())[:120]
                failed_lines.append(f"  - FAIL {check_key}: {preview}")
        lines.append(f"{ident}: {passed} pass, {len(failed_lines)} fail (of {len(checks)})")
        lines.extend(failed_lines)
    return lines


def validate_advisory(payload: object) -> list[str]:
    if not isinstance(payload, dict):
        raise ValueError("advisory payload must be a JSON object")
    summary = payload.get("summary")
    findings = payload.get("findings")
    if not isinstance(summary, str) or not summary.strip():
        raise ValueError("advisory payload requires a non-empty 'summary' string")
    if not isinstance(findings, list):
        raise ValueError("advisory payload requires a 'findings' list")
    cleaned: list[dict] = []
    for idx, item in enumerate(findings):
        if not isinstance(item, dict):
            raise ValueError(f"findings[{idx}] must be an object")
        for key in ("severity", "location", "issue"):
            if not isinstance(item.get(key), str) or not item[key].strip():
                raise ValueError(f"findings[{idx}] requires non-empty '{key}'")
        cleaned.append(item)
    verdict = payload.get("verdict", "comment")
    lines = [f"Verdict: {verdict}", f"Summary: {summary.strip()}"]
    grouped: dict[str, list[dict]] = {s: [] for s in SEVERITIES}
    other: list[dict] = []
    for item in cleaned:
        sev = item["severity"].lower()
        if sev in grouped:
            grouped[sev].append(item)
        else:
            other.append(item)
    for sev in SEVERITIES:
        if not grouped[sev]:
            continue
        lines.append(f"[{sev}]")
        for item in grouped[sev]:
            suggestion = item.get("suggestion", "")
            tail = f" -> {suggestion.strip()}" if isinstance(suggestion, str) and suggestion.strip() else ""
            lines.append(f"  - {item['location'].strip()}: {item['issue'].strip()}{tail}")
    if other:
        lines.append("[other]")
        for item in other:
            lines.append(f"  - {item['location'].strip()}: {item['issue'].strip()}")
    questions = payload.get("open_questions")
    if isinstance(questions, list) and questions:
        lines.append("Open questions:")
        for q in questions:
            if str(q).strip():
                lines.append(f"  - {str(q).strip()}")
    return lines


def cmd_ingest(root: Path, args: argparse.Namespace) -> int:
    out_dir = Path(args.out) if args.out else default_out_dir()
    if args.file:
        source = Path(args.file)
        if not source.is_file():
            raise ValueError(f"review file not found: {source}")
    else:
        dirs = [Path(args.from_dir)] if args.from_dir else default_download_dirs()
        source = find_latest_marked(dirs, args.run)

    raw_text = source.read_text(encoding="utf-8", errors="replace")
    run_id, payload = extract_marked_payload(raw_text, args.run)
    run_dir = review_directory(root, out_dir, run_id)
    manifest_path = run_dir / "manifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8")) if manifest_path.is_file() else {}
    if manifest.get("run_id", run_id) != run_id:
        raise ValueError("manifest run_id does not match the review markers")
    mode = manifest.get("mode", "advisory")

    if mode == "ticket":
        prepared = manifest.get("prepared")
        if not isinstance(prepared, dict) or not prepared:
            raise ValueError(f"run {run_id}: manifest is missing prepared ticket templates")
        summary_lines = validate_formal(prepared, payload)
        run_dir.mkdir(parents=True, exist_ok=True)
        ingested_md = run_dir / "ingested.md"
        result_json = run_dir / "result.json"
        ingested_md.write_text(raw_text, encoding="utf-8")
        result_json.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Ingested formal review {run_id} from {source}")
        print("\n".join(summary_lines))
        if not args.apply:
            print(
                "Not applied yet. Review the verdicts above, then run:\n"
                f"  python3 tools/ext_review.py ingest {ingested_md} --apply "
                f"--model={args.model} --reviewer={args.reviewer}"
            )
            return 0
        records.fresh(root)
        with records.write(f"ext_review.py apply {run_id}", root):
            rows = {r["id"]: r for r in task_index.load(root)}
            applied = ticket_review.apply(root, rows, payload, model=args.model, reviewer=args.reviewer)
        manifest["applied_at"] = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
        manifest["applied_model"] = args.model
        manifest["applied_reviewer"] = args.reviewer
        manifest["applied_results"] = applied
        manifest_path.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print("Applied:")
        for line in applied:
            print(f"  {line}")
        return 0

    if args.apply:
        raise ValueError("--apply only applies to formal ticket runs")
    summary_lines = validate_advisory(payload)
    run_dir.mkdir(parents=True, exist_ok=True)
    ingested_md = run_dir / "ingested.md"
    result_json = run_dir / "result.json"
    ingested_md.write_text(raw_text, encoding="utf-8")
    result_json.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Ingested advisory review {run_id} from {source}")
    print("\n".join(summary_lines))
    print(f"Saved: {ingested_md}")
    return 0


def cmd_list(args: argparse.Namespace) -> int:
    out_dir = Path(args.out) if args.out else default_out_dir()
    if not out_dir.is_dir():
        print("No external review runs yet.")
        return 0
    runs: list[tuple[str, dict, Path]] = []
    for entry in out_dir.iterdir():
        manifest_path = entry / "manifest.json"
        if not entry.is_dir() or not manifest_path.is_file():
            continue
        try:
            data = json.loads(manifest_path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            continue
        runs.append((data.get("run_id", entry.name), data, entry))
    runs.sort(key=lambda item: item[0], reverse=True)
    if not runs:
        print("No external review runs yet.")
        return 0
    for run_id, data, entry in runs[: max(1, int(args.limit))]:
        if data.get("applied_at"):
            state = "applied"
        elif (entry / "result.json").is_file():
            state = "ingested"
        else:
            state = "packed"
        targets = ",".join(data.get("targets") or [])
        print(f"{run_id}\t{data.get('mode', '?')}\t{state}\t{targets}\t{entry / 'bundle.md'}")
    return 0


def propose_candidates(root: Path, args: argparse.Namespace) -> tuple[list[str], list[str]]:
    if args.branch:
        stat = run_git(root, "diff", "--stat", f"{args.base}..{args.branch}").stdout.strip()
        cmd = f"python3 tools/ext_review.py pack diff {args.base} {args.branch}"
        lines = [f"Branch review candidate: {args.base}..{args.branch} (advisory)", f"Command: {cmd}"]
        if stat:
            lines.extend(["", stat])
        return [args.branch], lines

    records.fresh(root)
    rows_list = task_index.load(root)
    rows = {r["id"]: r for r in rows_list}
    selected: list[dict] = []
    if args.ids:
        for ident in args.ids:
            if ident not in rows:
                raise ValueError(f"{ident}: ticket not found")
            selected.append(rows[ident])
    else:
        for row in routes.waiting(rows_list):
            if "visual" in (row.get("verification") or {}):
                continue
            selected.append(row)

    entries: list[tuple[bool, dict, str]] = []
    for row in selected:
        try:
            ticket_review.prepare(root, row)
            entries.append((True, row, "formal-ready"))
        except (ValueError, KeyError, OSError) as err:
            entries.append((False, row, str(err)))
    entries.sort(key=lambda item: (not item[0], item[1]["id"]))
    entries = entries[: max(1, int(args.limit))]

    lines: list[str] = []
    labels: list[str] = []
    if not entries:
        lines.append("No non-visual waiting tickets found.")
    for formal, row, note in entries:
        ident = row["id"]
        labels.append(ident)
        title = row.get("title", "").strip()
        heading = title if title.startswith(ident) else f"{ident}: {title}"
        visual = "visual" in (row.get("verification") or {})
        caveat = " (caveat: visual ticket; attach screenshots if asking externally)" if visual else ""
        if formal:
            cmd = f"python3 tools/ext_review.py pack ticket {ident}"
            lines.append(f"- {heading} [formal-ready]{caveat}")
            lines.append(f"  pack: {cmd}")
        else:
            cmd = f"python3 tools/ext_review.py pack ticket {ident} --advisory"
            lines.append(f"- {heading} [advisory: {note}]{caveat}")
            lines.append(f"  pack: {cmd}")
    lines.append("- Doc audit option: python3 tools/ext_review.py pack adr-audit")
    return labels, lines


def cmd_propose(root: Path, args: argparse.Namespace) -> int:
    labels, lines = propose_candidates(root, args)
    print("Proposed third-party review candidates (ask the user first; never block if away):")
    print("\n".join(lines))
    if args.ask:
        summary = ", ".join(labels[:5]) if labels else "an ADR/doc audit"
        question = (
            f"May I pack a third-party review bundle (e.g. ChatGPT Instant) for {summary}? "
            "No work is blocked if you are away; we will keep local queues moving."
        )
        cmd = [
            sys.executable,
            str(root / "tools" / "status.py"),
            "ask",
            "--to=user",
            f"--topic={args.topic}",
            "--options=Pack bundle for ChatGPT Instant|Use local reviewer instead|Skip for now",
            question,
        ]
        done = subprocess.run(cmd, cwd=root, capture_output=True, text=True, check=False)
        if done.stdout.strip():
            print(done.stdout.strip())
        if done.returncode != 0:
            raise ValueError(done.stderr.strip() or f"status.py ask exited {done.returncode}")
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Pack and ingest external review bundles.")
    sub = parser.add_subparsers(dest="command", required=True)

    pack = sub.add_parser("pack")
    pack_sub = pack.add_subparsers(dest="mode", required=True)

    def add_pack_common(p: argparse.ArgumentParser) -> None:
        p.add_argument("--out", default=None)
        p.add_argument("--copy", action="store_true")
        p.add_argument("--max-diff-kb", type=int, default=80)

    p_ticket = pack_sub.add_parser("ticket")
    p_ticket.add_argument("ids", nargs="+")
    p_ticket.add_argument("--advisory", action="store_true")
    add_pack_common(p_ticket)

    p_diff = pack_sub.add_parser("diff")
    p_diff.add_argument("base", nargs="?", default="origin/main")
    p_diff.add_argument("head", nargs="?", default="HEAD")
    p_diff.add_argument("--title", default="")
    add_pack_common(p_diff)

    p_logs = pack_sub.add_parser("logs")
    p_logs.add_argument("paths", nargs="*")
    p_logs.add_argument("--last-failure", action="store_true")
    p_logs.add_argument("--tail", type=int, default=250)
    add_pack_common(p_logs)

    p_adr = pack_sub.add_parser("adr-audit")
    p_adr.add_argument("words", nargs="*")
    p_adr.add_argument("--max-adrs", type=int, default=15)
    add_pack_common(p_adr)

    ingest = sub.add_parser("ingest")
    ingest.add_argument("file", nargs="?", default=None)
    ingest.add_argument("--run", default=None)
    ingest.add_argument("--from", dest="from_dir", default=None)
    ingest.add_argument("--apply", action="store_true")
    ingest.add_argument("--model", default="chatgpt-instant")
    ingest.add_argument("--reviewer", default="external:chatgpt-instant")
    ingest.add_argument("--out", default=None)

    listing = sub.add_parser("list")
    listing.add_argument("--out", default=None)
    listing.add_argument("--limit", type=int, default=20)

    propose = sub.add_parser("propose")
    propose.add_argument("ids", nargs="*")
    propose.add_argument("--branch", default=None)
    propose.add_argument("--base", default="origin/main")
    propose.add_argument("--limit", type=int, default=5)
    propose.add_argument("--ask", action="store_true")
    propose.add_argument("--topic", default="Session workflow")

    return parser


def main(argv: list[str] | None = None, root: Path = ROOT) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    try:
        if args.command == "pack":
            if args.mode == "ticket":
                pack_ticket(root, args)
            elif args.mode == "diff":
                pack_diff(root, args)
            elif args.mode == "logs":
                pack_logs(root, args)
            else:
                pack_adr_audit(root, args)
            return 0
        if args.command == "ingest":
            return cmd_ingest(root, args)
        if args.command == "list":
            return cmd_list(args)
        if args.command == "propose":
            return cmd_propose(root, args)
    except (ValueError, KeyError, OSError) as err:
        print(f"ext_review: {err}", file=sys.stderr)
        return 1
    return 2


if __name__ == "__main__":
    sys.exit(main())
