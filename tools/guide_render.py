#!/usr/bin/env python3
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared.paths import ROOT  # noqa: E402
from tools import guide_canvas as g  # noqa: E402
from tools.guide_pages_b import BATCH_B  # noqa: E402
from tools.guide_pages_c import BATCH_C_NEW  # noqa: E402
from tools.guide_pages_d import BATCH_C_WORLD  # noqa: E402


def shot_path(shots_dir, name):
    if not shots_dir:
        return None
    candidate = os.path.join(shots_dir, name)
    return candidate if os.path.isfile(candidate) else None


def keys_in_the_world(_shots_dir, by_cmd):
    s = g.blank(81)
    k_flee = g.key_for_command(by_cmd, lambda c: c == "#aim flee", "Space")
    k_tab = g.key_for_command(by_cmd, lambda c: c == "#target next", "Tab")
    k_inv = g.key_for_command(by_cmd, lambda c: c == "#window inventory", "I")
    k_look = g.key_for_command(by_cmd, lambda c: c == "look", "F")
    k_score = g.key_for_command(by_cmd, lambda c: c == "score", "C")
    k_exits = g.key_for_command(by_cmd, lambda c: c == "#peek exits", "Z")
    k_mood = g.key_for_command(by_cmd, lambda c: c == "#change mood swap", "H")
    k_cast = g.key_for_command(by_cmd, lambda c: c == "#change cast swap", "J")
    k_q1 = g.key_for_command(by_cmd, lambda c: c == "#quick 1", "Alt+1")
    k_q2 = g.key_for_command(by_cmd, lambda c: c == "#quick 2", "Alt+2")
    k_q3 = g.key_for_command(by_cmd, lambda c: c == "#quick 3", "Alt+3")

    g.note(s, (56, 36), "one key, one action:", 27, 1.5)
    for row, (key_txt, label, seed) in enumerate(((k_flee, "flee", 1), (k_tab, "the next target", 2), (k_inv, "what you carry", 3))):
        y = 96 + row * 82
        b = g.key_combo(s, 60, y, key_txt, size=50, seed=seed)
        g.note(s, (b[2] + 22, y + 10), label, 26, -1.5 if row % 2 == 0 else 1.5)

    for row, (key_txt, label, seed) in enumerate(((k_look, "look", 11), (k_score, "score", 12), (k_exits, "exits", 13))):
        y = 96 + row * 82
        b = g.key_combo(s, 360, y, key_txt, size=48, seed=seed, lit=False)
        g.note(s, (b[2] + 18, y + 10), label, 25, 1.2 if row % 2 == 0 else -1.2)

    b_h = g.key_combo(s, 60, 356, k_mood, size=46, seed=15, lit=False)
    b_j = g.key_combo(s, b_h[2] + 12, 356, k_cast, size=46, seed=16, lit=False)
    g.note(s, (b_j[2] + 18, 364), "swap mood & spellcasting", 24, -1.0)

    bx, by = 630, 390
    g.slots(s, bx, by)
    for i, (badge, word) in enumerate(((k_q1, "open gate"), (k_q2, "rescue Sam"), (k_q3, "escape"))):
        x0 = bx + 20 + i * 182
        s.rrect((x0, by - 72, x0 + 166, by - 14), 10, fill=g.GOLD, outline=g.INK, width=3.0, seed=20 + i)
        s.rrect((x0 + 8, by - 96, x0 + 88, by - 64), 6, fill=g.DARK, outline=g.INK, width=2.0, seed=30 + i)
        s.text((x0 + 48, by - 80), badge, g.MONO, 15, g.GOLD, "mm")
        g.note(s, (x0 + 83, by - 58), word, 22, 0, anchor="ma")
    g.note(s, (650, 168), "the quick action bar:\nwhat you can do right now", 27, -1.5)
    g.arrow(s, (830, 244), (860, 294), 14, 6)
    g.note(s, (810, 462), "your twelve slots", 24, 1.5)

    s.rrect((60, 468, 490, 526), 8, fill=g.DARK, seed=40)
    s.text((80, 486), "tell gandalf wait for m_", g.MONO, 20, g.PALE)
    g.note(s, (60, 540), "while you type, the hotkeys sleep", 25, -1.0)
    return s


def prompting_keys(_shots_dir, by_cmd):
    s = g.blank(83)
    k_gtell = g.key_for_command(by_cmd, lambda c: "gtell:" in c, "G")
    k_reply = g.key_for_command(by_cmd, lambda c: "-value=$tell" in c, "R")
    k_tell = g.key_for_command(by_cmd, lambda c: "-pick=tellers tell:" in c, "T")
    k_target = g.key_for_command(by_cmd, lambda c: "target: #var target=$0" in c, "Y")
    k_door = g.key_for_command(by_cmd, lambda c: "door: #var door=$0" in c, "X")
    k_wimpy = g.key_for_command(by_cmd, lambda c: "wimpy: wimpy $0" in c, "Ctrl+W")
    k_enter = g.key_for_command(by_cmd, lambda c: c == "#window line", "Enter")

    g.note(s, (66, 32), "a key may ask before it sends:", 27, 1.5)
    b_g = g.key_combo(s, 66, 98, k_gtell, size=54, seed=1)
    g.arrow(s, (b_g[2] + 12, 126), (222, 126), -8, 3)
    s.rrect((232, 92, 730, 162), 10, fill=g.DARK, outline=g.INK, width=3.0, seed=4)
    s.text((252, 114), "gtell:", g.MONO, 21, g.GOLD)
    s.text((346, 114), "regroup at the east gate_", g.MONO, 21, g.PALE)
    b_ent = g.key_combo(s, 756, 98, k_enter, size=54, seed=5, lit=False)
    g.note(s, (b_ent[2] + 24, 92), "MUME gets:\ntell group regroup...", 24, -1.5)

    b_r = g.key_combo(s, 66, 240, k_reply, size=52, seed=6)
    g.note(s, (b_r[2] + 22, 236), "answers whoever\ntold you last (Up/Down, Tab)", 24, 1.5)
    b_t = g.key_combo(s, 66, 356, k_tell, size=52, seed=7)
    g.note(s, (b_t[2] + 22, 352), "asks for a name,\nthen for your words", 25, -1.5)

    s.rrect((590, 266, 1130, 336), 10, fill=g.DARK, outline=g.INK, width=3.0, seed=10)
    s.text((612, 288), "tell Gandalf:", g.MONO, 21, g.GOLD)
    s.text((806, 288), "where now?_", g.MONO, 21, g.PALE)
    g.arrow(s, (496, 274), (582, 296), -12, 11)
    g.note(s, (600, 360), "opens in the middle of the screen;\nEscape closes it and sends nothing", 24, 1.0)

    b_y = g.key_combo(s, 66, 514, k_target, size=48, seed=12)
    g.note(s, (b_y[2] + 16, 524), "set target", 24, -1.0)
    b_x = g.key_combo(s, 336, 514, k_door, size=48, seed=13)
    g.note(s, (b_x[2] + 16, 524), "set door", 24, 1.0)
    b_w = g.key_combo(s, 586, 514, k_wimpy, size=48, seed=14)
    g.note(s, (b_w[2] + 16, 524), "set wimpy", 24, -1.0)
    return s


def words_and_commands(shots_dir, by_cmd):
    s = g.blank(31)
    k_enter = g.key_for_command(by_cmd, lambda c: c == "#window line", "Enter")
    k_esc = g.key_for_command(by_cmd, lambda c: c == "#leave", "Esc")
    k_view = g.key_for_command(by_cmd, lambda c: c == "#cycle view", "Ctrl+L")

    src = shot_path(shots_dir, "hud-calm.png") or shot_path(shots_dir, "transcript.png")
    if src:
        g.pin(s, src, (0, 862, 520, 1080), 370, 96, 540, 226, -0.8, "the Log (filtered) and command line", 2, true_colour=True)
    else:
        g.terminal(s, 420, 80, 460, 390, seed=2)

    g.note(s, (36, 76), "Log (default):\nshort filtered lines\n— chat, combat &\nevents, not room spam", 23, 1.5)
    g.arrow(s, (286, 162), (392, 262), -20, 3)

    b_ent = g.key_combo(s, 72, 376, k_enter, size=52, seed=4)
    g.note(s, (76, 444), "to type", 26, -1.5)
    g.arrow(s, (b_ent[2] + 14, 404), (392, 312), 10, 5)

    g.key_combo(s, 946, 98, k_esc, size=50, seed=6, lit=False)
    g.note(s, (946, 162), "leave command line", 23, 1.2)

    b_view = g.key_combo(s, 946, 268, k_view, size=50, seed=7)
    g.note(s, (946, 336), "Full transcript:\nevery room text,\nprompt & MUME line\n(like a classic client)", 23, -1.2)
    g.arrow(s, (b_view[0] - 12, 298), (898, 340), -18, 8)
    return s


def the_stat_corner(shots_dir, by_cmd):
    s = g.blank(85)
    k_kp = g.key_for_command(by_cmd, lambda c: c == "#peek stat", "Keypad Enter", prefer_keypad=True)
    k_left = "key left of 1"
    for cmd, keys in by_cmd.items():
        if cmd == "#peek stat" and "Physical QuoteLeft" in keys:
            k_left = g.display_key("Physical QuoteLeft")

    g.note(s, (66, 36), "bottom right of the screen:", 27, 1.5)
    num_shot = shot_path(shots_dir, "stat-numbers-crop.png")
    txt_shot = shot_path(shots_dir, "stat-text-crop.png")
    if num_shot:
        g.pin(s, num_shot, (560, 620, 1380, 1020), 60, 108, 370, 180, -1.0, "", 2, true_colour=True)
    else:
        s.rrect((76, 138, 430, 206), 8, fill=g.DARK, outline=g.INK, width=3.0, seed=2)
        s.text((100, 160), "OB 60   DB 42   PB 55", g.MONO, 22, g.PALE)
    g.note(s, (74, 326), "numbers from your last stat;\na click asks MUME again", 24, -1.5)

    g.note(s, (496, 94), "hold either key:", 24, 1.5)
    b_kp = g.key_combo(s, 488, 140, k_kp, size=48, seed=3, fsize=18)
    g.note(s, (544, 204), "or", 22, 0)
    b_l1 = g.key_combo(s, 510, 240, k_left, size=48, seed=9, fsize=22)
    g.note(s, (486, 300), "(key left of 1)", 21, -1.0)
    g.arrow(s, (450, 186), (b_kp[0] - 8, 168), -8, 4)
    g.arrow(s, (max(b_kp[2], b_l1[2]) + 10, 200), (748, 200), 6, 5)

    if txt_shot:
        g.pin(s, txt_shot, (360, 220, 1380, 1020), 756, 66, 460, 360, 1.0, "", 6, true_colour=True)
    else:
        s.rrect((756, 90, 1236, 336), 8, fill=g.DARK, outline=g.INK, width=3.0, seed=6)
        lines = (
            "OB: 60%, DB: 42%, PB: 55%,",
            "Armour: 66%. Wimpy: 30.",
            "Mood: prudent.",
            "Needed: 250 xp, 0 tp. Gold: 12.",
            "Affected by:",
            "- armour   - bless",
        )
        for i, line in enumerate(lines):
            s.text((776, 106 + i * 34), line, g.MONO, 19, g.PALE)
    g.note(s, (766, 456), "MUME's own stat text,\nfor as long as you hold", 25, 1.5)
    g.note(s, (88, 484), "let go, and the\nnumbers return", 26, 2.0)
    g.arrow(s, (744, 486), (340, 514), 26, 7)
    return s


def click_on_anyone(shots_dir, by_cmd):
    s = g.blank(41)
    k_tab = g.key_for_command(by_cmd, lambda c: c == "#target next", "Tab")
    src = shot_path(shots_dir, "target-card.png") or shot_path(shots_dir, "hud-calm.png")
    if src:
        g.pin(s, src, (280, 40, 1640, 920), 336, 36, 620, 402, -0.6, "", 2, true_colour=True)

    g.note(s, (46, 26), "left click", 27, 1.5)
    g.mouse(s, 96, 136, 1.0, "left", seed=3)
    g.note(s, (36, 254), "examines them &\nopens the actions", 24, -1.5)
    g.note(s, (36, 334), "double click gives\nthem a new label", 24, 1.5, fill=g.RED)
    g.arrow(s, (186, 162), (534, 148), -18, 4)

    b_tab = g.key_combo(s, 72, 464, k_tab, size=50, seed=5)
    g.note(s, (46, 532), "the next target,\nin MUME's order", 24, -1.0)
    g.arrow(s, (b_tab[2] + 12, 490), (602, 344), 20, 6)

    g.note(s, (1016, 152), "right click", 27, -1.5)
    g.mouse(s, 1054, 268, 1.0, "right", seed=7)
    g.note(s, (1000, 392), "makes them\nyour target", 24, 1.5)
    g.arrow(s, (1044, 316), (712, 368), 16, 8)

    g.note(s, (390, 494), "double click loot to pick it up; click a door to make it your current door", 24, 0.5)
    return s


def two_keyboards(shots_dir, by_cmd):
    s = g.blank(77)
    k_enter = g.key_for_command(by_cmd, lambda c: c == "#window line", "Enter")
    k_esc = g.key_for_command(by_cmd, lambda c: c == "#leave", "Esc")
    k_tab = g.key_for_command(by_cmd, lambda c: c == "#target next", "Tab")

    g.note(s, (66, 36), "in the world: clicks and hotkeys", 26, 1.0)
    src = shot_path(shots_dir, "hud-calm.png")
    if src:
        g.pin(s, src, (160, 40, 1760, 1020), 56, 86, 470, 290, -0.8, "", 2, true_colour=True)
    else:
        s.rrect((56, 86, 526, 376), 10, fill=g.DARK, outline=g.INK, width=2.6, seed=2)

    for i, letter in enumerate(("W", "A", "S", "D")):
        g.key_combo(s, 62 + i * 58, 434, letter, size=48, seed=10 + i)
    g.key_combo(s, 316, 434, k_tab, size=48, seed=14)
    g.mouse(s, 456, 468, 0.72, "left", seed=15)

    g.note(s, (568, 134), "to type", 24, -1.2)
    b_ent = g.key_combo(s, 558, 176, k_enter, size=50, seed=16)
    g.arrow(s, (b_ent[2] + 10, 200), (748, 200), -10, 17)

    b_esc = g.key_combo(s, 566, 296, k_esc, size=50, seed=18, lit=False)
    g.note(s, (566, 358), "and back", 24, 1.2)
    g.arrow(s, (b_esc[0] - 10, 322), (532, 322), 10, 19)

    g.note(s, (746, 34), "typing: the keypad and your aliases,\nas in your old client", 25, -0.8)
    g.terminal(s, 760, 114, 340, 206, seed=20, lines=("> look", "Old East Road", "> n"))

    pad_x, pad_y = 758, 368
    for r, row in enumerate((("7", "8", "9"), ("4", "5", "6"), ("1", "2", "3"))):
        for c, digit in enumerate(row):
            g.key_combo(s, pad_x + c * 52, pad_y + r * 52, digit, size=44, seed=30 + r * 3 + c)

    s.rrect((944, 404, 1128, 492), 12, fill=(244, 234, 206), outline=g.INK, width=2.4, seed=40)
    s.text((966, 420), "oe n", g.MONO, 22, g.INK)
    s.text((966, 452), "tt hello", g.MONO, 22, g.INK)
    g.mascot(s, 1196, 552, 0.9, "point", seed=41)
    return s


def doors(shots_dir, by_cmd):
    s = g.blank(63)
    k_q1 = g.key_for_command(by_cmd, lambda c: c == "#quick 1", "Alt+1")
    k_q6 = g.key_for_command(by_cmd, lambda c: c == "#quick 6", "Alt+6")
    door = shot_path(shots_dir, "bar-door.png")
    fight = shot_path(shots_dir, "bar-fight.png")
    if door and fight:
        g.pin(s, door, (690, 880, 1230, 1080), 60, 38, 560, 208, -0.5, "at a shut gate", 2, true_colour=True)
        g.pin(s, fight, (930, 880, 1470, 1080), 666, 38, 560, 208, 0.5, "in a fight", 3, true_colour=True)
    else:
        g.slots(s, 360, 240)

    g.note(s, (56, 338), "at a shut door:", 23, 0.8)
    x0 = 248
    for i, label in enumerate(("Open", "Unlock", "Pick", "Call", "Say open")):
        s.rrect((x0, 328, x0 + 140, 372), 8, fill=g.GOLD, outline=g.INK, width=2.4, seed=20 + i)
        g.note(s, (x0 + 70, 337), label, 21, 0, anchor="ma")
        x0 += 156

    g.note(s, (56, 404), "in a fight:", 23, -0.8)
    x0 = 248
    for i, (label, w) in enumerate((("Rescue a friend", 200), ("Escape", 140))):
        s.rrect((x0, 394, x0 + w, 438), 8, fill=g.GOLD, outline=g.INK, width=2.4, seed=30 + i)
        g.note(s, (x0 + w // 2, 403), label, 21, 0, anchor="ma")
        x0 += w + 16

    g.note(s, (56, 480), f"keys {k_q1} to {k_q6} run quick buttons", 24, 1.0)
    g.note(s, (56, 526), "#quick NAME=COMMAND adds one of your own", 22, -0.6, path=g.MONO)
    g.note(s, (740, 480), "Ctrl + keypad opens that way", 24, -1.0)
    g.note(s, (740, 524), "Alt + keypad closes it", 24, 1.0)
    g.arrow(s, (166, 470), (236, 418), -14, 4)
    return s


def connecting(shots_dir, _by_cmd):
    s = g.blank(91)
    g.note(s, (52, 32), "three ways to connect:", 28, 1.2)

    g.mascot(s, 118, 390, 1.05, "point", seed=2)

    s.rrect((214, 94, 650, 214), 12, fill=(244, 234, 206), outline=g.INK, width=2.6, seed=3)
    g.note(s, (234, 108), "1. Built-in core (default)", 23, 0, path=g.HEADING)
    g.note(s, (234, 144), "Connects straight to MUME over TLS.\nNo extra software needed.", 20, 0)

    s.rrect((214, 246, 650, 366), 12, fill=(244, 234, 206), outline=g.INK, width=2.6, seed=4)
    g.note(s, (234, 260), "2. Separate MMapper", 23, 0, path=g.HEADING)
    g.note(s, (234, 296), "Switch transport to MMapper.\nHost and port (default 4243) are editable.", 20, 0)

    s.rrect((214, 398, 650, 536), 12, fill=(244, 234, 206), outline=g.INK, width=2.6, seed=5)
    g.note(s, (234, 412), "3. Another client on localhost:4242", 22, 0, path=g.HEADING)
    g.note(s, (234, 448), "Turn on in Connection & Proxy (off by default).\nOptional MMapper _ commands layer beside it.", 19, 0)

    g.arrow(s, (162, 300), (206, 160), -18, 6)
    g.arrow(s, (170, 326), (206, 306), 0, 7)
    g.arrow(s, (164, 352), (206, 462), 18, 8)

    src = shot_path(shots_dir, "settings-connection.png")
    if src:
        g.pin(s, src, (670, 128, 1912, 938), 676, 96, 568, 370, 0.8, "Settings > Connection & Proxy", 9, true_colour=True)
    else:
        g.terminal(s, 740, 180, 360, 240, seed=9, lines=("localhost:4242", "> _open north", "Ok."))
        g.note(s, (740, 456), "Settings > Connection & Proxy", 24, -1.0)
    return s


PAGES = {
    "keys_in_the_world": keys_in_the_world,
    "prompting_keys": prompting_keys,
    "words_and_commands": words_and_commands,
    "the_stat_corner": the_stat_corner,
    "click_on_anyone": click_on_anyone,
    "two_keyboards": two_keyboards,
    "doors": doors,
    "connecting": connecting,
    **BATCH_B,
    **BATCH_C_NEW,
    **BATCH_C_WORLD,
}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--shots", default="")
    parser.add_argument("--out", default=os.path.join(ROOT, "assets", "guide"))
    parser.add_argument("--install", action="store_true")
    parser.add_argument("pages", nargs="*")
    args = parser.parse_args()

    _, by_cmd = g.load_shipped_keys()
    targets = args.pages or list(PAGES)
    out_dir = os.path.join(ROOT, "assets", "guide") if args.install else args.out
    for name in targets:
        if name not in PAGES:
            raise SystemExit(f"unknown page: {name}")
        angle = (0.8, -0.9, 1.0, -0.6)[sum(map(ord, name)) % 4]
        webp = g.export_sheet(PAGES[name](args.shots, by_cmd), out_dir, name, angle)
        if args.install:
            png = webp[:-5] + ".png"
            if os.path.isfile(png):
                os.remove(png)
        print("wrote", webp)


if __name__ == "__main__":
    main()
