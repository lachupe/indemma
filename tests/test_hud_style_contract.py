"""The UI guide's ratchets: docs/current/ui-style.md section 15 (the Fable review of 2026-12-03, slice A).

Each rule forbids an old way in the HUD's code (src/runtime/hud) outside the files that own it. Where code still holds
the old way, its count is capped in tests/hud_style_ratchet.json: a count may only fall (lower the ceiling in the
branch that removes cases), never rise without the user's word (AGENTS.md, "Verify"). A ceiling of 0 is the rule held.

- colour_literal: a `Color(<number>...` outside ui_theme.gd (the theme files' one reader) and hud_style.gd's constants (guide 3.2 (3));
- hover_override: `add_theme_stylebox_override("hover", ...)` outside hud_style.gd (guide 5.3: the theme draws hover);
- separator_node: `HSeparator.new()` / `VSeparator.new()` outside hud_style.gd (guide 4.4: HudStyle.rule());
- odd_gap: a `separation` constant override whose value is not in the spacing scale (guide 4.1, HudStyle.GAPS);
- odd_font_size: a literal font size override outside the type scale (guide 2.2);
- own_width: `custom_minimum_size.x = <CONSTANT>` or `custom_minimum_size = Vector2(<CONSTANT>, ...)` on a window's
  root (guide 8.2: the window names its class, WindowPlace.fit());
- tooltip_sentence: a tooltip literal that explains instead of naming (guide 7.2-7.3, ADR 0226): over 80 characters,
  or two sentences. A game-information hover (an item, a spell or skill, an effect, a mob, a figure: ADR 0226 as the
  user amended it, 2026-12-03) explains freely; it is set through HudStyle.game_info(), the one marker, and a line
  that calls it is not counted;
- fixed_colour_constant (FEAT.493; THEME.md 5.4), over all of src/runtime: a read of one of HudStyle's fixed colour
  constants (`HudStyle.TEXT`, `DIM`, `TITLE`, `DENSE`, `GROUND`, `EDGE`, `ACCENT`, `WARNING`, `DANGER`, `SOFT`,
  `FAINT`), each read counted, and a colour taken from the default palette instead of the live one
  (`UiTheme.colour(UiTheme.DEFAULT, ...)`, `UiTheme.palette(UiTheme.DEFAULT)`, the old `preset_colour(`). Inside
  hud_style.gd its bare reads count too: only the constants' own definitions are free. ui_theme.gd and hud_palette.gd
  own the default palette. The constants are the default's values, so a control built from one keeps it under every
  other palette; tests/hud_palette_smoke.gd's swap names those it finds. Ends at 0, then the constants go.
- theme_connect, over all of src/runtime: a `theme_changed` connected outside hud_style.gd. A handler that writes its
  control's theme (an override, a box's colour) is a theme change once more and re-enters itself, or ping-pongs with a
  second handler on the same control (the door row's endless recursion, 2026-12-09; the target bar's, 2026-12-04).
  HudStyle.on_theme() is the one way: its writers never run again for the changes their own writing gives.
- theme_notification, over all of src/runtime: NOTIFICATION_THEME_CHANGED outside hud_style.gd and hud_palette.gd (which
  sends it down the tree): a _notification repaint runs outside on_theme()'s guard.

Beside the ratchets: every colour token written into HudStyle.text(), tint(), label() or colour_words() has a style, a
label variation or, for a button, the palette itself.

    python3 -m unittest tests.test_hud_style_contract
    python3 tests/test_hud_style_contract.py --counts     # today's counts per rule and file
"""
import glob
import json
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDER = os.path.join(ROOT, "src", "runtime", "hud")
RATCHET = os.path.join(ROOT, "tests", "hud_style_ratchet.json")
RUNTIME = os.path.join(ROOT, "src", "runtime")

## The files that own a rule's old way: they may hold it.
OWNERS = {
    "colour_literal": {"ui_theme.gd", "hud_style.gd"},
    "hover_override": {"hud_style.gd"},
    "separator_node": {"hud_style.gd"},
    "odd_gap": set(),
    "odd_font_size": {"hud_style.gd"},
    "own_width": {"window_place.gd"},
    "tooltip_sentence": set(),
    "fixed_colour_constant": {"ui_theme.gd", "hud_palette.gd"},
    "theme_connect": {"hud_style.gd"},
    "theme_notification": {"hud_style.gd", "hud_palette.gd"},
}

GAPS = {0, 2, 4, 8, 12, 16, 24}
## HUD sizes 10/11/12/14/16/20 and the windows' 11/12/13/14/16 (ADR 0224); 28 the action cells' glyphs.
FONT_SIZES = {10, 11, 12, 13, 14, 16, 20}

PATTERNS = {
    "colour_literal": re.compile(r"\bColor\(\s*[0-9.]"),
    "hover_override": re.compile(r"add_theme_stylebox_override\(\s*&?\"hover\""),
    "separator_node": re.compile(r"\b[HV]Separator\.new\(\)"),
    "own_width": re.compile(r"^\s*(?:self\.)?custom_minimum_size(?:\.x\s*=\s*[A-Z][A-Z_0-9]*\b|\s*=\s*Vector2\(\s*[A-Z][A-Z_0-9]*\b)"),
}
GAP = re.compile(r"add_theme_constant_override\(\s*&?\"separation\"\s*,\s*(-?\d+)\s*\)")
FONT = re.compile(r"add_theme_font_size_override\(\s*&?\"font_size\"\s*,\s*(\d+)\s*\)")
TOOLTIP = re.compile(r"tooltip_text\s*=\s*\"((?:[^\"\\]|\\.)*)\"")
SENTENCES = re.compile(r"[a-z]\.\s+[A-Z]|;\s")
## The marker of a game-information hover (HudStyle.game_info()): its words may explain.
GAME_INFO = re.compile(r"\bgame_info\(")
FIXED_NAMES = r"(?:TEXT|DIM|TITLE|DENSE|GROUND|EDGE|ACCENT|WARNING|DANGER|SOFT|FAINT)"
FIXED_READ = re.compile(r"\bHudStyle\." + FIXED_NAMES + r"\b")
## Inside hud_style.gd a constant is read by its bare name; its definition (`const NAME :=`) is free.
FIXED_BARE = re.compile(r"(?<![.\w])" + FIXED_NAMES + r"\b")
FIXED_DEFINED = re.compile(r"^\s*const\s")
THEME_CONNECT = re.compile(r"\btheme_changed\.connect\(|connect\(\s*&?\"theme_changed\"")
THEME_NOTIFICATION = re.compile(r"\bNOTIFICATION_THEME_CHANGED\b")
DEFAULT_PALETTE = re.compile(r"\bpreset_colour\(|\bUiTheme\.(?:colour|palette)\(\s*UiTheme\.DEFAULT\b")


## HudStyle's makers of a tinted label; inside hud_style.gd they are called by their bare names.
TINTING = re.compile(r"\bHudStyle\.(text|tint|label|colour_words)\(")
TINTING_BARE = re.compile(r"(?<![\w.])(?<!func )(text|tint|label|colour_words)\(")
TOKEN = re.compile(r"&\"([a-z_0-9]+)\"")
VARIATION = re.compile(r"&\"Hud\w+\":\s*&\"([a-z_0-9]+)\"")


def arguments(text, start):
    """The call's arguments, from just after its opening parenthesis to the one that closes it."""
    depth = 1
    for index in range(start, len(text)):
        depth += {"(": 1, ")": -1}.get(text[index], 0)
        if depth == 0:
            return text[start:index]
    return text[start:]


def unstyled_tokens():
    """Every token written into a tinting call that HudStyle.tint() cannot colour: it has no label variation, and the
    control is not a button the same file declares (a button follows any palette token)."""
    with open(os.path.join(FOLDER, "ui_theme.gd"), encoding="utf-8") as handle:
        table = handle.read().split("const LABEL_VARIATIONS", 1)[1].split("}", 1)[0]
    styled = set(VARIATION.findall(table))
    found = []
    for path in sorted(glob.glob(os.path.join(ROOT, "src", "**", "*.gd"), recursive=True)):
        with open(path, encoding="utf-8") as handle:
            text = "\n".join(code(line) for line in handle.read().splitlines())
        pattern = TINTING_BARE if os.path.basename(path) == "hud_style.gd" else TINTING
        for match in pattern.finditer(text):
            given = arguments(text, match.end())
            control = given.split(",", 1)[0].strip()
            if match.group(1) == "tint" and re.search(
                    r"\bvar %s\b\s*(?::\s*Button\b|:?=\s*Button\.new\()" % re.escape(control), text):
                continue
            for token in TOKEN.findall(given):
                if token not in styled:
                    found.append("%s:%d: %s" % (os.path.relpath(path, ROOT), text.count("\n", 0, match.start()) + 1, token))
    return found


def code(line):
    return line.split("#", 1)[0]


def findings():
    """{rule: {file: [lines]}} for every rule."""
    found = {rule: {} for rule in OWNERS}
    for path in sorted(glob.glob(os.path.join(FOLDER, "**", "*.gd"), recursive=True)):
        name = os.path.basename(path)
        with open(path, encoding="utf-8") as handle:
            text = handle.read().splitlines()
        for number, raw in enumerate(text, 1):
            line = code(raw)
            hits = []
            for rule, pattern in PATTERNS.items():
                if pattern.search(line):
                    hits.append(rule)
            for match in GAP.finditer(line):
                if int(match.group(1)) not in GAPS:
                    hits.append("odd_gap")
            for match in FONT.finditer(line):
                if int(match.group(1)) not in FONT_SIZES:
                    hits.append("odd_font_size")
            for match in ([] if GAME_INFO.search(line) else TOOLTIP.finditer(raw)):
                words = match.group(1)
                if len(words) > 80 or SENTENCES.search(words):
                    hits.append("tooltip_sentence")
            for rule in hits:
                if name in OWNERS[rule]:
                    continue
                found[rule].setdefault(os.path.relpath(path, ROOT), []).append("%d: %s" % (number, raw.strip()))
    for path in sorted(glob.glob(os.path.join(RUNTIME, "**", "*.gd"), recursive=True)):
        name = os.path.basename(path)
        with open(path, encoding="utf-8") as handle:
            text = handle.read().splitlines()
        for number, raw in enumerate(text, 1):
            line = code(raw)
            reads = len(FIXED_READ.findall(line))
            if name == "hud_style.gd" and not FIXED_DEFINED.match(line):
                reads += len(FIXED_BARE.findall(line))
            if name not in OWNERS["fixed_colour_constant"]:
                reads += len(DEFAULT_PALETTE.findall(line))
            if THEME_CONNECT.search(line) and name not in OWNERS["theme_connect"]:
                found["theme_connect"].setdefault(os.path.relpath(path, ROOT), []).append("%d: %s" % (number, raw.strip()))
            if THEME_NOTIFICATION.search(line) and name not in OWNERS["theme_notification"]:
                found["theme_notification"].setdefault(os.path.relpath(path, ROOT), []).append("%d: %s" % (number, raw.strip()))
            for _ in range(reads):
                found["fixed_colour_constant"].setdefault(os.path.relpath(path, ROOT), []).append(
                    "%d: %s" % (number, raw.strip()))
    return found


def counts():
    return {rule: sum(len(lines) for lines in files.values()) for rule, files in findings().items()}


class HudStyleContract(unittest.TestCase):
    def test_ratchets_do_not_rise(self):
        with open(RATCHET, encoding="utf-8") as handle:
            ceilings = json.load(handle)["ceilings"]
        found = findings()
        for rule, files in found.items():
            with self.subTest(rule=rule):
                total = sum(len(lines) for lines in files.values())
                ceiling = int(ceilings.get(rule, 0))
                listing = "\n".join("%s:%s" % (path, line) for path, lines in files.items() for line in lines[:3])
                self.assertLessEqual(total, ceiling,
                                     "%s: %d found, ceiling %d (docs/current/ui-style.md; lower the ceiling when you "
                                     "remove cases, never raise it):\n%s" % (rule, total, ceiling, listing))

    def test_every_tint_token_has_a_style(self):
        self.assertEqual(unstyled_tokens(), [], "add a label variation (UiTheme.LABEL_VARIATIONS, then tools/hud_theme_bake.gd)")

    def test_every_rule_has_a_ceiling(self):
        with open(RATCHET, encoding="utf-8") as handle:
            ceilings = json.load(handle)["ceilings"]
        self.assertEqual(sorted(ceilings), sorted(OWNERS))


if __name__ == "__main__":
    if "--counts" in sys.argv:
        for rule, files in findings().items():
            print("%s: %d" % (rule, sum(len(lines) for lines in files.values())))
            if "-v" in sys.argv:
                for path, lines in files.items():
                    print("   %s %d" % (path, len(lines)))
        sys.exit(0)
    unittest.main()
