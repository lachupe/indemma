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


def this_is_indemma(shots_dir, _by_cmd):
    s = g.blank(11)
    src = shot_path(shots_dir, "world-high.png")
    if src:
        g.pin(s, src, (220, 60, 1700, 980), 42, 42, 780, 484, -0.8, "the room you stand in, drawn whole", 2, true_colour=True)
    g.terminal(s, 914, 78, 300, 210, seed=3, lines=("Old East Road", "Gandalf stands here.", "Exits: east, south, west"))
    g.note(s, (914, 326), "MUME's words\nand commands\nstay MUME's", 26, 1.5)
    g.arrow(s, (904, 180), (836, 224), -16, 4)
    g.mascot(s, 1118, 548, 1.0, "wave", seed=5)
    return s


def what_it_gives(shots_dir, _by_cmd):
    s = g.blank(13)
    src = shot_path(shots_dir, "world-high.png")
    if src:
        g.pin(s, src, (0, 0, 1920, 1080), 296, 38, 720, 405, 0.6, "walk, fight, trade & loot through the interface", 2, true_colour=True)
    g.mouse(s, 96, 128, 1.0, "left", seed=3)
    g.note(s, (48, 248), "mouse &\na handful\nof keys", 25, 1.5)
    g.arrow(s, (186, 180), (350, 214), -18, 4)
    g.note(s, (48, 382), "MUME's Log\nalways in\nreach", 24, -1.5)
    g.arrow(s, (220, 412), (350, 392), 14, 5)
    g.note(s, (1052, 170), "full transcript\nwhenever you\nwant it", 24, 1.5)
    g.mascot(s, 1136, 540, 0.95, "point", seed=6)
    return s


def a_new_way_to_see(shots_dir, _by_cmd):
    s = g.blank(15)
    land = shot_path(shots_dir, "inst-outside.png") or shot_path(shots_dir, "world-high.png")
    eye = shot_path(shots_dir, "world-third.png") or shot_path(shots_dir, "world-high.png")
    if land:
        g.pin(s, land, (260, 80, 1660, 985), 46, 42, 560, 362, -1.2, "the lie of the land", 2, true_colour=True)
    if eye:
        g.pin(s, eye, (260, 80, 1660, 985), 664, 62, 560, 362, 1.2, "shown instead of told", 3, true_colour=True)
    g.note(s, (66, 514), "terrain, zones, buildings and roads — a fresh look at Middle-earth", 25, 0.4)
    g.mascot(s, 1170, 560, 0.9, "wave", seed=4)
    return s


def instances(shots_dir, _by_cmd):
    s = g.blank(23)
    out_src = shot_path(shots_dir, "moria-gate.png") or shot_path(shots_dir, "inst-outside.png")
    in_src = shot_path(shots_dir, "moria-inside.png") or shot_path(shots_dir, "world-high.png")
    if out_src:
        g.pin(s, out_src, (260, 80, 1660, 960), 400, 36, 540, 338, -0.9, "West Gate of Moria: entrance on the land", 2, true_colour=True)
    if in_src:
        g.pin(s, in_src, (300, 120, 1620, 940), 960, 260, 290, 180, 2.2, "inside Moria: a place of its own", 3, true_colour=True)

    g.note(s, (42, 32), "entrances drawn small\non the land:", 26, 1.5)
    rock = (150, 140, 124)
    s.blob([(52, 240), (72, 164), (122, 126), (182, 146), (212, 240)], fill=rock, seed=4)
    s.blob([(102, 240), (108, 194), (132, 174), (156, 194), (162, 240)], fill=(40, 30, 24), seed=5)
    g.note(s, (132, 250), "a cave mouth", 22, -1.5, anchor="ma")

    wall = (196, 184, 160)
    s.rrect((244, 180, 344, 240), 4, fill=wall, seed=6)
    for i in range(4):
        s.rrect((244 + i * 28, 166, 260 + i * 28, 184), 2, fill=wall, seed=7 + i)
    s.rrect((282, 204, 306, 240), 8, fill=(110, 76, 46), seed=11)
    g.note(s, (294, 250), "a city gate", 22, 1.5, anchor="ma")

    s.rrect((78, 392, 168, 452), 4, fill=(214, 196, 160), seed=12)
    s.blob([(66, 394), (123, 342), (180, 394)], fill=(150, 80, 60), seed=13)
    s.rrect((113, 417, 133, 452), 4, fill=(90, 60, 40), seed=14)
    g.note(s, (123, 462), "a house", 22, -1.5, anchor="ma")

    g.mascot(s, 272, 540, 0.9, "point", seed=15)
    g.arrow(s, (330, 330), (430, 260), -22, 16)
    g.note(s, (986, 48), "a place of its own,\noff the map", 25, -2.0)
    g.arrow(s, (1016, 124), (916, 190), 22, 17)
    g.note(s, (370, 534), "cities, dungeons, underground halls, even a small cave", 23, 0.6)
    return s


def miniatures(shots_dir, _by_cmd):
    s = g.blank(25)
    out_src = shot_path(shots_dir, "mini-outside.png")
    in_src = shot_path(shots_dir, "mini-inside.png")
    if out_src:
        g.pin(s, out_src, (280, 80, 1640, 960), 316, 40, 560, 362, -0.8, "outside: drawn small on the land", 2, true_colour=True)
    if in_src:
        g.pin(s, in_src, (340, 120, 1580, 940), 896, 252, 344, 226, 1.8, "inside: a window into it", 3, true_colour=True)
    g.note(s, (42, 66), "where two or\nthree rooms\nmust fit into\nthe space of one", 25, 1.5)
    g.arrow(s, (246, 166), (430, 200), -18, 4)
    g.note(s, (924, 62), "step inside and the\nshell fades open", 25, -1.5)
    g.arrow(s, (1046, 146), (1046, 240), 16, 5)
    g.mascot(s, 146, 540, 0.95, "point", seed=6)
    return s


def land_light_weather(shots_dir, _by_cmd):
    s = g.blank(54)
    day = shot_path(shots_dir, "world-high.png")
    night = shot_path(shots_dir, "world-night.png")
    rain = shot_path(shots_dir, "world-rain.png")
    fp = shot_path(shots_dir, "world-fp-indoor.png") or shot_path(shots_dir, "world-first.png")
    view = (340, 80, 1580, 940)
    if day:
        g.pin(s, day, view, 36, 32, 360, 250, -1.4, "noon", 2, true_colour=True)
    if night:
        g.pin(s, night, view, 446, 46, 360, 250, 1.1, "night", 3, true_colour=True)
    if rain:
        g.pin(s, rain, view, 856, 32, 360, 250, -0.8, "rain", 4, true_colour=True)
    if fp:
        g.pin(s, fp, (200, 40, 1720, 920), 756, 356, 430, 206, 1.4, "try indoors in first person", 5, true_colour=True)
    g.note(s, (64, 386), "real terrain:\nheights, slopes\nand rivers", 26, -1.5)
    g.arrow(s, (170, 378), (146, 326), -14, 6)
    g.note(s, (390, 440), "day, night, weather\nand snow change\nwhat you see", 25, 1.2)
    g.arrow(s, (650, 480), (746, 464), -14, 7)
    g.mascot(s, 312, 560, 0.9, "point", seed=8)
    return s


def three_ways_to_see(shots_dir, by_cmd):
    s = g.blank(35)
    k_v = g.key_for_command(by_cmd, lambda c: c == "#view next", "V")
    high = shot_path(shots_dir, "world-high.png")
    third = shot_path(shots_dir, "world-third.png")
    first = shot_path(shots_dir, "world-first.png")
    view = (280, 80, 1640, 940)
    if high:
        g.pin(s, high, view, 36, 44, 366, 232, -1.2, "1. from above", 2, true_colour=True)
    if third:
        g.pin(s, third, view, 446, 56, 366, 232, 0.6, "2. from behind", 3, true_colour=True)
    if first:
        g.pin(s, first, view, 856, 44, 366, 232, 1.2, "3. through your eyes", 4, true_colour=True)

    b_v = g.key_combo(s, 72, 412, k_v, size=52, seed=5)
    g.note(s, (b_v[2] + 20, 420), "goes round all three views", 26, -1.0)
    g.note(s, (72, 496), "right-drag turns the camera · mouse wheel zooms · Esc frees pointer in first person", 23, 0.5)
    g.mascot(s, 1146, 540, 0.9, "wave", seed=6)
    return s


def walking(shots_dir, by_cmd):
    s = g.blank(55)
    k_w = g.key_for_command(by_cmd, lambda c: c == "#walk forward", "W")
    k_a = g.key_for_command(by_cmd, lambda c: c == "#walk left", "A")
    k_s = g.key_for_command(by_cmd, lambda c: c == "#walk back", "S")
    k_d = g.key_for_command(by_cmd, lambda c: c == "#walk right", "D")
    k_e = g.key_for_command(by_cmd, lambda c: c == "#walk up", "E")
    k_q = g.key_for_command(by_cmd, lambda c: c == "#walk down", "Q")

    src = shot_path(shots_dir, "world-third.png")
    if src:
        g.pin(s, src, (280, 100, 1640, 960), 326, 46, 620, 392, -0.6, "walk where you look", 2, true_colour=True)
        g.pin(s, src, (1640, 40, 1916, 320), 1004, 56, 234, 236, 1.8, "minimap arrow", 3, true_colour=True)

    kx, ky = 56, 210
    g.key_combo(s, kx + 64, ky, k_w, size=50, seed=4)
    g.key_combo(s, kx, ky + 64, k_a, size=50, seed=5, lit=False)
    g.key_combo(s, kx + 64, ky + 64, k_s, size=50, seed=6, lit=False)
    g.key_combo(s, kx + 128, ky + 64, k_d, size=50, seed=7, lit=False)
    g.note(s, (kx + 90, ky - 38), "forward", 24, 1.5, anchor="ma")
    g.note(s, (kx - 4, ky + 130), "left    back   right", 22, -1.0)
    g.note(s, (56, 434), f"{k_e} up · {k_q} down:\nstairs & ladders", 24, 1.2)
    g.note(s, (996, 376), "no north key:\nyou walk where\nyou look", 26, -1.2)
    g.note(s, (356, 514), "letters on the ground name the ways out", 25, 0.5)
    return s


def walking_from_above(shots_dir, by_cmd):
    s = g.blank(57)
    k_w = g.key_for_command(by_cmd, lambda c: c == "#walk forward", "W")
    k_a = g.key_for_command(by_cmd, lambda c: c == "#walk left", "A")
    k_s = g.key_for_command(by_cmd, lambda c: c == "#walk back", "S")
    k_d = g.key_for_command(by_cmd, lambda c: c == "#walk right", "D")
    k_e = g.key_for_command(by_cmd, lambda c: c == "#walk up", "E")
    k_q = g.key_for_command(by_cmd, lambda c: c == "#walk down", "Q")

    src = shot_path(shots_dir, "world-high.png")
    if src:
        g.pin(s, src, (320, 120, 1600, 940), 336, 48, 610, 390, 0.6, "from above, north is up", 2, true_colour=True)

    kx, ky = 48, 176
    g.key_combo(s, kx, ky, k_q, size=48, seed=3, lit=False)
    g.key_combo(s, kx + 60, ky, k_w, size=48, seed=4)
    g.key_combo(s, kx + 120, ky, k_e, size=48, seed=5, lit=False)
    g.key_combo(s, kx + 14, ky + 62, k_a, size=48, seed=6, lit=False)
    g.key_combo(s, kx + 74, ky + 62, k_s, size=48, seed=7, lit=False)
    g.key_combo(s, kx + 134, ky + 62, k_d, size=48, seed=8, lit=False)
    g.note(s, (kx + 84, ky - 38), "north", 24, 1.5, anchor="ma")
    g.note(s, (kx, ky + 126), "west   south   east", 22, -1.0)
    g.note(s, (48, 390), f"{k_e} up, {k_q} down:\nstairs, ladders,\ntrees", 24, 1.5)

    px0, py0 = 1014, 152
    for rr, row in enumerate(("789", "456", "123")):
        for i, ch in enumerate(row):
            g.keycap(s, px0 + i * 58, py0 + rr * 58, ch, size=48, seed=10 + rr * 3 + i, lit=ch in "8462")
    g.note(s, (1014, 96), "the keypad:", 26, -1.5)
    g.note(s, (1004, 356), "the compass in\nevery view, even\nwhile you type", 24, 1.2)
    return s


BATCH_C_WORLD = {
    "this_is_indemma": this_is_indemma,
    "what_it_gives": what_it_gives,
    "a_new_way_to_see": a_new_way_to_see,
    "instances": instances,
    "miniatures": miniatures,
    "land_light_weather": land_light_weather,
    "three_ways_to_see": three_ways_to_see,
    "walking": walking,
    "walking_from_above": walking_from_above,
}
