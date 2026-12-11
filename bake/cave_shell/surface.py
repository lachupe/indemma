"""The colour a shell's rock shows point by point, over its room's tone (tone.py): what makes it read as stone that has a history.

Broad warm and cool patches, beds of paler and darker stone, mineral streaks running down, ledges lit on their lip, and dark creases where
wall meets floor. All of it is a vertex colour, so it costs no draw and no texture. Natural rock shows it whole, dug rock a little."""
from __future__ import annotations

import numpy as np

from bake.cave_shell import aprons, mesh, tone
from bake.shared.noise import value_noise

BED_HEIGHT = 1.35     # units from one bed of stone to the next
STREAK_FROM = 0.62    # how rare a mineral streak is
CREASE_WIDE, CREASE_HIGH = 1.5, 1.0   # how far from the wall and up it the dark of a crease reaches
CREASE_DARK = 0.5
OCHRE, SLATE, CHALK = (1.34, 1.02, 0.62), (0.78, 0.92, 1.14), (1.3, 1.26, 1.16)


def shades(f, v):
    """(n, 3) multipliers of what the rock itself shows at shell points (x, height, -y), around 1."""
    px, h, py = v[:, 0], v[:, 1], -v[:, 2]
    soft = 0.3 + 0.7 * f.blended(px, py, "soft")
    drift = np.clip((value_noise(px / 13.0 + 3.1, py / 13.0 - 1.7) - 0.5) * 3.2, -1.0, 1.0)
    mottle = value_noise(px / 4.7 + h / 5.0, py / 4.7 - h / 6.0) - 0.5
    fine = value_noise(px / 1.5 + h / 1.3, py / 1.5 - h / 1.2) - 0.5
    beds = np.sin((h + 1.4 * value_noise(px / 12.0, py / 12.0 + 2.2)) * 2.0 * np.pi / BED_HEIGHT)
    streak = np.clip((value_noise(px / 2.3 - 4.0, py / 2.3 + 6.0) - STREAK_FROM) / (1.0 - STREAK_FROM), 0.0, 1.0)
    chalk = np.clip((value_noise(px / 3.4 + 9.0, py / 3.4 - h / 4.0) - 0.7) / 0.3, 0.0, 1.0)
    light = 1.0 + soft * (mottle * 0.75 + fine * 0.4 + beds * 0.13 + mesh.shelf(px, py, h) * 0.17)
    out = np.repeat(light[:, None], 3, axis=1)
    warm, cool = np.maximum(drift, 0.0) * soft * 0.75, np.maximum(-drift, 0.0) * soft * 0.75
    for amount, colour in ((warm, OCHRE), (cool, SLATE), (streak * soft * 0.8, OCHRE), (chalk * soft * 0.6, CHALK)):
        out *= 1.0 + amount[:, None] * (np.asarray(colour) - 1.0)
    floor = mesh.heights(f, px, py)[0]
    near_wall = np.exp(-np.maximum(-f(px, py), 0.0) / CREASE_WIDE)
    low = np.exp(-np.maximum(h - floor, 0.0) / CREASE_HIGH)
    return out * (1.0 - (1.0 - CREASE_DARK) * (near_wall * low)[:, None]) * aprons.crease(f, px, py)[:, None]


def at(f, v):
    """(n, 3) multipliers of shell points: the room's tone times the rock's own shades."""
    return tone.at(f, v[:, 0], -v[:, 2]) * shades(f, v)
