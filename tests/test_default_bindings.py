"""The shipped key map (data/profiles/default/bindings.txt) keeps the rules of FEAT.478 and Fable's plan section 2.

- No input is bound twice in a context: a key's press side (no event word, `press:`, `hold:`) is one slot and its
  `release:` side another (InputBindings.slot_of()), a combo and a click one each.
- No reserved chord is a default (PLAN 2.4): what the system or the desktop takes (Alt+F4, Alt+Tab, Alt+Space, the
  Meta key with anything, Ctrl+Alt+F1-F12, Ctrl+Alt+Delete, PrintScreen) and the command line's own editing keys
  (InputBindings.TAKEN_WHILE_TYPING). Ctrl+Shift+Escape is not refused here: the user made the keys window's fallback a
  default binding like every other key ("All keys have to be redefinable", FEAT.478's answer), against PLAN 2.4.

    python3 -m unittest tests/test_default_bindings.py
"""

from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BINDINGS = ROOT / "data/profiles/default/bindings.txt"
RESOLVER = ROOT / "src/runtime/hud/input_bindings.gd"

CONTEXTS = ("dialog", "text", "play", "global")
EVENTS = ("press", "release", "hold")
MODIFIERS = ("ctrl", "alt", "shift", "meta")
ALIASES = {"esc": "escape", "del": "delete", "return": "enter", "pgup": "pageup", "pgdown": "pagedown"}


def taken_while_typing() -> list[str]:
    text = RESOLVER.read_text(encoding="utf-8")
    found = re.search(r"const TAKEN_WHILE_TYPING: Array\[String\] = \[(.*?)\]", text, re.S)
    assert found, "InputBindings.TAKEN_WHILE_TYPING is where the command line's own keys are listed"
    return re.findall(r'"([^"]+)"', found.group(1))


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
        typing = {chord(written) for written in taken_while_typing()}
        bad = []
        for number, context, _event, written, _command in entries():
            mods, keys = chord(written)
            why = reserved(mods, keys)
            if not why and (mods, keys) in typing:
                why = "the command line keeps it for its own editing"
            if why:
                bad.append(f"line {number}: {context}:{written}: {why}")
        assert not bad, "\n".join(bad)

    def test_the_file_is_read(self) -> None:
        # Guards the two tests above against an empty read (a renamed file, a changed line form).
        assert len(entries()) > 50


if __name__ == "__main__":
    unittest.main()
