from __future__ import annotations

import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BINDINGS = ROOT / "data/config/system/keys.txt"
SKILLS = ROOT / "data/ui/skills.json"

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

    def test_default_door_and_combat_bindings(self) -> None:
        by_key = {(context, event, written): command for _, context, event, written, command in entries()}
        for number in range(1, 13):
            wanted = "#prompt bug report: #createticket $0" if number == 11 else f"#slot {number}"
            assert by_key[("play", "", f"F{number}")] == wanted
        assert by_key[("play", "", "Shift+F9")] == "#rescue worst"
        for number in (1, 2, 3, 4, 9, 12):
            assert ("play", "", f"Ctrl+F{number}") in by_key
        for digit in range(1, 10):
            assert ("play", "", str(digit)) not in by_key
        for digit, direction in [("8", "north"), ("4", "west"), ("2", "south"), ("6", "east"), ("7", "up"), ("1", "down")]:
            assert by_key[("play", "", f"Ctrl+Keypad {digit}")] == f"open $map.door.{direction} {direction}"
            assert by_key[("play", "", f"Alt+Keypad {digit}")] == f"close $map.door.{direction} {direction}"
            assert by_key[("play", "", f"Shift+Keypad {digit}")] == f"#var door=$map.door.{direction} {direction}"
        assert by_key[("play", "", "Ctrl+Keypad 5")] == "open $door"
        assert by_key[("play", "", "Alt+Keypad 5")] == "close $door"
        assert by_key[("play", "", "Shift+Keypad 5")] == "#var door=exit"

    def test_everyday_keys(self) -> None:
        by_key = {(context, event, written): command for _, context, event, written, command in entries()}
        expected = {
            "F": "look", "C": "score", "O": "#comms", "Y": "#prompt -value=$target target: #var target=$0",
            "Z": "#peek exits", "U": "pursue", "Alt+U": "track",
            "X": "#prompt -value=$door door: #var door=$0", "Shift+X": "#var door=exit",
            "F1": "#slot 1", "Shift+F": "escape", "H": "#change mood swap", "J": "#change cast swap",
            "Ctrl+H": "#cycle mood", "Ctrl+J": "#cycle cast", "Physical QuoteLeft": "#peek stat",
        }
        wrong = {key: by_key.get(("play", "", key)) for key, command in expected.items()
                 if by_key.get(("play", "", key)) != command}
        assert not wrong, wrong
        assert ("play", "", "L") not in by_key
        removed = {chord(key) for key in ("Ctrl+T", "Ctrl+D", "Ctrl+M")}
        assert not [written for _, _, _, written, _ in entries() if chord(written) in removed]

    def test_f_keys_drive_slots_and_f11_reports_a_bug(self) -> None:
        bug = {written: command for _, _, _, written, command in entries() if "#createticket" in command}
        assert bug == {"F11": "#prompt bug report: #createticket $0"}, bug
        slot_binds = {written: command for _, _, _, written, command in entries() if command.startswith("#slot")}
        assert slot_binds == {f"F{n}": f"#slot {n}" for n in range(1, 13) if n != 11}, slot_binds

    def test_default_slot_contents(self) -> None:
        data = json.loads(SKILLS.read_text(encoding="utf-8"))
        slots = data["default_slots"]
        assert slots["skills"]["0"] == {"label": "Kill", "command": "kill $target"}
        assert slots["skills"]["4"] == {"label": "Open", "command": "open $door"}
        assert slots["skills"]["5"] == {"label": "Close", "command": "close $door"}
        assert slots["spells"]["0"] == {"label": "Unlock", "command": "unlock $door"}
        assert slots["spells"]["1"] == {"label": "Lock", "command": "lock $door"}

    def test_alt_digits_press_the_quick_action_bar(self) -> None:
        by_key = {(context, event, written): command for _, context, event, written, command in entries()}
        for number in range(1, 7):
            assert by_key[("play", "", f"Alt+{number}")] == f"#quick {number}"

    def test_character_templates_place_starters_in_slots(self) -> None:
        templates = ROOT / "data/config/templates/characters"
        expected_slots = {
            "warrior": {2: "bash", 3: "bash $target", 4: "bash dis $target"},
            "mage": {
                2: "cast 'burning hands' $target",
                3: "cast 'lightning bolt' $target",
                4: "cast 'fireball' $target",
                10: "cast 'break door' $door",
                12: "cast 'block door' $door",
            },
            "healer": {
                2: "cast 'burning hands' $target",
                3: "cast 'lightning bolt' $target",
                4: "cast 'harm' $target",
            },
            "scout": {2: "shoot $target", 3: "backstab $target", 4: "shoot"},
            "ranger": {2: "shoot $target", 3: "backstab $target", 4: "shoot"},
        }
        for name, wanted in expected_slots.items():
            lines = (templates / f"{name}.txt").read_text(encoding="utf-8").splitlines()
            binds = {}
            slotted = {}
            for raw in lines:
                stripped = raw.strip()
                if stripped.startswith("#bind "):
                    key, _, cmd = stripped[len("#bind "):].partition("=")
                    binds[key.strip()] = cmd.strip()
                elif stripped.startswith("#button -slot "):
                    rest = stripped[len("#button -slot "):].strip()
                    num_str, _, after = rest.partition(" ")
                    _, _, cmd = after.partition("=")
                    slotted[int(num_str)] = cmd.strip()
            assert slotted == wanted, (name, slotted, wanted)
            for fkey in ("F2", "F3", "F4", "F10", "F12"):
                assert fkey not in binds, (name, fkey, binds)
            if name == "scout":
                assert binds.get("Alt+F11") == "pick $door"


if __name__ == "__main__":
    unittest.main()
