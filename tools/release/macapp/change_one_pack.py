#!/usr/bin/env python3
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(1, os.path.dirname(os.path.dirname(os.path.dirname(HERE))))
import packer  # noqa: E402
import packs as pack_rules  # noqa: E402

KEPT = (pack_rules.CODE, packer.PLAYDATA, packer.ENGINE, packer.LAUNCHER)


def change(source, dest):
    rules = pack_rules.load()
    godot, files = packer.read_pck(source)
    grouped, _, _ = packer.assign(files, rules, {}, None)
    for name in sorted(grouped):
        if name in KEPT:
            continue
        for entry in grouped[name]:
            if entry.path.startswith(packer.GODOT_DIR):
                continue
            added = packer.Entry(os.path.dirname(entry.path) + "/macos-check.txt", b"macos release check\n")
            again, _, _ = packer.assign([added], rules, {}, None)
            if name in again:
                packer.write_pck(dest, godot, files + [added])
                return name
    raise SystemExit("change_one_pack: no pack to add a file to besides " + ", ".join(KEPT))


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("usage: change_one_pack.py FULL.pck OUT.pck")
    print(change(sys.argv[1], sys.argv[2]))
