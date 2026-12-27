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


def leave_it_behind(_shots_dir, _by_cmd):
    s = g.blank(17)
    g.note(s, (72, 46), "your client,\nyour aliases", 26, -1.2)
    g.terminal(s, 72, 132, 240, 160, seed=2, lines=("> look", "Old East Road", "> n"))
    g.arrow(s, (324, 212), (512, 244), -24, 3)

    s.rrect((78, 344, 242, 462), 10, fill=(140, 102, 66), outline=g.INK, width=2.8, seed=5)
    s.rrect((78, 344, 242, 378), 8, fill=(120, 84, 52), outline=g.INK, width=2.6, seed=6)
    s.line([(78, 382), (242, 382)], 2.6, g.INK)
    s.rrect((148, 372, 172, 398), 4, fill=g.GOLD, outline=g.INK, width=2.0, seed=7)
    g.note(s, (160, 478), "your seasoned\ncharacters", 26, -1.0, anchor="ma")
    g.mascot(s, 424, 548, 0.96, "wave", seed=4)

    g.note(s, (658, 56), "the door", 28, 0.8, anchor="ma")
    dx, dy, dw, dh = 542, 118, 232, 426
    arch = [
        (dx, dy + dh),
        (dx, dy + 118),
        (dx + 22, dy + 42),
        (dx + 72, dy + 6),
        (dx + dw // 2, dy),
        (dx + dw - 72, dy + 6),
        (dx + dw - 22, dy + 42),
        (dx + dw, dy + 118),
        (dx + dw, dy + dh),
    ]
    s.blob(arch, fill=(116, 178, 214), width=3.0, seed=8)
    s.circle(dx + 148, dy + 112, 26, fill=(246, 214, 128), outline=None, seed=9)
    hill = [
        (dx + 4, dy + dh),
        (dx + 26, dy + dh - 92),
        (dx + 78, dy + dh - 148),
        (dx + dw // 2, dy + dh - 166),
        (dx + dw - 78, dy + dh - 148),
        (dx + dw - 26, dy + dh - 92),
        (dx + dw - 4, dy + dh),
    ]
    s.blob(hill, fill=(118, 152, 92), width=2.6, seed=10)
    s.blob(arch, fill=None, width=3.0, seed=11)

    g.note(s, (852, 188), "for an evening,\nwalk in with\nnothing", 28, 1.0)
    g.note(s, (852, 378), "and learn the\ngame again", 28, -1.0)
    return s


def how_the_world_is_drawn(shots_dir, _by_cmd):
    s = g.blank(22)
    minimap_src = shot_path(shots_dir, "hud-calm.png")
    land_src = shot_path(shots_dir, "inst-outside.png")
    room_src = shot_path(shots_dir, "world-high.png")
    if minimap_src:
        g.pin(s, minimap_src, (1540, 44, 1916, 380), 42, 42, 336, 224, -1.2, "MMapper's grid of rooms", 6, true_colour=True)
    if land_src:
        g.pin(s, land_src, (240, 80, 1680, 960), 462, 36, 356, 224, 0.8, "laid on the real lie of the land", 7, true_colour=True)
    if room_src:
        g.pin(s, room_src, (240, 80, 1680, 960), 896, 48, 336, 224, -0.9, "every room built", 8, true_colour=True)
    g.arrow(s, (404, 178), (456, 166), -18, 2)
    g.arrow(s, (842, 166), (892, 182), -18, 3)

    g.mascot(s, 146, 560, 1.0, "point", seed=8)
    s.rrect((254, 388, 694, 524), 14, fill=(248, 240, 218), outline=g.INK, width=2.4, seed=4)
    g.note(s, (282, 412), "\"A narrow cart track leaves\nthe road there, between\ntwo weathered posts...\"", 24, 0, path=g.CAPTION)
    g.note(s, (746, 404), "each place read from its name,\nits description and the lore,\nthen looked over by hand", 25, -1.2)
    g.arrow(s, (1088, 396), (1094, 336), -16, 5)
    return s


def help_the_map_grow(shots_dir, _by_cmd):
    s = g.Cv(572, 604)
    s.paste(g.paper_sheet(572, 604, 97), (0, 0))
    src = shot_path(shots_dir, "hud-calm.png")
    if src:
        g.pin(s, src, (1540, 44, 1916, 400), 226, 28, 304, 296, -0.6, "", 2, true_colour=True)
    s.rrect((366, 206, 538, 324), 16, fill=g.PAPER, outline=g.INK, width=2.4, seed=3)
    g.note(s, (452, 265), "?", 64, 0, anchor="mm", path=g.HEADING)
    g.arrow(s, (486, 360), (470, 314), -14, 4)
    g.note(s, (392, 364), "not on the map yet", 21, -0.8, anchor="ma")

    g.note(s, (34, 72), "you say so", 24, 1.0)
    s.rrect((26, 114, 212, 226), 12, fill=(248, 240, 218), outline=g.INK, width=2.4, seed=5)
    g.note(s, (42, 132), "#createticket", 16, 0, path=g.MONO)
    g.note(s, (42, 160), "the well is\nmissing here", 20, 0)
    g.arrow(s, (180, 292), (168, 232), -14, 6)

    g.mascot(s, 114, 434, 0.88, "point", seed=12)

    g.note(s, (34, 514), "next version: a well", 22, -0.6)
    g.arrow(s, (226, 466), (326, 466), -14, 7)

    ex, ey = 342, 436
    s.rrect((ex, ey, ex + 104, ey + 66), 8, fill=(248, 242, 226), outline=g.INK, width=2.4, seed=8)
    s.line([(ex + 4, ey + 4), (ex + 52, ey + 38), (ex + 100, ey + 4)], 2.2, g.INK)
    s.circle(ex + 52, ey + 38, 7, fill=g.RED, outline=g.INK, width=1.6, seed=9)
    g.note(s, (394, 514), "it goes to the\nmap-makers", 21, 0.6, anchor="ma")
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
    "leave_it_behind": leave_it_behind,
    "how_the_world_is_drawn": how_the_world_is_drawn,
    "help_the_map_grow": help_the_map_grow,
}
