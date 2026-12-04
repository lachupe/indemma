#!/usr/bin/env python3
"""Says whether two release builds of one commit gave the same bytes (FIX.802): the check that holds reproducibility.

    python3 tools/release/same_build.py A B

A and B are two tools/release/build.sh output folders of the same platform. Every entry of A's packs/manifest.json
(the engine's files, the code pack, every pack, the launcher) is compared with B's by its files' sha256 and its
`content`; for a pack that differs, the files inside it that differ are named (res:// path), which points at the stage
that is not deterministic (an import, the export's conversion, the packer). Release name, serial, versions and the
signature are left aside: they differ by design. Exit 0 when every entry is the same, 1 when one differs, 2 on a
missing manifest.

Run it after building a platform twice at one commit (release check, docs/manual/releasing.md); builds that differ
make every update fetch unchanged files again (ADR 0193's one base plus one delta).
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import packer  # noqa: E402


def load(folder):
    path = os.path.join(folder, "packs/manifest.json")
    if not os.path.isfile(path):
        raise SystemExit(f"same_build: no manifest at {path}")
    with open(path) as handle:
        return {p["name"]: p for p in json.load(handle)["packs"]}


def files_of(entry):
    """(file, sha256) of each file an entry installs: an engine's parts, else its one file."""
    return [(p["file"], p["sha256"]) for p in entry.get("parts") or [entry]]


def pack_differences(a_path, b_path):
    """The res:// paths whose bytes differ between two packs, those only in one, and a note when the order differs."""
    a = {e.path: e.data for e in packer.read_pck(a_path)[1]}
    b = {e.path: e.data for e in packer.read_pck(b_path)[1]}
    out = [p for p in sorted(a.keys() & b.keys()) if a[p] != b[p]]
    out += [f"{p} (only in A)" for p in sorted(a.keys() - b.keys())]
    out += [f"{p} (only in B)" for p in sorted(b.keys() - a.keys())]
    if not out and list(a) != list(b):
        out.append("(same files, other order)")
    return out


def compare(a_dir, b_dir):
    """Lines naming every difference; empty when the builds are the same."""
    a, b = load(a_dir), load(b_dir)
    lines = []
    for name in sorted(a.keys() | b.keys()):
        if name not in a or name not in b:
            lines.append(f"{name}: only in {'A' if name in a else 'B'}")
            continue
        fa, fb = files_of(a[name]), files_of(b[name])
        if fa == fb and a[name].get("content") == b[name].get("content"):
            continue
        sums_b = dict(fb)
        changed = [f for f, s in fa if sums_b.get(f) != s] + [f for f, _ in fb if f not in dict(fa)]
        lines.append(f"{name}: {', '.join(changed) or 'content sum'} differ")
        for file in changed:
            pa, pb = os.path.join(a_dir, file), os.path.join(b_dir, file)
            if file.endswith(".pck") and os.path.isfile(pa) and os.path.isfile(pb):
                inner = pack_differences(pa, pb)
                lines += [f"  {p}" for p in inner[:20]]
                if len(inner) > 20:
                    lines.append(f"  ... {len(inner) - 20} more")
    return lines


def main(argv):
    if len(argv) != 2:
        print(__doc__.splitlines()[2].strip(), file=sys.stderr)
        return 2
    lines = compare(*argv)
    for line in lines:
        print(line)
    print(f"same_build: {'the builds differ' if lines else 'the same bytes'}", file=sys.stderr)
    return 1 if lines else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
