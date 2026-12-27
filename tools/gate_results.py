#!/usr/bin/env python3
"""Store main's results, record a gate's verdict, and check its evidence for landing."""

from __future__ import annotations

import argparse
import fcntl
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from bake.shared.paths import ROOT as REPO_ROOT  # noqa: E402

ROOT = Path(REPO_ROOT)


def git(*args: str, root: Path | None = None) -> str:
    done = subprocess.run(["git", *args], cwd=root or ROOT, capture_output=True, text=True)
    return done.stdout.strip() if done.returncode == 0 else ""


def storage() -> Path:
    if os.environ.get("MUME_GATE_STORAGE"):
        return Path(os.environ["MUME_GATE_STORAGE"])
    common = Path(git("rev-parse", "--path-format=absolute", "--git-common-dir"))
    return common.parent.parent / "storage" / "gate-results"


def records(root: Path | None = None) -> Path:
    return Path(git("rev-parse", "--path-format=absolute", "--git-common-dir", root=root)) / "gate-results"


def record_path(head: str, root: Path | None = None) -> Path:
    return records(root) / f"{head}.json"


def resolve(rev: str | None, default: str) -> str:
    sha = git("rev-parse", "--verify", "-q", rev or default)
    if not sha:
        sys.exit(f"gate_results: cannot resolve {rev or default}")
    return sha


def skipped(words: list[str]) -> bool:
    return words[3:4] == ["SKIPPED"] and words[1] == "0"


def skipped_names(text: str) -> list[str]:
    return sorted(words[0] for words in map(str.split, text.splitlines()) if skipped(words))


def parse(text: str) -> dict[str, int]:
    verdicts: dict[str, int] = {}
    for line in text.splitlines():
        words = line.split()
        if len(words) >= 2 and words[1].lstrip("-").isdigit() and not skipped(words):
            verdicts[words[0]] = int(words[1])
    return verdicts


def reds_of(verdicts: dict[str, int]) -> list[str]:
    return sorted(n for n, code in verdicts.items() if code not in (0, 75))


def check_name(line: str) -> str:
    text = line.split("FAILED CHECK:", 1)[1] if "FAILED CHECK:" in line else line.split(":", 1)[1]
    return text.strip().split(": ", 1)[0].strip()


PYTHON_SUITE = "python_unittests"
FAILED_MODULES = "=== FAILED modules:"


def checks_of(results: Path | None, names: list[str]) -> dict[str, list[str]]:
    """{test: its failing checks' names} of the reds `names`, read from each test's log beside `results` (tests/run_all.sh writes
    NAME.log there; tools/py_tests.sh NAME.py.log): a Godot check's "FAILED CHECK: <name>: <numbers>", a Python test's "FAIL: <test>" or
    "ERROR: <test>", and of the whole Python suite its failed modules too. A test whose log is missing is left out."""
    out: dict[str, list[str]] = {}
    if results is None:
        return out
    for name in names:
        log = next((folder / f"{name}{suffix}" for folder in (results.parent, results.parent / "tests", results.parent / "python")
                    for suffix in (".log", ".py.log") if (folder / f"{name}{suffix}").is_file()), None)
        if log is None:
            continue
        lines = log.read_text(errors="replace").splitlines()
        found = {check_name(line) for line in lines if "FAILED CHECK:" in line}
        if log.name.endswith(".py.log"):
            found |= {check_name(line) for line in lines if line.startswith(("FAIL: ", "ERROR: "))}
        if name == PYTHON_SUITE:
            found |= {check_name(line) for line in lines if re.match(r"(FAIL|ERROR): \S+ \(", line)}
        if FAILED_MODULES in lines:
            found |= {line for line in lines[lines.index(FAILED_MODULES) + 1:] if re.fullmatch(r"test_\w+\.py", line)}
        out[name] = sorted(found)
    return out


def main_file(sha: str) -> Path:
    return storage() / "main" / f"{sha}.json"


TEXT_ENTRIES = ("docs", ".claude", ".agents", "skills", "AGENTS.md", "CHANGELOG.md", "CLAUDE.md", "CONTEXT.md", "README.md")
ANCESTORS = 200


def tree_key(sha: str) -> str:
    """The key of what commit `sha` gives a map-tier run: its top tree's entries but TEXT_ENTRIES (each a blob or tree id)."""
    lines = [line for line in git("ls-tree", sha).splitlines() if line.split("\t", 1)[-1] not in TEXT_ENTRIES]
    return hashlib.sha256("\n".join(lines).encode()).hexdigest()[:20] if lines else ""


def key_file(key: str) -> Path:
    return storage() / "main" / f"key-{key}.json"


def publish(path: Path, body: str) -> None:
    with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as handle:
        staged = Path(handle.name)
        try:
            handle.write(body)
            handle.close()
            staged.replace(path)
        finally:
            staged.unlink(missing_ok=True)


def put_main(sha: str, text: str, tier: str = "map", results: Path | None = None) -> Path:
    verdicts = parse(text)
    path = main_file(sha)
    path.parent.mkdir(parents=True, exist_ok=True)
    key = tree_key(sha)
    body = json.dumps({"sha": sha, "key": key, "tier": tier, "recorded": int(time.time()), "tests": len(verdicts),
                       "skipped": skipped_names(text), "reds": reds_of(verdicts), "failed_checks": checks_of(results, reds_of(verdicts)), "verdicts": verdicts}, indent=1) + "\n"
    publish(path, body)
    if key:
        publish(key_file(key), body)
    return path


def same_tree_main(sha: str) -> Path | None:
    if not sha:
        return None
    if main_file(sha).is_file():
        return main_file(sha)
    key = tree_key(sha)
    return key_file(key) if key and key_file(key).is_file() else None


def find_main(sha: str) -> tuple[Path | None, str]:
    """main's stored result for `sha`: (its file, how it was found: "" exact, "by key ..." or "nearest ancestor ..."), or (None, "")."""
    if main_file(sha).is_file():
        return main_file(sha), ""
    key = tree_key(sha)
    if key and key_file(key).is_file():
        stored = json.loads(key_file(key).read_text()).get("sha", "")
        return key_file(key), f"by key (the result of {stored[:9]}, the same tree but text)"
    for back, older in enumerate(git("rev-list", "--first-parent", f"--max-count={ANCESTORS}", sha).split()[1:], 1):
        if main_file(older).is_file():
            return main_file(older), f"nearest stored ancestor {older[:9]}, {back} commit(s) back: reds main gained since count as new"
        older_key = tree_key(older)
        if older_key and key_file(older_key).is_file():
            return key_file(older_key), f"nearest stored ancestor {older[:9]} (by key), {back} commit(s) back: reds main gained since count as new"
    return None, ""


def compare(sha: str, text: str, results: Path | None = None) -> tuple[bool, list[str], list[str], dict]:
    verdicts = parse(text)
    reds = reds_of(verdicts)
    path = same_tree_main(sha)
    if path is None:
        return False, reds, [], {}
    stored = json.loads(path.read_text())
    main_reds = set(stored["reds"])
    main_checks = stored.get("failed_checks") or {}
    candidates = [name for name in reds if name in main_reds and name != "scripts_compile_smoke"
                  and verdicts[name] not in (124, 129, 130, 137, 143)]
    here = checks_of(results, candidates)
    changed = {name: {"main": main_checks[name], "here": here[name]} for name in sorted(here)
               if name in main_checks and main_checks[name] != here[name]}
    shared = [name for name in candidates if name not in changed]
    return True, [name for name in reds if name not in main_reds], shared, changed


def tests_new_to_main(head: str, base: str, names: list[str]) -> list[str]:
    new = []
    for name in names:
        stem = name.split("@")[0].removeprefix("tests.").removesuffix(".py")
        paths = (f"tests/{stem}.gd", f"tests/{stem}.py")
        if any(git("ls-tree", head, "--", path) for path in paths) and not any(
                git("ls-tree", base, "--", path) for path in paths):
            new.append(name)
    return new


def unresolved_reds(record: dict) -> list[str]:
    reds = set(record.get("reds") or [])
    known = record.get("main_known")
    shared = set(record.get("shared_reds") or []) if known else set()
    waiting = set(record.get("bake_reds" if known else "own_reds") or [])
    unresolved = sorted(reds - shared - waiting)
    if not unresolved:
        return []
    if not known:
        return ["no stored result of main at the branch base for: " + ", ".join(unresolved)]
    lines = []
    changed = record.get("changed_reds") or {}
    for name in unresolved:
        if name in changed:
            both = changed[name]
            lines.append(f"{name} is red on main for other checks (main: {', '.join(both['main']) or 'none named'}, "
                         f"here: {', '.join(both['here']) or 'none named'})")
    other = [name for name in unresolved if name not in changed]
    if other:
        lines.append("red(s) main does not share: " + ", ".join(other))
    return lines


def accepted(record: dict, since: int = 0, phase: str = "", *, handover: bool = False) -> tuple[bool, list[str]]:
    if int(record.get("recorded") or 0) < since:
        return False, ["the gate record is older than this gate"]
    if phase:
        if record.get("phase") != phase or record.get("named"):
            return False, [f"the record does not cover the {phase} gate phase"]
    elif record.get("kind") == "worker":
        if not handover or record.get("named") or record.get("phase"):
            return False, ["a worker gate covers handover only. Run the landing with --gate"]
    elif record.get("full_gate") is not True:
        return False, ["the record is not a full gate"]
    if record.get("dirty"):
        return False, ["the gate ran on a dirty tree"]
    reasons = unresolved_reds(record)
    if record.get("sandbox_skipped"):
        reasons.append("tests did not run here (must pass on arch): " + ", ".join(record["sandbox_skipped"]))
    if record.get("checks_failed"):
        reasons.append("a gate check failed: " + (", ".join(record.get("bad_checks") or []) or "unnamed"))
    if record.get("status") != 0 or reasons:
        return False, reasons or [f"the gate failed (status {record.get('status')})"]
    main = str(record.get("main") or "")[:9]
    return True, [f"ACCEPTED shared red: {name} (main {main})" for name in record.get("shared_reds", [])]


def gate_verdict(record: dict) -> str:
    status = record.get("status")
    if status == 75:
        return "NOSLOT"
    if status == 5:
        return "NOTREADY"
    if status != 0:
        return "FAILED"
    if record.get("sandbox_skipped"):
        return "PARTIAL"
    return "PASSED"


def gate_summary(record: dict, wall: int) -> str:
    verdict = gate_verdict(record)
    if verdict == "NOSLOT":
        return f"NO SLOT in {wall} s (not a failure: no Godot slot came; run it again)"
    if verdict == "NOTREADY":
        return f"NOT READY in {wall} s (not a failure: the worktree lacks what the tests need; tools/worktree_setup.sh)"
    if verdict == "FAILED":
        checks = record.get("bad_checks") or []
        return f"FAILED in {wall} s" + (f" (failed checks: {', '.join(checks)})" if checks else "")
    waiting = record["bake_reds"]
    bake = f", {len(waiting)} waiting for the bake ({' '.join(waiting)})" if waiting else ""
    if waiting or record["needs_bake"]:
        bake += "; needs a bake (the package bakes)"
    if verdict == "PARTIAL":
        skipped = record.get("sandbox_skipped") or []
        return f"PARTIAL in {wall} s{bake}, {len(skipped)} not run ({' '.join(skipped)}; must pass on arch)"
    return f"PASSED in {wall} s{bake}"


def python_reds(output: Path) -> list[str]:
    names = set()
    for name in ("failed.txt", "noslot.txt"):
        path = output.parent / "python" / name
        if path.is_file():
            names.update(path.read_text().split())
    return sorted(names)


def python_skipped(output: Path) -> set[str]:
    path = output.parent / "python" / "skipped.txt"
    return set(path.read_text().split()) if path.is_file() else set()


def python_sandbox_skipped(output: Path) -> set[str]:
    path = output.parent / "python" / "nosandbox.txt"
    return set(path.read_text().split()) if path.is_file() else set()


def python_passes(output: Path) -> set[str]:
    selection = output.parent / "python-modules.txt"
    if not selection.is_file():
        return set()
    selected = {name.removeprefix("tests.") + ".py" for name in selection.read_text().splitlines()}
    folder = output.parent / "python"
    timed = folder / "times.txt"
    passed = set()
    if timed.is_file():
        for line in timed.read_text().splitlines():
            fields = line.split()
            if len(fields) == 2 and fields[0].isdigit():
                passed.add(fields[1])
    for name in ("python", "python-godot"):
        reused = output.parent / name / "reused.txt"
        if reused.is_file():
            passed.update(reused.read_text().splitlines())
    return passed.intersection(selected).difference(python_reds(output), python_skipped(output), python_sandbox_skipped(output))


def record_gate(args: argparse.Namespace) -> Path:
    head = resolve(args.head, "HEAD")
    results = Path(args.results_opt or args.results) if args.results_opt or args.results else None
    content = results.read_text() if results else ""
    verdicts = parse(content)
    main_ref = "origin/main" if args.main is None else args.main
    base = git("merge-base", main_ref, head) if main_ref else ""
    known, new, shared, changed = compare(base, content, results)
    bake_reds = sorted(set(args.bake_reds.split()))
    reds = reds_of(verdicts)
    named = args.named.split()
    passed = {name for name, code in verdicts.items() if code == 0}
    skipped_tests = set(skipped_names(content))
    sandbox_skipped = set()
    if args.output:
        skipped_tests.update(python_skipped(Path(args.output)))
        sandbox_skipped.update(python_sandbox_skipped(Path(args.output)))
    if args.output and not args.dirty and (named or not args.checks_failed) and not args.phase:
        passed.update(python_passes(Path(args.output)))
    record = {
        "head": head, "branch": git("rev-parse", "--abbrev-ref", "HEAD"), "kind": args.kind, "status": args.status,
        "line": args.line, "dirty": args.dirty, "main": base, "main_known": known, "recorded": int(time.time()),
        "skipped": sorted(skipped_tests), "sandbox_skipped": sorted(sandbox_skipped),
        "needs_machine": "arch" if sandbox_skipped else "",
        "reds": reds, "not_run": sorted(name for name, code in verdicts.items() if code == 75), "passed": sorted(passed),
        "new_reds": [name for name in new if name not in bake_reds], "shared_reds": shared, "changed_reds": changed,
        "failed_checks": checks_of(results, reds), "needs_bake": args.needs_bake, "bake_reds": bake_reds,
        "own_reds": tests_new_to_main(head, base, bake_reds) if base and args.needs_bake else [],
        "checks_failed": bool(args.checks_failed), "bad_checks": args.bad_checks.split(), "full_gate": args.kind != "worker" and not named and not args.phase,
        "named": named, "phase": args.phase, "python_reds": python_reds(Path(args.output)) if args.output else [],
    }
    faults = unresolved_reds(record)
    if args.status == 0 and (faults or args.checks_failed):
        record["status"] = 1
    elif (args.status == 1 and not args.checks_failed and reds and not faults and 75 not in verdicts.values()
          and (not args.dirty or set(reds) <= set(bake_reds))):
        record["status"] = 0
    record["red_faults"] = faults
    record["verdict"] = gate_verdict(record)
    if args.wall is not None:
        record["summary"] = gate_summary(record, args.wall)
        record["line"] = "; ".join(filter(None, (args.line, record["summary"])))
    path = record_path(head)
    path.parent.mkdir(parents=True, exist_ok=True)
    body = json.dumps(record, indent=1) + "\n"
    if args.output:
        publish(Path(args.output), body)
    publish(path, body)
    kept = path.parent / "kept" / f"{head}-{time.time_ns()}.json"
    kept.parent.mkdir(exist_ok=True)
    publish(kept, body)
    if shared:
        main_red_alarm(base, shared, complete=False)
    return path


def first_red(sha: str, test: str) -> tuple[str, str]:
    """(the oldest stored main result, first-parent from `sha`, in an unbroken run of results where `test` is red; the newest stored
    result before it where it passed, or ""). The landing that turned it red lies after the second and at or before the first."""
    oldest, green = sha, ""
    for older in git("rev-list", "--first-parent", f"--max-count={ANCESTORS}", sha).split():
        if not main_file(older).is_file():
            continue
        result = json.loads(main_file(older).read_text())
        if test in result.get("skipped", []):
            continue
        if test in result.get("reds", []):
            oldest = older
        else:
            green = older
            break
    return oldest, green


def main_red_alarm(sha: str, reds: list[str], complete: bool) -> list[str]:
    """"Main is red" (the coordinator, 2026-11-29): one board message per test newly found red on main, naming the landing that first
    turned it red; once per red until it is green again (<storage>/gate-results/main-reds.json). `complete`: `reds` is a whole stored
    main result (main-put), so a known red missing from it is green again and forgotten; a gate's shared reds (record) only add.
    Never blocks: any trouble is a line on stderr. Returns the lines posted."""
    posted = []
    try:
        import status_messages
        state_path = storage() / "main-reds.json"
        state_path.parent.mkdir(parents=True, exist_ok=True)
        with state_path.with_suffix(".lock").open("a") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            state = json.loads(state_path.read_text()) if state_path.is_file() else {}
            if complete:
                omitted = json.loads(main_file(sha).read_text()).get("skipped", []) if main_file(sha).is_file() else []
                state = {name: entry for name, entry in state.items() if name in reds or name in omitted}
            for test in sorted(set(reds) - set(state)):
                oldest, green = first_red(sha, test)
                subject = git("log", "-1", "--format=%s", oldest)[:90]
                where = (f"first red at {oldest[:9]} ({subject})" + (f", last green {green[:9]}" if green
                         else f", no green result stored in the last {ANCESTORS} commits"))
                line = f"coordinator: MAIN IS RED: {test} fails on main {sha[:9]}; {where}. (tools/gate_results.py, once until green)"
                if status_messages.notify("gate", line, root=ROOT):
                    state[test] = {"since": oldest, "seen": sha, "posted": int(time.time())}
                    posted.append(line)
            publish(state_path, json.dumps(state, indent=1, sort_keys=True) + "\n")
    except Exception as error:  # noqa: BLE001
        print(f"gate_results: main red alarm skipped: {error}", file=sys.stderr)
    return posted


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("command", choices=["main-put", "main-get", "compare", "record", "show", "accept"])
    parser.add_argument("results", nargs="?")
    parser.add_argument("--results", dest="results_opt")
    parser.add_argument("--sha")
    parser.add_argument("--tier", default="map")
    parser.add_argument("--head")
    parser.add_argument("--kind", default="manual")
    parser.add_argument("--status", type=int, default=0)
    parser.add_argument("--line", default="")
    parser.add_argument("--main")
    parser.add_argument("--dirty", action="store_true")
    parser.add_argument("--needs-bake", default="")
    parser.add_argument("--bake-reds", default="")
    parser.add_argument("--checks-failed", type=int, default=1)
    parser.add_argument("--bad-checks", default="")
    parser.add_argument("--since", type=int, default=0)
    parser.add_argument("--named", default="")
    parser.add_argument("--phase", choices=("", "before", "after"), default="")
    parser.add_argument("--wall", type=int)
    parser.add_argument("--output")
    parser.add_argument("--record", dest="record_path")
    args = parser.parse_args()
    if args.command == "main-put":
        if not args.results or not args.sha:
            sys.exit("main-put needs RESULTS.txt and --sha=REV, the commit the results were run at")
        sha = resolve(args.sha, args.sha)
        path = put_main(sha, Path(args.results).read_text(), args.tier, Path(args.results))
        print(path)
        main_red_alarm(sha, json.loads(path.read_text())["reds"], complete=True)
        return 0
    if args.command == "main-get":
        path, how = find_main(resolve(args.sha, "origin/main"))
        if path is None:
            return 3
        print(path if not how else f"{path} ({how})")
        return 0
    if args.command == "compare":
        if not args.results:
            sys.exit("compare needs RESULTS.txt")
        sha = resolve(args.sha, "origin/main") if args.sha else git("merge-base", "origin/main", "HEAD")
        results = Path(args.results)
        content = results.read_text()
        known, new, shared, changed = compare(sha, content, results)
        if not known:
            print(f"reds: no stored map-tier result for main at the branch base {sha[:9] or '(unknown)'}")
            return 3
        print(f"reds: new on the branch {len(new)}: {', '.join(new) or 'none'}; shared with main {len(shared)}: "
              f"{', '.join(shared) or 'none'}")
        for name, both in changed.items():
            print(f"reds: {name} is red on main for other checks: main {', '.join(both['main']) or 'none named'}, "
                  f"here {', '.join(both['here']) or 'none named'}")
        return 1 if set(reds_of(parse(content))) - set(shared) else 0
    if args.command == "record":
        print(record_gate(args))
        return 0
    if args.command == "accept":
        path = Path(args.record_path) if args.record_path else record_path(resolve(args.head, "HEAD"))
        if not path.is_file():
            print(f"gate_results: no gate record {path.name}", file=sys.stderr)
            return 1
        ok, lines = accepted(json.loads(path.read_text()), args.since, args.phase)
        for line in lines:
            print(line)
        return 0 if ok else 1
    path = record_path(resolve(args.head, "HEAD"))
    if not path.is_file():
        return 3
    print(path.read_text(), end="")
    return 0


if __name__ == "__main__":
    sys.exit(main())
