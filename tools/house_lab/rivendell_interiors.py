from __future__ import annotations

import argparse
import math
from pathlib import Path

import numpy as np

from tools.blender import glb_share_picture
from tools.house_lab.ingrove_interiors import ellipsoid, sword
from tools.house_lab.rivendell_landmarks import ROOT, WatertightMesh, regular_ring, srgb_hex, write_glb

OUT = ROOT / "assets/house_parts/rivendell_interiors"
RUBY = srgb_hex("f63f6f")
EMERALD = srgb_hex("45e4a5")
OPAL = srgb_hex("f7e3e3")
SAPPHIRE = srgb_hex("578eff")
GEMS = (RUBY, EMERALD, OPAL, SAPPHIRE)
GOLD = srgb_hex("d0a967")
STEEL = srgb_hex("b6c4ce")
BRONZE = srgb_hex("8a6945")
SILVER = srgb_hex("cadbd8")


def jewel(mesh: WatertightMesh, x: float, y: float, radius: float, colour: np.ndarray, aspect: float = 1.0) -> None:
    rings = []
    for scale, depth in ((.8, -.045), (1.0, .0), (.44, .07)):
        rings.append([np.array([x + radius * scale * math.cos(math.tau * i / 6),
                                y + radius * aspect * scale * math.sin(math.tau * i / 6), depth]) for i in range(6)])
    mesh.add_loft(rings, lambda level, span: colour * (.60 + .40 * ((level + span) % 4) / 3))


def inlay(mesh: WatertightMesh, offset: float) -> None:
    for index in range(41):
        x = -3.0 + index * .15
        wave = .47 * math.sin(math.tau * x / 2.0)
        for k, colour in enumerate((SAPPHIRE, EMERALD)):
            jewel(mesh, x + offset, 1.12 + (-1 if k else 1) * wave + (k - .5) * .85, .061, colour, 1.18)
    for centre in (-2.0, 0.0, 2.0):
        for k in range(12):
            angle = math.tau * k / 12
            x = centre + .33 * math.cos(angle)
            y = 1.12 + .33 * math.sin(angle)
            jewel(mesh, x + offset, y, .069, RUBY if k % 2 else OPAL)
        jewel(mesh, centre + offset, 1.12, .17, OPAL)
    for k in range(17):
        x = (k - 8) * .375
        jewel(mesh, x + offset, .09, .069, GEMS[k % 4])
        jewel(mesh, x + offset, 2.15, .069, GEMS[(k + 2) % 4])


def gems() -> WatertightMesh:
    mesh = WatertightMesh()
    for offset in (-3.25, 3.25):
        inlay(mesh, offset)
    return mesh


def swords() -> WatertightMesh:
    mesh = WatertightMesh()
    for index in range(6):
        x = -2.50 + index
        hilt = .48 + index % 2 * .12
        tip = 1.84 + .12 * (index % 3)
        guard = (GOLD, SILVER, BRONZE)[index // 2]
        steel = STEEL * (.83 + .055 * index)
        sword(mesh, (x, hilt), (x + .025 * (-1) ** index, tip), .09, .062 + .011 * (index % 3), steel, guard)
        for y in (hilt + .28, tip - .24):
            mesh.add_box(x - .12, y - .035, -.055, x + .12, y + .035, .045, guard * .75)
        ellipsoid(mesh, (x, hilt - .19, .09), (.052, .052, .043), guard, 8, 4)
    return mesh


def tree(silver: bool) -> WatertightMesh:
    mesh = WatertightMesh()
    bark = srgb_hex("9caaa0" if silver else "967b55")
    leaf = srgb_hex("c9e6d5" if silver else "edc56c")
    deeper = srgb_hex("7eab9a" if silver else "b29043")
    mesh.add_prism(regular_ring(0.0, 0.0, .53, 12), 0.0, .09, srgb_hex("51483a"), srgb_hex("685847"))
    trunk = [np.array([0.0, .06, 0.0]), np.array([-.08, .68, .01]), np.array([.04, 1.40, .03]), np.array([-.04, 2.28, 0.0])]
    mesh.add_tube(trunk, [.15, .115, .085, .015], 9, lambda level, span: bark * (.75 + .23 * (span % 3) / 2))
    for k in range(6):
        angle = k * 2.399963 + (.5 if silver else 0.0)
        dx, dz = math.cos(angle), math.sin(angle)
        y = 1.08 + k * .12
        reach = .75 - k * .045
        root = np.array([0., y, 0.])
        middle = np.array([dx * reach * .53, y + .38, dz * reach * .53])
        tip = np.array([dx * reach, y + .70, dz * reach])
        mesh.add_tube([root, middle, tip], [.065, .04, .013], 7, lambda _l, _s: bark)
        for sign in (-1, 1):
            fork = tip + np.array([-dz * .22 * sign, .12, dx * .22 * sign])
            mesh.add_tube([middle, fork], [.026, .009], 6, lambda _l, _s: bark)
            ellipsoid(mesh, tuple(fork), (.32, .26, .30), deeper, 9, 5)
            ellipsoid(mesh, tuple(fork + np.array([0., .18, 0.])), (.25, .24, .24), leaf, 9, 5)
            for i in range(4):
                theta = angle + math.tau * i / 4
                pos = fork + np.array([.22 * math.cos(theta), .08 + .075 * (i % 2), .20 * math.sin(theta)])
                ellipsoid(mesh, tuple(pos), (.15, .09, .13), leaf * (.86 + .04 * i), 7, 4)
    ellipsoid(mesh, (-.04, 2.36, 0.), (.37, .31, .33), leaf, 10, 5)
    return mesh


def write(path: Path, mesh: WatertightMesh, name: str, metal: float = 0.0, luminous: bool = False) -> None:
    write_glb(path, mesh, name, "indemma-rivendell-interiors", .4 if metal else .8)
    doc, binary = glb_share_picture.read(path.read_bytes())
    material = doc["materials"][0]
    material["pbrMetallicRoughness"]["metallicFactor"] = metal
    if luminous:
        material["extensions"] = {"KHR_materials_unlit": {}}
        doc["extensionsUsed"] = ["KHR_materials_unlit"]
    path.write_bytes(glb_share_picture.write(doc, binary))


def generate(out: Path = OUT) -> None:
    out.mkdir(parents=True, exist_ok=True)
    write(out / "crystal-inlay.glb", gems(), "ruby emerald opal sapphire inlays", luminous=True)
    write(out / "sword-display.glb", swords(), "Six swords of the elven smiths", metal=.65)
    write(out / "silver-tree.glb", tree(True), "Small silver tree")
    write(out / "gold-tree.glb", tree(False), "Small golden tree")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, default=OUT)
    generate(parser.parse_args().out)


if __name__ == "__main__":
    main()
