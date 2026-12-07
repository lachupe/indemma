#!/usr/bin/env python3
"""Gate results kept outside the repo (docs/tasks/agent-efficiency/PLAN.md, F and B).

    tools/gate_results.py main-put RESULTS.txt --sha=REV [--tier=map]   keep main's result (a run_all results.txt) for REV
    tools/gate_results.py main-get [--sha=REV]                              print main's stored result's path (exit 3: none)
    tools/gate_results.py compare RESULTS.txt [--sha=REV]                   reds new on the branch / shared with main
    tools/gate_results.py record --kind=K --status=N --line=TEXT [--results RESULTS.txt] [--main=SHA] [--dirty]
    tools/gate_results.py show [--head=REV]                                 the record for a commit (exit 3: none)
    tools/gate_results.py accept [--head=REV] [--since=EPOCH] [--record=PATH] whether a landing takes the gate (exit 0 yes, 1 no)

ACCEPT (ADR 0285, the user 2026-12-07: "Land or merge asap, ignore red, fix them later"): a gate passes a landing when its record
passed, or when it failed on test reds alone and main's stored result has every one of them, each for the same failing checks (main
known, no new red, no other check failed, the tree clean, recorded at or after --since). A red main has under the same name for other
checks stops the landing, naming both (FIX.981: ground_edges_smoke on 2026-12-07); a main result stored before its failing checks were
kept is compared by name. Each accepted red is said on its own line, "ACCEPTED shared red: <test> (main
<sha>)"; any other failure stops the landing as before, with the reason.

Main's map-tier result (F) is stored in storage/gate-results/main/ beside the main checkout (MUME_GATE_STORAGE names
another folder) by its commit (<sha>.json) and by what a map-tier run reads (key-<key>.json, tree_key(): the commit's tree
but the text, so a commit that changes only docs/ or the top's *.md finds its parent's result; BAKE.17). A branch's
comparison never reruns main: compare() takes main's result by commit, else by key, else the nearest stored first-parent
ancestor (said: reds main gained since are then counted as the branch's). tools/verifier.sh stores every whole map tier it
runs on main. A gate's own record (B) is `<git common dir>/gate-results/<head sha>.json`: what tools/
handover_check.sh reads to say a branch's last gate and its reds, new and shared with main.

RESULTS.txt is tests/run_all.sh's results.txt: `name code rest...` a line. Red: a code other than 0 (passed) and 75 (no slot).
MAIN IS RED: main-put (a whole main result) and record (a gate's reds shared with main) post one channel line per test newly
red on main, naming the landing that first turned it red (main_red_alarm(): once per red until it is green again; never blocks).
Exit of compare: 0 no red new on the branch, 1 some, 3 no stored result of main or of an ancestor (the reds uncompared:
quick_gate.sh says them and does not fail on them).
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def git(*args: str) -> str:
    done = subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True)
    return done.stdout.strip() if done.returncode == 0 else ""


def storage() -> Path:
    if os.environ.get("MUME_GATE_STORAGE"):
        return Path(os.environ["MUME_GATE_STORAGE"])
    common = Path(git("rev-parse", "--path-format=absolute", "--git-common-dir"))
    return common.parent.parent / "storage" / "gate-results"


def records() -> Path:
    return Path(git("rev-parse", "--path-format=absolute", "--git-common-dir")) / "gate-results"


def resolve(rev: str | None, default: str) -> str:
    sha = git("rev-parse", "--verify", "-q", rev or default)
    if not sha:
        sys.exit(f"gate_results: cannot resolve {rev or default}")
    return sha


def parse(text: str) -> dict[str, int]:
    verdicts: dict[str, int] = {}
    for line in text.splitlines():
        words = line.split()
        if len(words) >= 2 and words[1].lstrip("-").isdigit():
            verdicts[words[0]] = int(words[1])
    return verdicts


def reds_of(verdicts: dict[str, int]) -> list[str]:
    return sorted(n for n, code in verdicts.items() if code not in (0, 75))


def check_name(line: str) -> str:
    text = line.split("FAILED CHECK:", 1)[1] if "FAILED CHECK:" in line else line.split(":", 1)[1]
    return text.strip().split(": ", 1)[0].strip()


def checks_of(results: Path | None, names: list[str]) -> dict[str, list[str]]:
    """{test: its failing checks' names} of the reds `names`, read from each test's log beside `results` (tests/run_all.sh writes
    NAME.log there; tools/py_tests.sh NAME.py.log): a Godot check's "FAILED CHECK: <name>: <numbers>", a Python test's "FAIL: <test>" or "ERROR: <test>". A test
    whose log is not there is left out. quick_gate.sh's results-all.txt has the logs in tests/ and python/ beside it."""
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
        out[name] = sorted(found)
    return out


def main_file(sha: str) -> Path:
    return storage() / "main" / f"{sha}.json"


# What a map-tier run does not read: text at the top and under docs/ (tools/ is kept whole: the tests run its .gd and .sh files).
TEXT_ENTRIES = ("docs", ".claude", "AGENTS.md", "CHANGELOG.md", "CLAUDE.md", "CONTEXT.md", "README.md", "TODO.md")
ANCESTORS = 200                 # first-parent commits searched back for a stored result


def tree_key(sha: str) -> str:
    """The key of what commit `sha` gives a map-tier run: its top tree's entries but TEXT_ENTRIES (each a blob or tree id)."""
    lines = [line for line in git("ls-tree", sha).splitlines() if line.split("\t", 1)[-1] not in TEXT_ENTRIES]
    return hashlib.sha256("\n".join(lines).encode()).hexdigest()[:20] if lines else ""


def key_file(key: str) -> Path:
    return storage() / "main" / f"key-{key}.json"


def put_main(sha: str, text: str, tier: str = "map", results: Path | None = None) -> Path:
    verdicts = parse(text)
    path = main_file(sha)
    path.parent.mkdir(parents=True, exist_ok=True)
    key = tree_key(sha)
    body = json.dumps({"sha": sha, "key": key, "tier": tier, "recorded": int(time.time()), "tests": len(verdicts),
                       "reds": reds_of(verdicts), "failed_checks": checks_of(results, reds_of(verdicts)), "verdicts": verdicts}, indent=1) + "\n"
    path.write_text(body)
    if key:
        key_file(key).write_text(body)
    return path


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


def compare(sha: str, text: str, results: Path | None = None) -> tuple[bool, list[str], list[str], str, dict]:
    """(main known, reds new on the branch, reds shared with main, how main's result was found, {test: {"main": [checks], "here":
    [checks]}} of the reds main has under the same name with other failing checks: a red is shared only when its failing checks are
    main's, where both carry them; FIX.981)."""
    path, how = find_main(sha)
    reds = reds_of(parse(text))
    if path is None:
        return False, reds, [], "", {}
    stored = json.loads(path.read_text())
    main_reds, main_checks = set(stored["reds"]), stored.get("failed_checks")
    here = checks_of(results, [n for n in reds if n in main_reds])
    changed = {n: {"main": main_checks[n], "here": here[n]} for n in sorted(here)
               if main_checks is not None and n in main_checks and main_checks[n] != here[n]}
    return (True, [n for n in reds if n not in main_reds], [n for n in reds if n in main_reds and n not in changed], how, changed)


def accepted(record: dict, since: int = 0) -> tuple[bool, list[str]]:
    """(whether a landing takes the gate of `record`, the lines to say: the accepted reds, or why it does not)."""
    if int(record.get("recorded") or 0) < since:
        return False, [f"the gate record of {str(record.get('head', ''))[:9]} is older than this gate: the gate stopped before writing one"]
    if record.get("status") == 0:
        return True, []
    reds, shared = list(record.get("reds") or []), set(record.get("shared_reds") or [])
    main = str(record.get("main") or "")[:9]
    why = []
    if record.get("status") != 1:
        why.append(f"status {record.get('status')}")
    if record.get("dirty"):
        why.append("the tree was dirty")
    if record.get("checks_failed", True):
        why.append("a check other than the tests failed")
    if not record.get("main_known"):
        why.append("no stored result of main to compare with")
    if record.get("new_reds"):
        why.append("new red(s): " + ", ".join(record["new_reds"]))
    if not reds:
        why.append("no test red to account for the failure")
    changed = record.get("changed_reds") or {}
    for name, both in sorted(changed.items()):
        why.append(f"{name} is red on main for other checks (main: {'; '.join(both['main']) or 'none named'}; "
                   f"here: {'; '.join(both['here']) or 'none named'})")
    unshared = [n for n in reds if n not in shared and n not in changed]
    if unshared:
        why.append("red(s) main does not share: " + ", ".join(unshared))
    if why:
        return False, ["the gate failed: " + "; ".join(why)]
    return True, [f"ACCEPTED shared red: {n} (main {main})" for n in reds]


def channel() -> Path:
    """The laptop channel's coordinator side (<storage>/laptop-channel/FROM-LAPTOP.md), beside the gate results."""
    return storage().parent / "laptop-channel" / "FROM-LAPTOP.md"


def first_red(sha: str, test: str) -> tuple[str, str]:
    """(the oldest stored main result, first-parent from `sha`, in an unbroken run of results where `test` is red; the newest stored
    result before it where it passed, or ""). The landing that turned it red lies after the second and at or before the first."""
    oldest, green = sha, ""
    for older in git("rev-list", "--first-parent", f"--max-count={ANCESTORS}", sha).split():
        if not main_file(older).is_file():
            continue
        if test in json.loads(main_file(older).read_text()).get("reds", []):
            oldest = older
        else:
            green = older
            break
    return oldest, green


def main_red_alarm(sha: str, reds: list[str], complete: bool) -> list[str]:
    """"Main is red" (the coordinator, 2026-11-29): one channel line per test newly found red on main, naming the landing that first
    turned it red; once per red until it is green again (<storage>/gate-results/main-reds.json). `complete`: `reds` is a whole stored
    main result (main-put), so a known red missing from it is green again and forgotten; a gate's shared reds (record) only add.
    Never blocks: any trouble is a line on stderr. Returns the lines posted."""
    posted = []
    try:
        state_path = storage() / "main-reds.json"
        state = json.loads(state_path.read_text()) if state_path.is_file() else {}
        if complete:
            state = {name: entry for name, entry in state.items() if name in reds}
        for test in sorted(set(reds) - set(state)):
            oldest, green = first_red(sha, test)
            subject = git("log", "-1", "--format=%s", oldest)[:90]
            where = (f"first red at {oldest[:9]} ({subject})" + (f", last green {green[:9]}" if green
                     else f", no green result stored in the last {ANCESTORS} commits"))
            line = f"coordinator: MAIN IS RED: {test} fails on main {sha[:9]}; {where}. (tools/gate_results.py, once until green)"
            state[test] = {"since": oldest, "seen": sha, "posted": int(time.time())}
            posted.append(line)
            if channel().is_file():
                with channel().open("a", encoding="utf-8") as handle:
                    handle.write(f"\n{line}\n")
            else:
                print(line, file=sys.stderr)
        state_path.parent.mkdir(parents=True, exist_ok=True)
        state_path.write_text(json.dumps(state, indent=1, sort_keys=True) + "\n")
    except Exception as error:  # noqa: BLE001 - an alarm never stops a gate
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
    parser.add_argument("--since", type=int, default=0)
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
        sha = resolve(args.sha, "origin/main")
        known, new, shared, how, changed = compare(sha, Path(args.results).read_text(), Path(args.results))
        if not known:
            print(f"reds: no map-tier result of main {sha[:9]} or of its last {ANCESTORS} commits is stored (tools/verifier.sh stores "
                  f"each whole map tier; quick_gate.sh --record-main at origin/main); all {len(new)} red(s) uncompared: {', '.join(new) or 'none'}")
            return 3
        print(f"reds: new on the branch {len(new)}: {', '.join(new) or 'none'}; shared with main {len(shared)}: "
              f"{', '.join(shared) or 'none'}" + (f" (main's result {how})" if how else ""))
        for name, both in changed.items():
            print(f"reds: {name} is red on main for other checks: main {'; '.join(both['main']) or 'none named'}; "
                  f"here {'; '.join(both['here']) or 'none named'}")
        return 1 if new or changed else 0
    if args.command == "record":
        head = resolve(args.head, "HEAD")
        results = args.results_opt or args.results
        verdicts = parse(Path(results).read_text()) if results else {}
        main_sha = args.main or git("rev-parse", "--verify", "-q", "origin/main")
        known, new, shared, _how, changed = (compare(main_sha, Path(results).read_text(), Path(results)) if results and main_sha
                                             else (False, reds_of(verdicts), [], "", {}))
        bake_reds = sorted(set(args.bake_reds.split()))
        new = [name for name in new if name not in bake_reds]
        changed = {name: both for name, both in changed.items() if name not in bake_reds}
        path = records() / f"{head}.json"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps({
            "head": head, "branch": git("rev-parse", "--abbrev-ref", "HEAD"), "kind": args.kind, "status": args.status,
            "line": args.line, "dirty": args.dirty, "main": main_sha, "main_known": known, "recorded": int(time.time()),
            "reds": reds_of(verdicts), "passed": sorted(n for n, code in verdicts.items() if code == 0), "new_reds": new, "shared_reds": shared, "changed_reds": changed,
            "failed_checks": checks_of(Path(results) if results else None, reds_of(verdicts)),
            "needs_bake": args.needs_bake, "bake_reds": bake_reds, "checks_failed": bool(args.checks_failed)}, indent=1) + "\n")
        print(path)
        if known and shared and main_sha:
            main_red_alarm(main_sha, shared, complete=False)
        return 0
    if args.command == "accept":
        path = Path(args.record_path) if args.record_path else records() / f"{resolve(args.head, 'HEAD')}.json"
        if not path.is_file():
            print(f"gate_results: no gate record {path.name}", file=sys.stderr)
            return 1
        ok, lines = accepted(json.loads(path.read_text()), args.since)
        for line in lines:
            print(line)
        return 0 if ok else 1
    path = records() / f"{resolve(args.head, 'HEAD')}.json"
    if not path.is_file():
        return 3
    print(path.read_text(), end="")
    return 0


if __name__ == "__main__":
    sys.exit(main())
