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


def finding_your_way(shots_dir, by_cmd):
    s = g.blank(73)
    k_map = g.key_for_command(by_cmd, lambda c: c == "#window map", "M")
    src = shot_path(shots_dir, "hud-calm.png")
    if src:
        g.pin(s, src, (1440, 0, 1920, 440), 392, 42, 470, 430, -0.6, "map: find, grid, pan & travel", 2, true_colour=True)

    b_m = g.key_combo(s, 48, 56, k_map, size=46, seed=2)
    g.note(s, (b_m[2] + 14, 64), "large map", 24, 1.2)
    g.note(s, (44, 124), "double click a room\non the map to\ntravel there", 24, 1.2)
    g.arrow(s, (268, 174), (706, 232), -18, 3)

    g.note(s, (44, 296), "drag to pan;\nright click for\nits menu:\nView > Reset view", 24, -1.5)
    g.arrow(s, (266, 366), (646, 296), 18, 4)

    g.note(s, (924, 72), "magnifying glass:\nFind a room by name", 24, -1.5)
    g.arrow(s, (916, 114), (824, 120), 10, 5)

    g.note(s, (924, 214), "grid icon:\ntoggle room grid", 24, 1.5)
    g.arrow(s, (916, 236), (778, 134), -18, 6)

    g.mascot(s, 1100, 540, 1.0, "point", seed=7)
    return s


def fighting(shots_dir, by_cmd):
    s = g.blank(75)
    k_kill = g.key_for_command(by_cmd, lambda c: c == "#slot 1", "F1")
    k_esc = g.key_for_command(by_cmd, lambda c: c == "escape", "Shift+F")
    k_aim = g.key_for_command(by_cmd, lambda c: c == "#aim flee", "Space")
    k_exits = g.key_for_command(by_cmd, lambda c: c == "#peek exits", "Z")

    src = shot_path(shots_dir, "bar-fight.png")
    if src:
        g.pin(s, src, (480, 180, 1520, 1080), 430, 38, 520, 450, 0.6, "in a fight: target ring, HP bar & quick flee", 2, true_colour=True)

    b1 = g.key_combo(s, 48, 66, k_kill, size=46, seed=3)
    g.note(s, (b1[2] + 16, 74), "kill target (slot 1)", 24, 1.2)
    b2 = g.key_combo(s, 48, 146, k_aim, size=46, seed=4, fsize=18)
    g.note(s, (b2[2] + 16, 154), "flee at once", 24, -1.2)
    b3 = g.key_combo(s, 48, 226, k_esc, size=46, seed=5, fsize=18)
    g.note(s, (b3[2] + 16, 234), "escape", 24, 1.2)

    g.note(s, (48, 330), "hold Space + click minimap\nto escape that way", 23, -1.0)

    g.note(s, (986, 92), "target HP bar &\nred combat ring", 24, -1.5)
    g.arrow(s, (980, 126), (872, 124), -8, 7)

    b5 = g.key_combo(s, 986, 256, k_exits, size=46, seed=8)
    g.note(s, (b5[2] + 14, 262), "or Keypad 5:\npeek at exits", 23, 1.2)
    g.mascot(s, 1110, 540, 0.95, "point", seed=9)
    return s


def report_a_problem(shots_dir, by_cmd):
    s = g.blank(79)
    k_bug = g.key_for_command(by_cmd, lambda c: "#createticket" in c, "F11")
    src = shot_path(shots_dir, "hud-calm.png")
    if src:
        g.pin(s, src, (1240, 0, 1920, 220), 210, 56, 860, 278, -0.5, "top-right strip: click the flag to report a map problem", 2, true_colour=True)

    b_bug = g.key_combo(s, 64, 386, k_bug, size=48, seed=6)
    g.note(s, (b_bug[2] + 16, 396), "opens the bug report prompt", 24, 1.0)
    g.note(s, (64, 456), "or type on the command line:", 23, -0.8)
    s.rrect((64, 496, 440, 550), 8, fill=g.DARK, outline=g.INK, width=2.6, seed=3)
    s.text((88, 512), "#createticket", g.MONO, 22, g.GOLD)

    g.note(s, (520, 412), "Captures the room ID and your note\nso builders can fix walls, doors,\nmodels or descriptions.", 24, -1.0)
    g.arrow(s, (1126, 214), (1028, 108), -18, 4)
    g.note(s, (1112, 224), "the flag\nbutton", 24, 1.5)
    g.mascot(s, 1126, 540, 1.0, "point", seed=5)
    return s


def discovery_and_offline(_shots_dir, _by_cmd):
    s = g.blank(89)
    g.note(s, (64, 34), "explore at your own pace:", 28, 1.2)

    s.rrect((64, 108, 614, 514), 14, fill=(244, 234, 206), outline=g.INK, width=2.6, seed=2)
    g.note(s, (92, 130), "Discovery mode", 26, 0, path=g.HEADING)
    g.note(s, (92, 178), "Hides every place, way, door name and sign\nyou have not visited yet — like exploring\nMiddle-earth for the first time.", 22, 0)
    g.note(s, (92, 294), "Toggle in Settings > Gameplay & Discovery\nor right click the minimap > Map.", 22, 0)
    g.note(s, (92, 386), "Fine-tune options for deathtraps, minimap\nfog, secret doors and early signs.", 21, 0)

    s.rrect((664, 108, 1236, 514), 14, fill=(244, 234, 206), outline=g.INK, width=2.6, seed=3)
    g.note(s, (692, 130), "Offline play", 26, 0, path=g.HEADING)
    g.note(s, (692, 178), "Walk the 3D world with no MUME account\nusing an offline character from the\nstart screen.", 22, 0)
    g.note(s, (692, 294), "While offline, gear menu > World lets you\nchange time of day, weather and snow.", 22, 0)
    g.mascot(s, 1110, 492, 0.9, "point", seed=4)
    return s


def sound(shots_dir, _by_cmd):
    s = g.blank(93)
    src = shot_path(shots_dir, "hud-calm.png")
    if src:
        g.pin(s, src, (1460, 0, 1920, 140), 190, 52, 920, 210, -0.4, "top-right strip: sound, consent, ping, link, flag & gear", 2, true_colour=True)

    g.note(s, (64, 344), "Sound & music", 26, 1.0, path=g.HEADING)
    g.note(s, (64, 386), "The speaker on the top-right strip mutes\nor adjusts music and effects on the fly.\nFull sliders live in Settings > Sound & Alerts.", 23, -0.6)

    g.note(s, (664, 344), "Bring your own sounds", 26, -1.0, path=g.HEADING)
    g.note(s, (664, 386), "Drop your own .ogg or .wav files into\nthe sounds folder: Settings > Sound &\nAlerts > Copy my sounds folder path.", 23, 0.6)
    g.arrow(s, (130, 318), (672, 126), -20, 3)
    g.mascot(s, 1150, 550, 0.95, "wave", seed=4)
    return s


BATCH_C_NEW = {
    "finding_your_way": finding_your_way,
    "fighting": fighting,
    "report_a_problem": report_a_problem,
    "discovery_and_offline": discovery_and_offline,
    "sound": sound,
}
