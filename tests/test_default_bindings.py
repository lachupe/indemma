from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BINDINGS = ROOT / "data/config/system/keys.txt"

CONTEXTS = ("dialog", "text", "line", "play", "global")
EVENTS = ("press", "release", "hold")
MODIFIERS = ("ctrl", "alt", "shift", "meta")
ALIASES = {"esc": "escape", "del": "delete", "return": "enter", "pgup": "pageup", "pgdown": "pagedown"}


def key_name(word: str) -> str:
    name = word.strip().lower().replace("_", " ")
    for prefix in ("keypad", "kp"):
        if name.startswith(prefix) and len(name) > len(prefix):
            return "keypad " + name[len(prefix):].strip()
    name = name.replace(" ", "")
    return ALIASES.get(name, name)


def chord(written: str) -> tuple[frozenset[str], tuple[str, ...]]:
    """(modifiers, keys) of an input as written; a click's button counts as its key."""
    mods: set[str] = set()
    keys: list[str] = []
    for part in written.split("+"):
        word = part.strip().lower()
        if word in MODIFIERS:
            mods.add(word)
        else:
            keys.append(key_name(part))
    return frozenset(mods), tuple(sorted(keys))


def entries() -> list[tuple[int, str, str, str, str]]:
    """(line, context, event, input, command) of every #bind line."""
    out = []
    for number, raw in enumerate(BINDINGS.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.strip()
        if not line.startswith("#bind "):
            continue
        written, _, command = line[len("#bind "):].partition("=")
        context, event = "play", ""
        head, colon, rest = written.partition(":")
        if colon and head.strip().lower() in CONTEXTS:
            context, written = head.strip().lower(), rest
        head, colon, rest = written.partition(":")
        if colon and head.strip().lower() in EVENTS:
            event, written = head.strip().lower(), rest
        out.append((number, context, event, written.strip(), command.strip()))
    return out


def reserved(mods: frozenset[str], keys: tuple[str, ...]) -> str:
    """Why a chord is reserved, "" when it is not."""
    if "meta" in mods or "meta" in keys:
        return "the Meta (Windows) key belongs to the desktop"
    if keys == ("printscreen",) or keys == ("print",):
        return "PrintScreen belongs to the desktop"
    if mods == frozenset({"alt"}) and keys in (("f4",), ("tab",), ("space",)):
        return "Alt+F4, Alt+Tab and Alt+Space belong to the window manager"
    if mods == frozenset({"ctrl", "alt"}) and len(keys) == 1:
        key = keys[0]
        if key == "delete" or re.fullmatch(r"f([1-9]|1[0-2])", key):
            return "Ctrl+Alt+Delete and Ctrl+Alt+F1-F12 belong to the system (Linux consoles)"
    return ""


class TheShippedKeys(unittest.TestCase):
    def test_no_input_bound_twice_in_a_context(self) -> None:
        seen: dict[tuple, int] = {}
        twice = []
        for number, context, event, written, _command in entries():
            side = "release" if event == "release" else "press"
            slot = (context, side, chord(written))
            if slot in seen:
                twice.append(f"line {number}: {context}:{written} ({side}) is bound on line {seen[slot]} too")
            seen.setdefault(slot, number)
        assert not twice, "\n".join(twice)

    def test_no_reserved_chord_is_a_default(self) -> None:
        bad = []
        for number, context, _event, written, _command in entries():
            mods, keys = chord(written)
            why = reserved(mods, keys)
            if why:
                bad.append(f"line {number}: {context}:{written}: {why}")
        assert not bad, "\n".join(bad)

    def test_the_file_is_read(self) -> None:
        assert len(entries()) > 50


if __name__ == "__main__":
    unittest.main()
