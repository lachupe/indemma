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


def gems(columns: tuple[float, ...]) -> tuple[WatertightMesh, list[int]]:
    groups = [WatertightMesh() for _colour in GEMS]
    for centre in columns:
        for index in range(17):
            y = .055 + index * .1425
            wave = .075 * math.sin(math.tau * y / .8)
            jewel(groups[1], centre - .25 + wave, y, .039, EMERALD, 1.16)
            jewel(groups[3], centre + .25 - wave, y, .039, SAPPHIRE, 1.16)
        for y in (.39, 1.16, 1.92):
            for k in range(8):
                angle = math.tau * k / 8
                x = centre + .17 * math.cos(angle)
                height = y + .17 * math.sin(angle)
                colour_index = 0 if k % 2 else 2
                jewel(groups[colour_index], x, height, .048, GEMS[colour_index])
            jewel(groups[2], centre, y, .086, OPAL)
        for y in (.055, .77, 1.54, 2.335):
            jewel(groups[0], centre, y, .058, RUBY, 1.10)
    merged = WatertightMesh()
    lengths = []
    for group in groups:
        start = len(merged.verts)
        merged.verts.extend(group.verts)
        merged.norms.extend(group.norms)
        merged.uvs.extend(group.uvs)
        merged.cols.extend(group.cols)
        merged.indices.extend(start + index for index in group.indices)
        lengths.append(len(group.indices))
    return merged, lengths


def write_gems(path: Path, columns: tuple[float, ...]) -> None:
    mesh, counts = gems(columns)
    write_glb(path, mesh, "ruby emerald opal sapphire inlays", "indemma-rivendell-interiors", .35)
    doc, binary = glb_share_picture.read(path.read_bytes())
    primitive = doc["meshes"][0]["primitives"][0]
    accessor = doc["accessors"][primitive["indices"]]
    component_bytes = 2 if accessor["componentType"] == 5123 else 4
    materials = []
    primitives = []
    offset = 0
    for name, colour, count in zip(("ruby", "emerald", "opal", "sapphire"), GEMS, counts, strict=True):
        index = len(doc["accessors"])
        doc["accessors"].append({**accessor, "byteOffset": offset * component_bytes, "count": count})
        primitives.append({**primitive, "material": len(materials), "indices": index})
        materials.append({"name": name, "pbrMetallicRoughness": {"baseColorFactor": [1., 1., 1., 1.],
                          "metallicFactor": .10, "roughnessFactor": .35}, "emissiveFactor": (colour * .72).tolist()})
        offset += count
    doc["meshes"][0]["primitives"] = primitives
    doc["materials"] = materials
    path.write_bytes(glb_share_picture.write(doc, binary))


def swords() -> WatertightMesh:
    mesh = WatertightMesh()
    for index in range(6):
        x = (index // 2 - 1) * 4.0 + (-.35 if index % 2 == 0 else .35)
        hilt = .48 + index % 2 * .12
        tip = 1.84 + .12 * (index % 3)
        guard = (GOLD, SILVER, BRONZE)[index // 2]
        steel = STEEL * (.83 + .055 * index)
        sword(mesh, (x, hilt), (x + .025 * (-1) ** index, tip), .09, .062 + .011 * (index % 3), steel, guard)
        for y in (hilt + .28, tip - .24):
            mesh.add_box(x - .12, y - .035, -.055, x + .12, y + .035, .082, guard * .75)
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



ROCK = srgb_hex("8e8d81")
CARVED = srgb_hex("aaa79a")
RECESS = srgb_hex("585952")


def alcove(mesh: WatertightMesh, x: float, y: float, figure: int) -> None:
    arch = [(x - .21, y + .05), (x + .21, y + .05), (x + .21, y + .69),
            (x + .17, y + .79), (x + .10, y + .86), (x, y + .93),
            (x - .10, y + .86), (x - .17, y + .79), (x - .21, y + .69)]
    mesh.add_extruded_xy(arch, -.075, .018, RECESS, ROCK)
    rim = [np.array([px, py, .04]) for px, py in arch[2:]]
    mesh.add_tube(rim, [.024] * len(rim), 7, lambda _l, span: CARVED * (.86 + .05 * (span % 3)))
    for sign in (-1, 1):
        xx = x + sign * .21
        mesh.add_box(xx - .022, y + .045, .012, xx + .022, y + .70, .091, ROCK)
        mesh.add_box(xx - .031, y + .055, .025, xx + .031, y + .12, .103, CARVED)
    mesh.add_box(x - .215, y + .045, -.010, x + .215, y + .09, .111, CARVED)
    robe = [(x - .115, y + .13), (x - .102, y + .29), (x - .08, y + .46),
            (x - .13, y + .58), (x - .06, y + .63), (x + .06, y + .63),
            (x + .13, y + .58), (x + .08, y + .46), (x + .105, y + .26),
            (x + .115, y + .13)]
    coat = CARVED * (.87 + .025 * (figure % 5))
    mesh.add_extruded_xy(robe, .012, .098, coat, ROCK)
    for k in (-1, 0, 1):
        base = np.array([x + k * .055, y + .15, .101])
        waist = np.array([x + k * .027, y + .43, .122])
        mesh.add_tube([base, waist], [.009, .004], 5, lambda _l, _s: coat * .83)
    ellipsoid(mesh, (x, y + .64, .074), (.035, .045, .035), coat, 7, 4)
    hair = CARVED * (.72 + .045 * (figure % 4))
    for sign in (-1, 1):
        ellipsoid(mesh, (x + sign * .058, y + .705, .074), (.035, .101 - .013 * (figure % 3), .043), hair, 8, 4)
    ellipsoid(mesh, (x, y + .720, .093), (.064, .088, .047), coat, 10, 5)
    ellipsoid(mesh, (x, y + .708, .144), (.015, .023, .017), coat * 1.04, 6, 4)
    for sign in (-1, 1):
        ellipsoid(mesh, (x + sign * .027, y + .735, .132), (.016, .007, .009), hair, 6, 3)
    if figure % 3 == 0:
        hands = [(x - .03, y + .43, .148), (x + .04, y + .43, .148)]
    elif figure % 3 == 1:
        hands = [(x - .07, y + .35, .140), (x + .07, y + .54, .140)]
        mesh.add_box(x + .035, y + .39, .104, x + .075, y + .56, .139, ROCK)
    else:
        hands = [(x + .04, y + .48, .153), (x - .02, y + .38, .145)]
        mesh.add_box(x - .04, y + .37, .105, x + .044, y + .47, .138, ROCK)
    for sign, hand in zip((-1, 1), hands, strict=True):
        arm = [np.array([x + sign * .105, y + .55, .077]), np.array([x + sign * .098, y + .45, .123]), np.asarray(hand)]
        mesh.add_tube(arm, [.035, .026, .016], 7, lambda _l, _s: coat)
        ellipsoid(mesh, tuple(hand), (.023, .030, .018), coat * 1.05, 7, 4)
    mesh.add_box(x - .13, y + .09, .02, x + .13, y + .13, .112, CARVED)


def carved_alcoves(offset: int) -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_box(-.51, 0.0, -.085, .51, .045, .07, ROCK)
    mesh.add_box(-.51, 3.04, -.085, .51, 3.09, .07, CARVED)
    for row in range(3):
        for column, x in enumerate((-.25, .25)):
            alcove(mesh, x, .065 + row * .99, offset + row * 2 + column)
    return mesh


IVY = tuple(srgb_hex(colour) for colour in ("22452e", "315c36", "486c3d", "6b834b"))
STEM = srgb_hex("635444")
PAINT = srgb_hex("e9e7da")
PAINT_SHADE = srgb_hex("c8c9bd")


def ivy_leaf(mesh: WatertightMesh, x: float, y: float, angle: float, size: float, tone: int, depth: float) -> None:
    along = np.array([math.cos(angle), math.sin(angle)])
    across = np.array([-along[1], along[0]])
    base = np.array([x, y])
    profile = ((0., 0.), (.20, -.36), (.55, -.34), (.77, -.20), (1., 0.), (.77, .20), (.55, .34), (.20, .36))
    outline = [tuple(base + size * (a * along + b * across)) for a, b in profile]
    colour = IVY[tone % len(IVY)]
    mesh.add_extruded_xy(outline, depth - .009, depth + .009, colour, colour * .83)
    vein = [np.array([*base, depth + .011]), np.array([*(base + along * size * .82), depth + .011])]
    mesh.add_tube(vein, [.006, .002], 5, lambda _l, _s: colour * 1.15)


def pavilion_ivy() -> WatertightMesh:
    mesh = WatertightMesh()
    for branch in range(5):
        x = (branch - 2) * .155
        stem = [np.array([x + .057 * math.sin(index * .64 + branch), .06 + index * .158, -.046 + .025 * math.sin(index * .38)])
                for index in range(20)]
        mesh.add_tube(stem, [.019 - .010 * k / 19 for k in range(20)], 7, lambda _l, span: STEM * (.85 + .047 * span))
        for k, point in enumerate(stem[1:-1]):
            sign = (-1) ** (k + branch)
            angle = math.pi / 2 + sign * .85
            size = .12 + .035 * ((k + branch) % 4) / 3
            xx = float(point[0]) + .025 * sign
            yy = float(point[1])
            depth = .035 + .015 * math.sin(k + branch)
            mesh.add_tube([point, np.array([xx, yy, depth])], [.008, .005], 6, lambda _l, _s: STEM)
            ivy_leaf(mesh, xx, yy, angle, size, k + branch, depth + .012)
            if k % 3 == 0:
                ivy_leaf(mesh, xx, yy, -math.pi / 3 + sign * .52, size * .87, k + branch + 2, depth + .024)
    return mesh


def rail_ivy() -> WatertightMesh:
    mesh = WatertightMesh()
    path = [np.array([-2.10 + k * .105, .78 + .025 * math.sin(k * .69), -.03 + .02 * math.cos(k * .52)]) for k in range(41)]
    mesh.add_tube(path, [.025] * len(path), 8, lambda _l, _s: STEM)
    for index in range(1, 40, 2):
        px, py, pz = path[index]
        reach = .26 + .34 * ((index // 2) % 5) / 4
        points = [np.array([px + .045 * math.sin(k + index), py - k * reach / 5, pz + k * .018]) for k in range(6)]
        points[0] = path[index]
        mesh.add_tube(points, [.015 - .008 * k / 5 for k in range(6)], 6, lambda _l, _s: STEM)
        for k, point in enumerate(points[1:]):
            ivy_leaf(mesh, float(point[0]), float(point[1]), (-1) ** (index + k) * .85 - math.pi / 2,
                     .13 + .025 * (k % 3), index + k, float(point[2]) + .026)
    return mesh


def river_post() -> WatertightMesh:
    """Vines follow the twist of the carved posts on the river and sunrise balconies."""
    mesh = WatertightMesh()
    stone = srgb_hex("e1dbca")
    trim = srgb_hex("f3ebd8")
    # Octagonal foot, tapered shaft and a collar at handrail height.
    profile = [(0., .198), (.095, .198), (.15, .151), (.18, .16), (.205, .118),
               (.79, .098), (.915, .155), (.963, .187), (1.016, .187), (1.063, .117)]
    rings = [[np.array([x, y, z]) for x, z in regular_ring(0., 0., radius, 8)] for y, radius in profile]
    mesh.add_loft(rings, lambda level, side: (trim if level in (2, 7) else stone) * (.93 + .07 * (side % 2)))
    # Paired stone ribs meet at the tip, leaving a pierced bud above the rail.
    for angle in (0., math.pi / 2, math.pi, 3 * math.pi / 2):
        rib = [np.array([r * math.cos(angle), y, r * math.sin(angle)]) for y, r in
               [(1.025, .065), (1.12, .13), (1.206, .146), (1.282, .117), (1.375, .044), (1.447, .009)]]
        mesh.add_tube(rib, [.041, .033, .027, .025, .022, .015], 6, lambda _s, _i: trim)
    for offset in range(3):
        points = []
        for i in range(21):
            t = i / 20
            angle = 2 * math.pi * (offset / 3 + t * .82)
            radius = .123 - .019 * t + .052 * abs(2 * t - 1) ** 4
            points.append(np.array([radius * math.cos(angle), .134 + t * .836, radius * math.sin(angle)]))
        if offset == 0:
            mesh.add_tube(points, [.018] * len(points), 5, lambda _s, _i: STEM)
            for i in range(2, 20, 2):
                start = points[i]
                outward = start * np.array([1., 0., 1.])
                along = np.array([outward[2], 0., -outward[0]]) * (-1 if i % 4 else 1)
                tip = start + .77 * outward + .85 * along + np.array([0., .095 if i < 13 else -.09, 0.])
                centre = (start + tip) / 2 + outward * .18
                mesh.add_tube([start, centre, tip], [.009, .052, .003], 5, lambda _s, _i, tone=i: IVY[(tone // 2) % 4])
        else:
            mesh.add_tube(points, [.023] * len(points), 6, lambda _s, _i: trim)
    return mesh


def white_bench() -> WatertightMesh:
    mesh = WatertightMesh()
    for sign in (-1, 1):
        x = sign * .62
        for z in (-.175, .175):
            mesh.add_box(x - .095, 0.0, z - .064, x + .095, .065, z + .064, PAINT_SHADE, PAINT)
            points = [np.array([x, .06, z]), np.array([x + sign * .035, .20, z]), np.array([x, .388, z])]
            mesh.add_tube(points, [.062, .043, .075], 7, lambda _l, s: PAINT * (.92 + .025 * (s % 3)))
        mesh.add_box(x - .075, .28, -.23, x + .075, .39, .23, PAINT_SHADE)
    mesh.add_box(-.67, .20, -.035, .67, .27, .035, PAINT)
    for k in range(4):
        z = -.245 + k * .126
        mesh.add_box(-.875, .39, z, .875, .455, z + .112, PAINT_SHADE, PAINT * (1.0 - k * .012))
    return mesh

def write(path: Path, mesh: WatertightMesh, name: str, metal: float = 0.0) -> None:
    write_glb(path, mesh, name, "indemma-rivendell-interiors", .4 if metal else .8)
    doc, binary = glb_share_picture.read(path.read_bytes())
    material = doc["materials"][0]
    material["pbrMetallicRoughness"]["metallicFactor"] = metal
    path.write_bytes(glb_share_picture.write(doc, binary))


def generate(out: Path = OUT) -> None:
    out.mkdir(parents=True, exist_ok=True)
    write_gems(out / "crystal-inlay.glb", (-1.47, 1.47))
    write_gems(out / "crystal-inlay-single.glb", (0.0,))
    write(out / "sword-display.glb", swords(), "Six swords of the elven smiths", metal=.65)
    write(out / "silver-tree.glb", tree(True), "Small silver tree")
    write(out / "gold-tree.glb", tree(False), "Small golden tree")
    write(out / "carved-alcoves-west.glb", carved_alcoves(0), "Six carved statues in west cliff alcoves")
    write(out / "carved-alcoves-east.glb", carved_alcoves(6), "Six carved statues in east cliff alcoves")
    write(out / "pavilion-ivy.glb", pavilion_ivy(), "Dense climbing ivy on the white pavilion")
    write(out / "pavilion-rail-ivy.glb", rail_ivy(), "Trailing ivy on the pavilion marble rail")
    write(out / "river-post.glb", river_post(), "Carved white stone and live vine at the Bruinen rail")
    write(out / "white-balcony-bench.glb", white_bench(), "White-painted balcony bench")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, default=OUT)
    generate(parser.parse_args().out)


if __name__ == "__main__":
    main()
