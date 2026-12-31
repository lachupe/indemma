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


def change_it_later(shots_dir, _by_cmd):
    s = g.blank(21)
    src = shot_path(shots_dir, "settings-interface.png") or shot_path(shots_dir, "settings-connection.png")
    if src:
        g.pin(s, src, (660, 0, 1920, 960), 336, 36, 650, 495, -0.6, "gear menu > Settings...", 2, true_colour=True)
    g.note(s, (1046, 56), "top right:\ngear menu >\nSettings...", 26, 1.5)
    g.arrow(s, (1040, 116), (1000, 74), 10, 3)
    g.note(s, (46, 286), "every setting\nthese pages show\nlives here", 25, -1.5)
    g.arrow(s, (256, 330), (414, 240), 18, 4)
    g.note(s, (1036, 260), "change your\nmind any time", 26, 1.5)
    g.mascot(s, 1134, 548, 1.0, "wave", seed=5)
    return s


def the_built_in_client(shots_dir, _by_cmd):
    s = g.blank(33)
    src = shot_path(shots_dir, "settings-client.png")
    if src:
        g.pin(s, src, (660, 120, 1916, 940), 316, 44, 690, 452, 0.7, "Settings > Client Settings", 2, true_colour=True)
    g.note(s, (42, 76), "Bindings, Aliases,\nActions, Gags,\nVars & Slots", 25, 1.5)
    g.arrow(s, (268, 124), (500, 112), -16, 3)
    g.note(s, (42, 340), "shared across\ncharacters, or\nper character", 24, -1.5)
    g.note(s, (1046, 146), "type #help\non the line\nfor every\ncommand", 24, 1.5)
    g.mascot(s, 1136, 550, 0.95, "point", seed=4)
    return s


def where_you_are(shots_dir, _by_cmd):
    s = g.blank(29)
    src = shot_path(shots_dir, "hud-calm.png")
    if src:
        g.pin(s, src, (0, 0, 560, 560), 372, 36, 490, 490, -0.7, "top left: your frame and the room card", 2, true_colour=True)
    g.note(s, (46, 86), "your avatar:\nHP, mana,\nmoves & state", 25, 1.5)
    g.arrow(s, (242, 134), (446, 110), -16, 3)
    g.note(s, (46, 336), "below it:\nthe room name,\nwho & what is here", 24, -1.5)
    g.arrow(s, (282, 376), (402, 300), 14, 4)
    g.note(s, (920, 186), "exits as MUME writes them:\n(east) open\n[east] shut", 25, 1.5)
    g.arrow(s, (910, 266), (628, 392), 20, 5)
    return s


def the_stat_panel(shots_dir, _by_cmd):
    s = g.blank(47)
    src = shot_path(shots_dir, "hud-calm.png")
    if src:
        g.pin(s, src, (0, 862, 636, 1080), 170, 96, 940, 322, -0.5, "bottom left: your modes, as MUME's prompt shows them", 2, true_colour=True)
    g.note(s, (66, 492), "click a letter to toggle:  C climb · W swim · S sneak · R ride / lead", 25, 0.8)
    g.arrow(s, (226, 476), (252, 412), -10, 3)
    return s


def the_right_column(shots_dir, _by_cmd):
    s = g.blank(49)
    src = shot_path(shots_dir, "column.png")
    if src:
        g.pin(s, src, (1700, 772, 1915, 1045), 56, 40, 430, 546, -0.4, "bottom right of the screen", 2, true_colour=True)
    for i, (label, y) in enumerate((("People", 102), ("Journal", 172), ("Field", 242), ("Comms", 344), ("Group", 414),
                                    ("News & help", 484), ("War", 554))):
        g.note(s, (548, y - 16), label, 26, 1.0 if i % 2 == 0 else -1.0)
        g.arrow(s, (540, y), (494, y), 0, 3 + i)

    war = shot_path(shots_dir, "war-window-crop.png")
    if war:
        g.pin(s, war, (0, 0, 720, 250), 728, 252, 552, 192, 0.6, "what War opens", 10, true_colour=True)
    g.arrow(s, (612, 552), (764, 514), 24, 11)
    g.note(s, (712, 76), "seven buttons,\neach opens a window;\npress it again to close", 27, -1.2)
    g.mascot(s, 1150, 636, 0.75, "point", seed=12)
    return s


def skills_at_hand(shots_dir, by_cmd):
    s = g.blank(67)
    k_s1 = g.key_for_command(by_cmd, lambda c: c == "#slot 1", "F1")
    k_s10 = g.key_for_command(by_cmd, lambda c: c == "#slot 10", "F10")
    k_s12 = g.key_for_command(by_cmd, lambda c: c == "#slot 12", "F12")
    k_bug = g.key_for_command(by_cmd, lambda c: "#createticket" in c, "F11")
    src = shot_path(shots_dir, "bar-fight.png") or shot_path(shots_dir, "hud-calm.png")
    if src:
        g.pin(s, src, (480, 940, 1480, 1080), 140, 96, 1000, 140, -0.4, "twelve slots along the bottom of the screen", 2, true_colour=True)
    else:
        g.slots(s, 360, 160)

    b1 = g.key_combo(s, 96, 336, k_s1, size=46, seed=3)
    g.note(s, (b1[2] + 12, 346), "to", 23, 0)
    b10 = g.key_combo(s, b1[2] + 46, 336, k_s10, size=46, seed=4)
    g.note(s, (b10[2] + 12, 346), "and", 23, 0)
    b12 = g.key_combo(s, b10[2] + 62, 336, k_s12, size=46, seed=6)
    g.note(s, (b12[2] + 18, 342), f"press their slots ({k_bug} reports a bug)", 24, -0.8)
    g.arrow(s, (128, 328), (374, 238), -16, 5)

    g.note(s, (96, 444), "right click any slot to choose what it holds", 25, 1.0)
    g.note(s, (96, 498), "#slot 5 bash   or   #bind 1=#slot 1", 23, -0.5, path=g.MONO)
    g.note(s, (740, 444), "the key belongs to the slot:\nchange the skill and the key stays", 24, -1.2)
    return s


def what_you_carry(shots_dir, by_cmd):
    s = g.blank(61)
    k_inv = g.key_for_command(by_cmd, lambda c: c == "#window inventory", "I")
    src = shot_path(shots_dir, "inventory.png")
    if src:
        g.pin(s, src, (670, 126, 1912, 926), 296, 44, 710, 458, -0.6, "worn, carried, containers and the room", 2, true_colour=True)
    b_i = g.key_combo(s, 56, 62, k_inv, size=50, seed=3)
    g.note(s, (b_i[2] + 16, 72), "opens your\ninventory", 24, 1.2)
    g.note(s, (42, 186), "what you wear:\ndrag onto a slot\nto equip", 24, -1.5)
    g.arrow(s, (240, 240), (430, 240), -18, 4)
    g.note(s, (42, 396), "containers open\nas their own tabs", 24, 1.5)
    g.arrow(s, (248, 424), (430, 396), 16, 5)
    g.note(s, (1046, 118), "drag to drop,\ntake or give\n(each sends\nMUME's command)", 22, -1.2)
    g.arrow(s, (1038, 256), (866, 260), 14, 6)
    return s


def keepers_and_teachers(shots_dir, _by_cmd):
    s = g.blank(65)
    src = shot_path(shots_dir, "shop-keeper.png")
    if src:
        g.pin(s, src, (684, 154, 1868, 770), 296, 64, 700, 364, 0.7, "a shop window: browse before you buy", 2, true_colour=True)
    g.note(s, (42, 92), "click a keeper\nfor Trade,\nPractise or Rent", 25, 1.5)
    g.arrow(s, (246, 160), (390, 190), -14, 3)
    g.note(s, (42, 342), "nothing is bought\nuntil you press\nBuy", 24, -1.5)
    g.note(s, (1040, 210), "shops, guilds\nand inns all\nopen cleanly", 24, 1.5)
    g.mascot(s, 1126, 550, 0.95, "wave", seed=4)
    return s


def panels_and_the_map(shots_dir, by_cmd):
    s = g.blank(69)
    k_map = g.key_for_command(by_cmd, lambda c: c == "#window map", "M")
    src = shot_path(shots_dir, "hud-calm.png")
    if src:
        g.pin(s, src, (1480, 0, 1920, 440), 750, 42, 440, 440, 0.8, "minimap, grid, find & top strip", 2, true_colour=True)
        g.pin(s, src, (0, 152, 560, 1080), 72, 42, 320, 526, -0.8, "room card & Log", 3, true_colour=True)
    g.note(s, (434, 96), "panels grow and shrink\nwith what they hold;\ndrag an edge to resize", 24, -1.2)
    g.arrow(s, (428, 150), (300, 176), 10, 4)
    b_m = g.key_combo(s, 456, 304, k_map, size=50, seed=5)
    g.note(s, (b_m[2] + 16, 314), "large map", 25, 1.2)
    g.note(s, (446, 398), "double click a room\non the map to\ntravel there", 24, -1.0)
    g.arrow(s, (676, 424), (960, 250), -18, 6)
    return s


def actions_make_buttons(_shots_dir, by_cmd):
    s = g.blank(71)
    k_q1 = g.key_for_command(by_cmd, lambda c: c == "#quick 1", "Alt+1")
    g.note(s, (70, 46), "MUME says:", 26, 1.5)
    s.rrect((70, 96, 560, 168), 8, fill=g.DARK, seed=2)
    s.text((92, 120), "Gandalf raises his hand", g.MONO, 22, g.PALE)

    g.note(s, (70, 214), "your action hears it:", 26, -1.5)
    s.rrect((70, 264, 930, 336), 8, fill=g.DARK, seed=3)
    s.text((90, 290), "#action ^&1 raises $2 hand=#quick -for 30 Group $1=group $1", g.MONO, 18, g.GOLD)
    g.arrow(s, (460, 174), (460, 256), 14, 4)

    bx, by = 520, 490
    g.slots(s, bx, by + 64)
    s.rrect((bx + 140, by - 12, bx + 400, by + 48), 10, fill=g.GOLD, outline=g.INK, width=3.0, seed=20)
    s.rrect((bx + 148, by - 36, bx + 228, by - 4), 6, fill=g.DARK, outline=g.INK, width=2.0, seed=21)
    s.text((bx + 188, by - 20), k_q1, g.MONO, 15, g.GOLD, "mm")
    g.note(s, (bx + 270, by + 2), "Group Gandalf", 25, 0, anchor="ma")
    g.arrow(s, (760, 344), (bx + 290, by - 24), -20, 8)

    g.note(s, (70, 454), "a named button appears\non the quick action bar\nabove your slots", 25, 1.5)
    g.arrow(s, (366, 504), (bx + 130, by + 20), 14, 10)
    g.note(s, (974, 276), "press it or " + k_q1 + ":\nMUME gets\n\"group Gandalf\"", 24, -1.5)
    g.note(s, (996, 430), "gone again\nafter 30s", 24, 1.5)
    return s


BATCH_B = {
    "change_it_later": change_it_later,
    "the_built_in_client": the_built_in_client,
    "where_you_are": where_you_are,
    "the_stat_panel": the_stat_panel,
    "the_right_column": the_right_column,
    "skills_at_hand": skills_at_hand,
    "what_you_carry": what_you_carry,
    "keepers_and_teachers": keepers_and_teachers,
    "panels_and_the_map": panels_and_the_map,
    "actions_make_buttons": actions_make_buttons,
}
