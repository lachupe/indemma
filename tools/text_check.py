#!/usr/bin/env python3
"""The quick text check before a hand-over (FEAT.727): no Godot, seconds. It does NOT replace the gate.

    tools/text_check.py [--base=REV]

Checks the working tree (committed, uncommitted and untracked files) against its merge base with origin/main, as last
fetched. The checks run side by side and name every fault as `FAULT check: file:line: what`:
ruff and gdlint (tools/ruff_check.py, tools/gdlint_check.py against their baselines), uid (tools/uid_check.py), tiers
(tools/tiers.py --check), facts (tools/facts.py check and handover), paths (no added line with a machine's home or
temporary folder) and architecture (the layer map and the text counts of tests/architecture_smoke.gd, its patterns,
owners and allowlist read from that file, on the changed scripts) and places (where a file that places rooms changed: no room
stands on another or lost its hand place that did not on the base, tools/hand_conflicts.py, half a minute).
What it cannot check is named as SKIP and is not a pass.
Exit 0 no fault, 1 faults, 2 no base to compare with, 3 no fault but a whole check could not run.
"""
from __future__ import annotations

import argparse
import fnmatch
import json
import re
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass, field
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import architecture_scan  # noqa: E402
import lint_baseline  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
SMOKE = "tests/architecture_smoke.gd"
LAYER_MAP = "tests/architecture_layers.txt"
ALLOWLIST = "tests/architecture_allowlist.json"
REGISTRY = "docs/contracts/facts.json"
MACHINE_PATH = re.compile(r"/(home|tmp)/")
HUNK = re.compile(r"^@@ -\S+ \+(\d+)")


@dataclass
class Result:
    faults: list[str] = field(default_factory=list)
    skips: list[str] = field(default_factory=list)
    ran: bool = True


def skipped(why: str) -> Result:
    return Result(skips=[why], ran=False)


def git(*args: str) -> str:
    done = subprocess.run(["git", "-c", "core.quotePath=false", *args], cwd=ROOT, capture_output=True, text=True,
                          errors="replace")
    if done.returncode != 0:
        raise RuntimeError(f"git {' '.join(args)}: {done.stderr.strip()}")
    return done.stdout


def read(rel: str) -> str:
    path = ROOT / rel
    return path.read_text(encoding="utf-8", errors="replace") if path.is_file() else ""


def tool_run(*args: str) -> subprocess.CompletedProcess:
    return subprocess.run([sys.executable, *args], cwd=ROOT, capture_output=True, text=True)


@dataclass
class Change:
    base: str
    files: dict[str, str]
    untracked: set[str]

    def of(self, *suffixes: str) -> list[str]:
        return sorted(f for f in self.files if f.endswith(suffixes) and (ROOT / f).is_file())

    def before(self, rel: str) -> str:
        old = self.files.get(rel, rel)
        if not old:
            return ""
        done = subprocess.run(["git", "show", f"{self.base}:{old}"], cwd=ROOT, capture_output=True, text=True,
                              errors="replace")
        return done.stdout if done.returncode == 0 else ""

    def added(self, *paths: str) -> dict[str, list[tuple[int, str]]]:
        out: dict[str, list[tuple[int, str]]] = {}
        name, number = "", 0
        for line in git("diff", "-U0", "--no-ext-diff", "--src-prefix=a/", "--dst-prefix=b/", self.base, "--",
                        *paths).split("\n"):
            hunk = HUNK.match(line)
            if line.startswith("diff --git "):
                name, number = "", 0
            elif hunk:
                number = int(hunk[1])
            elif not number and line.startswith("+++ b/"):
                name = line[6:].rstrip("\t")
            elif number and name and line.startswith("+"):
                out.setdefault(name, []).append((number, line[1:]))
                number += 1
        for rel in sorted(self.untracked):
            if not paths or rel in paths:
                data = (ROOT / rel).read_bytes() if (ROOT / rel).is_file() else b""
                if b"\0" not in data:
                    out[rel] = list(enumerate(data.decode("utf-8", "replace").split("\n"), 1))
        return out


def change(base: str) -> Change:
    files: dict[str, str] = {}
    words = git("diff", "--name-status", "-z", "-M", base, "--").split("\0")
    at = 0
    while at < len(words) - 1:
        status = words[at]
        if status[0] in "RC":
            files[words[at + 2]] = words[at + 1]
            at += 3
            continue
        if status[0] != "D":
            files[words[at + 1]] = "" if status[0] == "A" else words[at + 1]
        at += 2
    untracked = {f for f in git("ls-files", "-z", "--others", "--exclude-standard").split("\0") if f}
    files.update(dict.fromkeys(untracked, ""))
    return Change(base, files, untracked)


def check_ruff(now: Change) -> Result:
    files = now.of(".py")
    if not files:
        return Result()
    import ruff_check  # noqa: PLC0415
    ruff = ruff_check.tool("ruff")
    if not ruff:
        return skipped("ruff: not installed (tools/requirements-dev.txt)")
    hits = ruff_check.findings(ruff, files)
    counts: lint_baseline.Counts = {}
    for hit in hits:
        rules = counts.setdefault(ruff_check.relative(hit["filename"]), {})
        rule = hit.get("code") or ruff_check.SYNTAX_ERROR
        rules[rule] = rules.get(rule, 0) + 1
    new = lint_baseline.compare(counts, lint_baseline.load(ruff_check.BASELINE), ruff_check.WARN_ONLY)[0]
    over = {(path, rule): (count, allowed) for path, rule, count, allowed in new}
    result = Result()
    for hit in hits:
        path, rule = ruff_check.relative(hit["filename"]), hit.get("code") or ruff_check.SYNTAX_ERROR
        if (path, rule) in over:
            count, allowed = over[(path, rule)]
            result.faults.append(f"{path}:{hit['location']['row']}: {rule} {hit['message']} ({count}, baseline {allowed})")
    return result


def check_gdlint(now: Change) -> Result:
    files = [f for f in now.of(".gd") if not f.startswith("native/")]
    if not files:
        return Result()
    import gdlint_check  # noqa: PLC0415
    gdlint = gdlint_check.tool("gdlint")
    if not gdlint:
        return skipped("gdlint: not installed (tools/requirements-dev.txt)")
    new = lint_baseline.compare(gdlint_check.lint(gdlint, files), gdlint_check.load_baseline(), gdlint_check.WARN_ONLY)[0]
    result = Result()
    said: dict[str, str] = {}
    for path, rule, count, allowed in new:
        if path not in said:
            done = subprocess.run([gdlint, path], cwd=ROOT, capture_output=True, text=True)
            said[path] = done.stdout + "\n" + done.stderr
        hits = [m for line in said[path].splitlines() if (m := gdlint_check.FINDING.match(line)) and m["rule"] == rule]
        result.faults += [f"{path}:{m['line']}: {rule} {m['message']} ({count}, baseline {allowed})" for m in hits]
        if not hits:
            at = re.search(r"line (\d+)", said[path])
            result.faults.append(f"{path}:{at[1] if at else 1}: {rule} ({count}, baseline {allowed})")
    return result


def check_uid(now: Change) -> Result:
    import uid_check  # noqa: PLC0415
    missing = uid_check.untracked_uids(ROOT, now.base)
    result = Result([f"{u.removesuffix('.uid')}:1: its .uid is not tracked (git add {u})" for u in missing])
    result.faults += [f"{u}:1: untracked .uid" for u in sorted(now.untracked) if u.endswith(".uid") and u not in missing]
    return result


def check_paths(now: Change) -> Result:
    return Result([f"{name}:{number}: a machine's path: {line.strip()[:120]}"
                   for name, lines in sorted(now.added().items()) for number, line in lines if MACHINE_PATH.search(line)])


def check_tiers(now: Change) -> Result:
    if not (ROOT / "tools/tiers.py").is_file():
        return skipped("tiers: no tools/tiers.py here")
    done = tool_run("tools/tiers.py", "--check")
    if done.returncode == 0:
        return Result()
    listed = read("tests/tiers.txt").split("\n")
    result = Result()
    for line in done.stderr.strip().splitlines():
        head, _, rest = line.partition(":")
        if head.startswith("tests/") and head.endswith(".gd"):
            result.faults.append(f"{head}:1:{rest}")
        elif head.startswith("tests/") and " " in head:
            result.faults.append(f"{head.split()[0]}:1: {line}")
        else:
            at = next((n for n, text in enumerate(listed, 1) if text.split()[:1] == [head]), 1)
            result.faults.append(f"tests/tiers.txt:{at}: {line}")
    return result


def place_of_fact(line: str, now: Change) -> str:
    copied = re.search(r"(\S+) copies it at line (\d+)", line)
    if copied:
        return f"{copied[1]}:{copied[2]}"
    ident, _, rest = line.partition(": ")
    named = rest.split(" ", 1)[0]
    if named in now.files and (ROOT / named).is_file():
        added = now.added(named).get(named)
        return f"{named}:{added[0][0] if added else 1}"
    at = next((n for n, text in enumerate(read(REGISTRY).split("\n"), 1) if f'"id": "{ident}"' in text), 1)
    return f"{REGISTRY}:{at}"


def check_facts(now: Change, command: str) -> Result:
    if not (ROOT / REGISTRY).is_file() or not (ROOT / "tools/facts.py").is_file():
        return skipped(f"facts {command}: no fact registry here")
    done = tool_run("tools/facts.py", command, *([f"--base={now.base}"] if command == "handover" else []))
    if done.returncode == 0:
        return Result()
    lines = done.stdout.strip().splitlines()
    if not lines:
        return Result([f"tools/facts.py:1: {command} failed: {(done.stderr.strip().splitlines() or ['no output'])[-1]}"])
    return Result([f"{place_of_fact(line, now)}: {line}" for line in lines])


def block(source: str, name: str) -> str:
    start = re.search(rf"^const {name}\b[^=]*=\s*", source, re.M)
    if not start:
        raise ValueError(f"{SMOKE} has no const {name}: tools/text_check.py reads it")
    rest = source[start.end():]
    if rest[:1] not in "[{":
        return rest.split("\n", 1)[0]
    depth = 0
    for token in re.finditer(r'"(?:[^"\\\n]|\\.)*"|[\[\]{}]', rest):
        if token[0] in "[{":
            depth += 1
        elif token[0] in "]}":
            depth -= 1
            if depth == 0:
                return rest[:token.end()]
    raise ValueError(f"{SMOKE}: const {name} does not close")


def strings(text: str) -> list[str]:
    return re.findall(r'"([^"]*)"', text)


class Rules:
    def __init__(self, source: str) -> None:
        pairs = re.findall(r'"(\w+)": "((?:[^"\\]|\\.)*)"', block(source, "KINDS"))
        self.kinds = {kind: json.loads(f'"{value}"') for kind, value in pairs}
        lists = r'"(\w+)":\s*\[([^\]]*)\]'
        self.counted = {k: strings(v) for k, v in re.findall(lists, block(source, "COUNTED_DIRS"))}
        self.owner_dirs = {k: strings(v) for k, v in re.findall(lists, block(source, "OWNER_DIRS"))}
        self.owner_dirs["height_source"] = strings(block(source, "HEIGHT_IMPL"))
        self.owners = dict(re.findall(r'"(\w+)": "([^"]*)"', block(source, "OWNERS")))
        self.test_kinds = strings(block(source, "TEST_KINDS"))
        self.found_kinds = strings(block(source, "FOUND_KINDS"))
        self.layers = strings(block(source, "LAYERS"))
        self.roots = strings(block(source, "ROOTS"))
        self.families = [(root, tuple(strings(ends))) for root, ends in
                         re.findall(r'\["(res://[^"]+)",\s*\[([^\]]*)\]\]', block(source, "FAMILY_ROOTS"))]
        self.family_skipped = strings(block(source, "FAMILY_SKIPPED"))[0]
        constants = dict(re.findall(r'^const (\w+) := "(\w+)"', source, re.M))
        computed = [constants.get(name, name) for name in re.findall(r"\ball\.append\((\w+)\)", source)]
        self.uncounted = [k for k, v in self.kinds.items() if not v] + [k for k in computed if k not in ("upward_edge", "misfiled")]

    def scanned(self, rel: str) -> bool:
        res = f"res://{rel}"
        if rel.endswith(".gd") and any(res.startswith(f"{root}/") for root in self.roots):
            return True
        return not res.startswith(self.family_skipped) and any(
            res.startswith(f"{root}/") and rel.endswith(ends) for root, ends in self.families)

    def applies(self, kind: str, rel: str) -> bool:
        res, script = f"res://{rel}", rel.endswith(".gd")
        found_gd = res.startswith("res://tools/found_gd/")
        every = res.startswith("res://src/") or (res.startswith("res://tools/") and not found_gd and script)
        if not every and kind != "space_family" and not (script and (
                kind == "private_reach" or (kind in self.found_kinds and (res.startswith("res://bake/") or found_gd))
                or (kind in self.test_kinds and res.startswith("res://tests/")))):
            return False
        if self.owners.get(kind) == res or res.startswith(tuple(self.owner_dirs.get(kind, []))):
            return False
        return kind not in self.counted or res.startswith(tuple(self.counted[kind]))


class Architecture:
    def __init__(self, now: Change) -> None:
        self.now = now
        self.rules = Rules(read(SMOKE))
        allowed = json.loads(read(ALLOWLIST))
        self.enforce = allowed.get("enforce", False)
        self.limits = allowed.get("counts", {})
        self.reasons = allowed.get("reasons", {}).get("static_var", {})
        self.added = {name: {n for n, _ in lines} for name, lines in now.added().items()}
        self.result = Result()

    def over(self, kind: str, rel: str, count: int, hits: list[tuple[int, str]]) -> None:
        most = int(self.limits.get(kind, {}).get(f"res://{rel}", 0))
        if count <= most:
            return
        fresh = [h for h in hits if h[0] in self.added.get(rel, set())]
        for number, text in fresh or hits:
            self.result.faults.append(f"{rel}:{number}: {kind} {count}, allowed {most}: {text.strip()[:120]}")

    def counts(self) -> None:
        patterns = {}
        for kind, pattern in self.rules.kinds.items():
            if not pattern:
                continue
            try:
                patterns[kind] = re.compile(pattern, re.M)
            except re.error:
                self.rules.uncounted.append(kind)
        for rel in self.now.of(".gd", ".py"):
            if not self.rules.scanned(rel):
                continue
            source = architecture_scan.Source(read(rel))
            lines = source.text.split("\n")
            found = architecture_scan.pattern_hits(source, {k: pat for k, pat in patterns.items() if self.rules.applies(k, rel)})
            if rel.startswith("src/") and rel.endswith(".gd"):
                found["mume_text"] = architecture_scan.mume_reads(source, extra=False)
            if rel.endswith(".gd"):
                for kind, changes in architecture_scan.additional_hits(rel, source, lambda rel=rel: self.now.before(rel)).items():
                    self.result.faults.extend(f"{rel}:{at}: new {kind}: {name}" for at, name in changes)
            for kind, numbers in found.items():
                count = len(numbers)
                hits = [(number, lines[number - 1]) for number in dict.fromkeys(numbers)]
                self.over(kind, rel, count, hits)
                if kind == "static_var" and count and f"res://{rel}" not in self.reasons:
                    self.result.faults.append(f"{rel}:{hits[0][0]}: static_var without a reason under reasons.static_var in {ALLOWLIST}")

    def layer_map(self) -> tuple[dict[str, str], list[tuple[str, str]]]:
        exact, globs = {}, []
        for number, raw in enumerate(read(LAYER_MAP).split("\n"), 1):
            parts = raw.split("#", 1)[0].split()
            if not parts:
                continue
            if len(parts) != 2 or parts[1] not in self.rules.layers:
                self.result.faults.append(f"{LAYER_MAP}:{number}: bad line: {raw.strip()}")
            elif "*" in parts[0]:
                globs.append((parts[0], parts[1]))
            else:
                exact[parts[0]] = parts[1]
        return exact, globs

    def layers(self) -> None:
        exact, globs = self.layer_map()
        sources = {rel: architecture_scan.Source(read(rel)) for rel in git("ls-files", "-co", "--exclude-standard", "--", "src/*.gd").split("\n")
                   if rel and (ROOT / rel).is_file()}
        layer = {rel: exact.get(rel) or next((to for glob, to in globs if fnmatch.fnmatchcase(rel, glob)), "") for rel in sources}
        owner = {source.named: rel for rel, source in sources.items() if source.named}
        all_changed = LAYER_MAP in self.now.files
        rank = self.rules.layers.index
        for rel, text in sorted(sources.items()):
            mine = layer[rel]
            if not mine:
                if all_changed or rel in self.now.files:
                    self.result.faults.append(f"{rel}:1: no layer in {LAYER_MAP}")
                continue
            if all_changed or rel in self.now.files:
                steps = rel.split("/")[1:]
                folder = f"src/{steps[0]}/*" if len(steps) < 3 or steps[0] not in ("shared", "runtime", "bake") else f"src/{steps[0]}/{steps[1]}/*"
                if len(steps) > 1 and dict(globs).get(folder, "") != mine:
                    self.over("misfiled", rel, 1, [(1, f"layer {mine}, its folder says another")])
            up = {target: (name, number) for target, name, number in text.references(owner, rel)
                  if target != rel and layer.get(target) and rank(layer[target]) > rank(mine)}
            if not up or not (all_changed or rel in self.now.files or any(t in self.now.files for t in up)):
                continue
            hits = [(number, f"{mine} names {name} of the higher layer {layer[target]}") for target, (name, number) in sorted(up.items())]
            most = int(self.limits.get("upward_edge", {}).get(f"res://{rel}", 0))
            if len(up) > most:
                self.result.faults += [f"{rel}:{n}: upward_edge {len(up)}, allowed {most}: {said}" for n, said in hits]


def check_architecture(now: Change) -> Result:
    if not all((ROOT / p).is_file() for p in (SMOKE, LAYER_MAP, ALLOWLIST)):
        return skipped("architecture: no architecture smoke, layer map and allowlist here")
    arch = Architecture(now)
    arch.counts()
    arch.layers()
    if not arch.enforce:
        arch.result = skipped("architecture: the allowlist is not enforced")
    missing = [*arch.rules.uncounted, "typing", "deadlines", "bake steps preloading tests"]
    arch.result.skips.append(f"architecture, in part: {', '.join(missing)} are only checked by {SMOKE} under Godot")
    return arch.result


def check_places(now: Change) -> Result:
    if not any(rel.startswith(("data/", "tools/place_by_hand/")) for rel in now.files):
        return Result()
    import hand_conflicts  # noqa: PLC0415
    asked = sorted(rel for rel in now.files if hand_conflicts.asked_of(rel))
    if not asked:
        return Result()
    look = [f"places, to look at after the bake: {line}" for line in hand_conflicts.left_standing(hand_conflicts.sources_at(now.base, asked), {})]
    try:
        new, held = hand_conflicts.since(now.base, asked)
    except hand_conflicts.NotAnswered as why:
        return Result(skips=[*look, f"places: whether a room stands on another is not answered: {why}"], ran=False)
    at = hand_conflicts.HAND if hand_conflicts.HAND in asked else asked[0]
    return Result([f"{at}:{place_of_room(at, one.rooms)}: {line}; {hand_conflicts.ADVICE}" for one, line in zip(new, hand_conflicts.lines(new), strict=True)],
                  look + [f"places, on the base already: {line}" for line in hand_conflicts.lines(held)])


def place_of_room(rel: str, rooms: tuple[str, ...]) -> int:
    return next((number for number, text in enumerate(read(rel).split("\n"), 1) if any(f'"{key}": {{' in text for key in rooms)), 1)


CHECKS = {
    "ruff": check_ruff,
    "gdlint": check_gdlint,
    "uid": check_uid,
    "paths": check_paths,
    "tiers": check_tiers,
    "facts": lambda now: check_facts(now, "check"),
    "facts-handover": lambda now: check_facts(now, "handover"),
    "architecture": check_architecture,
    "places": check_places,
}


def run_check(name: str, now: Change) -> Result:
    try:
        return CHECKS[name](now)
    except (Exception, SystemExit) as error:
        return Result([f"tools/text_check.py:1: the {name} check did not finish: {type(error).__name__}: {error}"])


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--base", default="")
    args = parser.parse_args(argv)
    began = time.monotonic()
    try:
        base = git("rev-parse", "--verify", f"{args.base}^{{commit}}").strip() if args.base else git("merge-base", "origin/main", "HEAD").strip()
    except RuntimeError as error:
        print(f"text_check: nothing was checked: no base to compare with ({error}); give --base=REV")
        return 2
    now = change(base)
    print(f"text_check: {len(now.files)} changed files against {base[:10]}")
    with ThreadPoolExecutor(max_workers=len(CHECKS)) as pool:
        results = dict(zip(CHECKS, pool.map(lambda name: run_check(name, now), CHECKS), strict=True))
    faults = sum(len(r.faults) for r in results.values())
    for name, result in results.items():
        for fault in result.faults:
            print(f"FAULT {name}: {fault}")
    for result in results.values():
        for why in result.skips:
            print(f"SKIP {why}")
    not_run = [name for name, r in results.items() if not r.ran]
    verdict = f"NOT CLEAN, {faults} faults" if faults else "INCOMPLETE, no fault in what ran" if not_run else "no fault in what ran"
    print(f"text_check: {verdict}; {len(results) - len(not_run)} of {len(results)} checks ran"
          f"{f', not run (no pass): {chr(32).join(not_run)}' if not_run else ''}; {time.monotonic() - began:.1f} s")
    print("text_check: this is not the gate: run tools/quick_gate.sh --landing before the hand-over")
    return 1 if faults else 3 if not_run else 0


if __name__ == "__main__":
    sys.exit(main())
