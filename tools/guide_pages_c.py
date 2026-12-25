#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from tools import guide_canvas as g  # noqa: E402


def shot_path(shots_dir, name):
    if not shots_dir:
        return None
    candidate = os.path.join(shots_dir, name)
    return candidate if os.path.isfile(candidate) else None


def finding_your_way(shots_dir, _by_cmd):
    s = g.blank(73)
    src = shot_path(shots_dir, "hud-calm.png")
    if src:
        g.pin(s, src, (1440, 0, 1920, 440), 392, 42, 470, 430, -0.6, "minimap: find, grid, pan & travel", 2, true_colour=True)

    g.note(s, (44, 62), "double click a room\non the map to\ntravel there", 25, 1.5)
    g.arrow(s, (268, 126), (706, 232), -20, 3)

    g.note(s, (44, 286), "drag to pan;\nright click for\nMinimap menu &\nReset view", 24, -1.5)
    g.arrow(s, (266, 366), (646, 296), 18, 4)

    g.note(s, (924, 72), "magnifying glass:\nFind a room by name", 24, -1.5)
    g.arrow(s, (916, 114), (850, 122), 12, 5)

    g.note(s, (924, 214), "grid icon:\ntoggle room grid", 24, 1.5)
    g.arrow(s, (916, 236), (822, 134), -16, 6)

    g.mascot(s, 1100, 540, 1.0, "point", seed=7)
    return s


def fighting(shots_dir, by_cmd):
    s = g.blank(75)
    k_kill = g.key_for_command(by_cmd, lambda c: c == "#slot 1", "F1")
    k_flee = g.key_for_command(by_cmd, lambda c: c == "flee", "F")
    k_esc = g.key_for_command(by_cmd, lambda c: c == "escape", "Shift+F")
    k_aim = g.key_for_command(by_cmd, lambda c: c == "#aim flee", "Space")
    k_ord = g.key_for_command(by_cmd, lambda c: c == "order $follower assist", "Ctrl+F1")

    src = shot_path(shots_dir, "bar-fight.png")
    if src:
        g.pin(s, src, (480, 180, 1520, 1080), 430, 38, 520, 450, 0.6, "in a fight: target ring, HP bar & quick flee", 2, true_colour=True)

    b1 = g.key_combo(s, 48, 66, k_kill, size=46, seed=3)
    g.note(s, (b1[2] + 16, 74), "kill target (slot 1)", 24, 1.2)
    b2 = g.key_combo(s, 48, 146, k_flee, size=46, seed=4)
    g.note(s, (b2[2] + 16, 154), "flee at once", 24, -1.2)
    b3 = g.key_combo(s, 48, 226, k_esc, size=46, seed=5, fsize=18)
    g.note(s, (b3[2] + 16, 234), "escape", 24, 1.2)

    g.key_combo(s, 48, 324, k_aim, size=46, seed=6, fsize=18)
    g.note(s, (48, 388), "hold Space + click minimap\nto escape that way", 23, -1.0)

    g.note(s, (986, 92), "target HP bar &\nred combat ring", 24, -1.5)
    g.arrow(s, (980, 126), (748, 114), -14, 7)

    g.key_combo(s, 986, 276, k_ord, size=44, seed=8, fsize=16)
    g.note(s, (986, 338), "Ctrl+F1..F12\norder followers\n(assist, hit, rescue)", 23, 1.2)
    g.note(s, (48, 504), "Z or Keypad 5 peeks at exits", 24, 1.0)
    return s


def help_with_keys(_shots_dir, by_cmd):
    s = g.blank(77)
    k_alt = g.key_for_command(by_cmd, lambda c: c == "#peek reveal", "Alt")
    k_map = g.key_for_command(by_cmd, lambda c: c == "#window keymap", "Shift+Slash")
    map_label = "Shift+/" if k_map == "Shift+Slash" else k_map

    g.note(s, (62, 36), "forgot a key? two ways to look without leaving the game:", 26, 1.0)

    s.rrect((62, 114, 588, 494), 14, fill=(244, 234, 206), outline=g.INK, width=2.6, seed=2)
    g.note(s, (90, 134), "1. Hold Alt for live hints", 25, 0, path=g.HEADING)
    g.key_combo(s, 94, 194, k_alt, size=54, seed=3)
    g.note(s, (90, 276), "Shows timestamps beside every Log\nand transcript line immediately.", 22, 0)
    g.note(s, (90, 356), "Hold a moment longer and key badges\nappear over your HUD controls.", 22, 0)
    g.note(s, (90, 434), "Let go of Alt to clear them.", 21, 0, fill=g.RED)

    s.rrect((646, 114, 1236, 494), 14, fill=(244, 234, 206), outline=g.INK, width=2.6, seed=4)
    g.note(s, (674, 134), "2. Open the full Keymap", 25, 0, path=g.HEADING)
    g.key_combo(s, 678, 194, map_label, size=54, seed=5, fsize=20)
    g.note(s, (674, 276), "Lists every shipped and custom binding\non one overlay (also in gear menu > Keymap).", 22, 0)
    g.note(s, (674, 356), "Press Escape or Shift+/ again to close.", 22, 0)
    g.mascot(s, 1126, 474, 0.85, "wave", seed=6)

    g.note(s, (62, 540), "Rebind any key any time in gear menu > Client Settings...", 24, -0.6)
    return s


def report_a_problem(shots_dir, _by_cmd):
    s = g.blank(79)
    src = shot_path(shots_dir, "hud-calm.png")
    if src:
        g.pin(s, src, (1240, 0, 1920, 220), 210, 56, 860, 278, -0.5, "top-right strip: click the flag to report a map problem", 2, true_colour=True)

    g.note(s, (64, 412), "or type on the command line:", 25, 1.2)
    s.rrect((64, 464, 460, 524), 8, fill=g.DARK, outline=g.INK, width=2.6, seed=3)
    s.text((88, 482), "#createticket", g.MONO, 22, g.GOLD)

    g.note(s, (520, 412), "Captures the room ID and your note\nso builders can fix walls, doors,\nmodels or descriptions.", 24, -1.0)
    g.arrow(s, (1126, 214), (1028, 108), -18, 4)
    g.note(s, (1112, 224), "the flag\nbutton", 24, 1.5)
    g.mascot(s, 1126, 540, 1.0, "point", seed=5)
    return s


BATCH_C_NEW = {
    "finding_your_way": finding_your_way,
    "fighting": fighting,
    "help_with_keys": help_with_keys,
    "report_a_problem": report_a_problem,
}
