from __future__ import annotations

OAK = ("oak", "704631")
GILT = ("brass", "b99452")
STONE = ("cut_stone", "898789")
SILVER = ("silver_inlay", "d4d7dc")


def furnish(rows, theme: str, shift: tuple, half_width: float, half_depth: float, floor: float) -> None:
    def place(part, x, y, z, width, high, depth, finish, yaw=0.0):
        if min(width, depth) > 1.5:
            for side in (-1, 1):
                place(part, x + side * width / 4, y, z, width / 2, high, depth, finish)
            return
        rows.box("tower_" + part, (shift[0] + x, floor + y, shift[1] + z), (width, high, depth), *finish)
        rows.rows[-1]["yaw"] = yaw

    if theme == "library":
        torn_case(place, -half_width + 1.65, -half_depth * 0.43)
        portrait(place, -half_depth + 0.09)
    elif theme == "bedchamber":
        bed(place, -half_depth)
        mirror(place, half_width - 0.11)
        curtains(place, half_depth - 0.16)


def torn_case(place, x, z):
    for y in (1.85, 2.45):
        place("torn_fixing", x - 1.6, y, z, 0.12, 0.17, 1.9, ("iron", "44312a"))
    place("fallen_back", x, 0.06, z, 2.9, 0.12, 2.15, OAK)
    for side in (-1, 1):
        place("case_stile", x, 0.31, z + side * 1.04, 2.84, 0.46, 0.1, OAK)
    for column in range(5):
        place("fallen_shelf", x + (column - 2) * 0.69, 0.27, z, 0.12, 0.38, 1.96, OAK)
    for i, colour in enumerate(("b09066", "6e3135", "354045", "752b29", "455141", "ccad75")):
        place("scattered_book", x + 1.74 + 0.54 * (i % 2), 0.058, z + (i - 3) * 0.47,
              0.31, 0.11, 0.37, ("paint", colour), (i + 1) * 47.0)


def portrait(place, z):
    place("portrait_frame", 0, 2.21, z, 1.76, 2.56, 0.13, OAK)
    place("portrait_frame", 0, 2.21, z + 0.08, 1.65, 2.41, 0.05, GILT)
    place("portrait", 0, 2.21, z + 0.12, 1.55, 2.31, 0.05, ("paint", "222128"))
    for y, width, height, colour in ((1.55, 1.36, 0.92, "722028"), (2.12, 1.04, 0.16, "a63633"),
                                     (2.58, 0.69, 0.76, "5f202a"), (2.99, 0.4, 0.06, "77232e")):
        place("red_robe", 0, y, z + 0.153, width, height, 0.023, ("paint", colour))
    place("portrait_face", 0.035, 2.58, z + 0.17, 0.46, 0.54, 0.024, ("paint", "cca775"))
    for side in (-1, 1):
        place("portrait_eye", 0.035 + side * 0.105, 2.69, z + 0.19, 0.1, 0.039, 0.024, ("paint", "392426"))
    place("portrait_lips", 0.05, 2.46, z + 0.19, 0.2, 0.031, 0.023, ("paint", "773531"))


def bed(place, z):
    for x in (-1.28, 1.28):
        for end in (0.25, 3.54):
            place("bed_pillar", x, 0.81, z + end, 0.24, 1.62, 0.24, STONE)
            place("bed_finial", x, 1.65, z + end, 0.3, 0.12, 0.3, GILT)
    place("bed_head", 0, 1.05, z + 0.21, 2.46, 1.92, 0.33, STONE)
    place("bed_crest", 0, 2.05, z + 0.21, 2.54, 0.1, 0.4, GILT)
    place("bed_plinth", 0, 0.3, z + 1.91, 2.4, 0.57, 3.17, STONE)
    place("bed_slab", 0, 0.6, z + 1.91, 2.69, 0.22, 3.23, ("white_stone", "c4c0af"))
    place("bed_cover", 0, 0.79, z + 2.3, 2.46, 0.18, 2.61, ("paint", "21473b"))
    for x in (-0.6, 0.6):
        place("bed_pillow", x, 0.86, z + 0.75, 1.09, 0.3, 0.62, ("paint", "d2be9b"))


def mirror(place, x):
    place("mirror_glass", x, 2.09, 0, 0.11, 2.67, 2.04, ("silver_inlay", "8095a0"))
    for side in (-1, 1):
        place("mirror_frame", x, 2.09, side * 1.06, 0.18, 2.67, 0.11, SILVER)
        place("mirror_frame", x, 2.09 + side * 1.39, 0, 0.18, 0.11, 2.21, SILVER)
        for k in range(5):
            place("mirror_bead", x - 0.09, 2.09 + side * 1.39, (k - 2) * 0.42, 0.09, 0.18, 0.13, GILT)


def curtains(place, z):
    place("curtain_rod", 0, 3.4, z, 3.6, 0.1, 0.11, GILT)
    for side in (-1, 1):
        for fold in range(5):
            colour = "275139" if fold % 2 else "19392e"
            place("velvet", side * (0.77 + 0.18 * fold), 1.83, z - (fold % 2) * 0.07, 0.18, 3.12, 0.1, ("paint", colour))
        place("velvet_band", side * 1.13, 1.17, z - 0.12, 0.91, 0.11, 0.09, GILT)
