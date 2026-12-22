#!/usr/bin/env python3
"""A test's tier is declared in the test (AGT.8, FEAT.135): the first line of tests/NAME_smoke.gd is

    # tier: fast            (or: # tier: map serial timeout=900,  # tier: nightly idle,  # tier: fast own)

The words are exactly what tests/tiers.txt says after the name. A second line `# world: readonly` (PERF.59) declares
that the test only reads the world it loads: tests/test_support.gd then shares the world LayoutPipeline holds. tests/tiers.txt stays the file the runners, the
verifier, the cache and pick_tests.py read; this tool keeps it equal to the declarations. Its comments, its order, its
`name@variant` lines (run variants: engine arguments, hand-written) and `python_unittests` are kept; the entry line of a
smoke takes its words from the smoke's header, a smoke with a header and no line is appended, and the entry line of a
smoke whose file is gone is dropped.

    tools/tiers.py --check     exit 1 when a smoke has no header, a header and a line disagree, or tiers.txt is not
                               what --write would produce, or a `map` smoke opens no real map
    tools/tiers.py --write     regenerate tests/tiers.txt from the headers
    tools/tiers.py --write --tracked
                               the same from the smokes the index holds and their indexed headers (a landing; a file
                               that only lies in the folder is left out)
    tools/tiers.py --migrate   one time: put a header on each smoke that has none, from its tiers.txt line (a smoke
                               with no line is `map`)
"""
from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TESTS = ROOT / "tests"
TIERS = TESTS / "tiers.txt"
HEADER = re.compile(r"^# tier:[ \t]*(.*?)\s*$")


def header_words(path: Path, tracked: bool = False) -> list[str] | None:
    """The words of the `# tier:` line on a smoke's first line, or None; tracked reads the file as the index holds it."""
    try:
        if tracked:
            done = subprocess.run(["git", "-C", str(ROOT), "show", ":" + path.relative_to(ROOT).as_posix()], capture_output=True, text=True)
            if done.returncode != 0:
                return None
            first = done.stdout.split("\n", 1)[0]
        else:
            first = path.read_text(encoding="utf-8").split("\n", 1)[0]
    except OSError:
        return None
    match = HEADER.match(first)
    return match.group(1).split() if match else None


WORLD = re.compile(r"^# world:[ \t]*(.*?)\s*$")


def world_problems(tests: Path = TESTS) -> list[str]:
    problems: list[str] = []
    for name in smokes(tests):
        lines = (tests / f"{name}.gd").read_text(encoding="utf-8").split("\n")
        for number, line in enumerate(lines[:10], 1):
            match = WORLD.match(line)
            if not match:
                continue
            if number != 2:
                problems.append(f"tests/{name}.gd: `# world:` stands on line {number}, not the second line")
            elif match.group(1) != "readonly":
                problems.append(f"tests/{name}.gd: `# world: {match.group(1)}` is not `# world: readonly`")
    return problems


MAP_READ = re.compile(r"\bload_real_map\b|\breal_map_path\b|\bopen_baked_map\b|\bopen_baked_parts\b|\bMapSource\b|\bReadonlyWorld\b|\bBakeFolder\b|\bMapBake\b|\bHeadlessWorld\b|"
                      r"world\.tscn|--map=|--release|data/world/")
HELPER = re.compile(r"res://tests/(\w+\.gd)")


def reads_the_map(name: str, tests: Path = TESTS) -> bool:
    waits, seen = [f"{name}.gd"], {"test_support.gd"}
    while waits:
        script = waits.pop()
        if script in seen or not (tests / script).is_file():
            continue
        seen.add(script)
        source = (tests / script).read_text(encoding="utf-8")
        if MAP_READ.search(source):
            return True
        waits.extend(HELPER.findall(source))
    return False


def idle_map_problems(declared: dict[str, list[str]], tests: Path = TESTS) -> list[str]:
    return [f"tests/{name}.gd: tier `map`, but it opens no real map and no baked file: tier `fast`"
            for name, words in declared.items() if words[:1] == ["map"] and not reads_the_map(name, tests)]


def smokes(tests: Path = TESTS, tracked: bool = False) -> list[str]:
    """The smokes in the folder; tracked: the smokes the index holds, whatever lies in the folder (a landing lists what
    its commit has: a file only on disk is not listed, one deleted in the index is dropped, one missing on disk stays)."""
    if not tracked:
        return sorted(p.stem for p in tests.glob("*_smoke.gd"))
    folder = tests.relative_to(ROOT).as_posix()
    done = subprocess.run(["git", "-C", str(ROOT), "ls-files", "--", f"{folder}/*_smoke.gd"], capture_output=True, text=True, check=True)
    return sorted(Path(line).stem for line in done.stdout.split("\n") if line and Path(line).parent.as_posix() == folder)


def generate(tiers_text: str, declared: dict[str, list[str]]) -> str:
    """tiers_text with each smoke's entry line rewritten from its declaration; unseen declared smokes are appended and
    the entry line of a smoke that is gone is dropped."""
    out: list[str] = []
    seen: set[str] = set()
    for line in tiers_text.split("\n"):
        body, hash_, comment = line.partition("#")
        words = body.split()
        name = words[0] if words else ""
        if name in seen:
            continue
        if name:
            seen.add(name)
        if name in declared:
            text = " ".join([name, *declared[name]])
            out.append(text + ("  #" + comment if hash_ else ""))
        elif not name or name == "python_unittests" or ("@" in name and name.split("@", 1)[0] in declared):
            out.append(line)
    tail = [n for n in declared if n not in seen]
    if tail:
        while out and out[-1] == "":
            out.pop()
        out.extend(" ".join([n, *declared[n]]) for n in tail)
        out.append("")
    return "\n".join(out)


def declarations(tests: Path = TESTS, tracked: bool = False) -> tuple[dict[str, list[str]], list[str]]:
    declared: dict[str, list[str]] = {}
    missing: list[str] = []
    for name in smokes(tests, tracked):
        words = header_words(tests / f"{name}.gd", tracked)
        if words:
            declared[name] = words
        else:
            missing.append(name)
    return declared, missing


def check(tests: Path = TESTS) -> list[str]:
    declared, missing = declarations(tests)
    problems = [f"tests/{n}.gd has no `# tier:` line as its first line" for n in missing]
    current = (tests / "tiers.txt").read_text(encoding="utf-8")
    listed: dict[str, list[str]] = {}
    seen: set[str] = set()
    for line in current.split("\n"):
        words = line.split("#", 1)[0].split()
        if not words:
            continue
        name = words[0]
        if name in seen:
            problems.append(f"{name}: duplicate in tests/tiers.txt")
        seen.add(name)
        if len(words) < 2 or words[1] not in {"fast", "map", "capture", "live", "nightly", "parked"}:
            problems.append(f"{name}: missing or unknown tier")
        if "@" in name:
            if name.split("@", 1)[0] not in declared:
                problems.append(f"{name}: variant without a smoke")
        else:
            listed[name] = words[1:]
    for name, words in declared.items():
        if words[0] in ("",) or not words:
            problems.append(f"tests/{name}.gd: empty `# tier:` line")
        elif name in listed and listed[name] != words:
            problems.append(f"{name}: header says `{' '.join(words)}`, tests/tiers.txt says `{' '.join(listed[name])}`")
        elif name not in listed:
            problems.append(f"{name}: not in tests/tiers.txt (run tools/tiers.py --write)")
    for name in listed:
        if name not in declared and name != "python_unittests" and (tests / f"{name}.gd").is_file():
            problems.append(f"{name}: tests/tiers.txt lists it, its file has no header")
    problems.extend(world_problems(tests))
    problems.extend(idle_map_problems(declared, tests))
    if not problems and generate(current, declared) != current:
        problems.append("tests/tiers.txt differs from its generation (run tools/tiers.py --write)")
    return problems


def migrate(tests: Path = TESTS) -> int:
    listed: dict[str, list[str]] = {}
    for line in (tests / "tiers.txt").read_text(encoding="utf-8").split("\n"):
        words = line.split("#", 1)[0].split()
        if len(words) >= 2 and "@" not in words[0]:
            listed[words[0]] = words[1:]
    changed = 0
    for name in smokes(tests):
        path = tests / f"{name}.gd"
        if header_words(path) is None:
            text = path.read_text(encoding="utf-8")
            path.write_text(f"# tier: {' '.join(listed.get(name, ['map']))}\n" + text, encoding="utf-8")
            changed += 1
    return changed


def main(argv: list[str]) -> int:
    if "--migrate" in argv:
        print(f"{migrate()} smokes got a header")
        return 0
    if "--tracked" in argv and "--write" not in argv:
        print("tiers: --tracked goes with --write", file=sys.stderr)
        return 2
    if "--write" in argv:
        declared, missing = declarations(tracked="--tracked" in argv)
        if missing:
            print("no header:", ", ".join(missing), file=sys.stderr)
            return 1
        current = TIERS.read_text(encoding="utf-8")
        TIERS.write_text(generate(current, declared), encoding="utf-8")
        return 0
    problems = check()
    for problem in problems:
        print(problem, file=sys.stderr)
    if not problems:
        print("tiers: declarations and tests/tiers.txt agree")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
