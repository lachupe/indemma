"""Every session reader is built in the composition root.

A script of src/runtime/session that listens on the router (`PackageRouter.of(`) is constructed in src/ only by
SessionReaders.build() (src/runtime/session/session_readers.gd) or by its own static helpers, unless
tests/session_readers_smoke.gd's OUTSIDE names it with its owner. A reader built anywhere else misses the registry's
forget(reason) and clock (AvatarState, FEAT.477; TradeState, built by the trade windows; hunt 2026-12-09).

    python3 -m unittest tests.test_session_readers_root
"""
import glob
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SESSION = os.path.join(ROOT, "src", "runtime", "session")
SRC = os.path.join(ROOT, "src")
ROOT_FILE = "session_readers.gd"
SMOKE = os.path.join(ROOT, "tests", "session_readers_smoke.gd")


def outside():
    with open(SMOKE, encoding="utf-8") as handle:
        text = handle.read()
    block = re.search(r"const OUTSIDE\b[^{]*\{(.*?)\n\}", text, re.S)
    return set(re.findall(r"\"([\w]+\.gd)\"\s*:", block.group(1))) if block else set()


def readers():
    found = {}
    for path in sorted(glob.glob(os.path.join(SESSION, "*.gd"))):
        with open(path, encoding="utf-8") as handle:
            text = handle.read()
        if "PackageRouter.of(" not in text:
            continue
        declared = re.search(r"^class_name\s+(\w+)", text, re.M)
        found[os.path.basename(path)] = declared.group(1) if declared else None
    return found


def constructions():
    wanted = readers()
    exempt = outside()
    hits = []
    for path in sorted(glob.glob(os.path.join(SRC, "**", "*.gd"), recursive=True)):
        name = os.path.basename(path)
        if path == os.path.join(SESSION, ROOT_FILE):
            continue
        with open(path, encoding="utf-8") as handle:
            lines = handle.read().splitlines()
        aliases = {}
        for line in lines:
            for alias, target in re.findall(r"const\s+(\w+)\s*(?::\s*\w+\s*)?=\s*preload\(\"res://src/runtime/session/(\w+\.gd)\"\)", line):
                aliases[alias] = target
        for number, raw in enumerate(lines, 1):
            line = raw.split("#", 1)[0]
            for file, declared in wanted.items():
                if file in exempt or (path.startswith(SESSION) and name == file):
                    continue
                names = [declared] if declared else []
                names += [alias for alias, target in aliases.items() if target == file]
                direct = "preload(\"res://src/runtime/session/%s\").new(" % file
                if direct in line or any(re.search(r"\b%s\.new\(" % re.escape(n), line) for n in names):
                    hits.append("%s:%d builds %s: %s" % (os.path.relpath(path, ROOT), number, file, raw.strip()))
    return hits


class SessionReadersRoot(unittest.TestCase):
    def test_readers_are_built_in_the_root(self):
        hits = constructions()
        self.assertEqual(hits, [], "build these in SessionReaders.build() and hand them out from the registry:\n"
                         + "\n".join(hits))

    def test_outside_is_read(self):
        self.assertIn("mume_link.gd", outside())


if __name__ == "__main__":
    unittest.main()
