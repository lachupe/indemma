from __future__ import annotations

import argparse
import io
import math
from pathlib import Path

import numpy as np
from PIL import Image

from tools.blender import glb_share_picture
from tools.house_lab.rivendell_landmarks import ROOT, WatertightMesh, write_glb

OUT = ROOT / "assets/house_parts/rivendell_interiors"
RADIUS = 7.25
THICK = .20
HEIGHT = 4.15
STEP = math.tau / 32
WHITE = np.ones(3)


def arc_band(inner: float, outer: float) -> list[tuple[float, float]]:
    angles = np.linspace(-STEP / 2, STEP / 2, 6)
    front = [(inner * math.sin(angle), RADIUS - inner * math.cos(angle)) for angle in angles]
    back = [(outer * math.sin(angle), RADIUS - outer * math.cos(angle)) for angle in reversed(angles)]
    return front + back


def arc() -> WatertightMesh:
    mesh = WatertightMesh()
    mesh.add_prism(arc_band(RADIUS, RADIUS + THICK), 0.0, HEIGHT, WHITE, WHITE)
    rim = arc_band(RADIUS - .035, RADIUS + .012)
    for bottom, top in ((.025, .14), (3.99, 4.125)):
        mesh.add_prism(rim, bottom, top, WHITE * .86, WHITE)
    return mesh


def return_centre(sign: int) -> tuple[float, float]:
    return ((-RADIUS * math.cos(STEP) - 7.90) / 2, sign * (RADIUS * math.sin(STEP) + 1.04) / 2)


def entrance_return(sign: int) -> WatertightMesh:
    mesh = WatertightMesh()
    centre_x, centre_z = return_centre(sign)
    points = [(-RADIUS * math.cos(STEP), sign * RADIUS * math.sin(STEP)), (-7.90, sign * 1.04),
              (-7.90, sign * 1.24), (-(RADIUS + THICK) * math.cos(STEP), sign * (RADIUS + THICK) * math.sin(STEP))]
    profile = [(-(z - centre_z), x - centre_x) for x, z in points]
    mesh.add_prism(profile, 0.0, HEIGHT, WHITE, WHITE)
    return mesh


def oak_texture() -> bytes:
    width, height = 512, 1024
    x, y = np.meshgrid(np.linspace(0, 1, width), np.linspace(0, 1, height))
    board = np.minimum((x * 5).astype(int), 4)
    local = x * 5 - board
    bends = .013 * np.sin(y * 10 + board * .8) + .009 * np.sin(y * 25 + board * 1.7)
    growth = np.sin((local + bends) * 55 + 1.1 * np.sin(y * 4 + board))
    fine = np.sin((local + bends) * 197 + .7 * np.sin(y * 17 + board))
    seam = np.exp(-((np.minimum(local, 1 - local)) / .012) ** 2)
    tone = .96 + .034 * growth + .018 * fine - .21 * seam + .025 * np.sin(board * 2.4)
    rgb = np.clip(np.array([169, 125, 83]) * tone[:, :, None], 0, 255).astype(np.uint8)
    buffer = io.BytesIO()
    Image.fromarray(rgb).save(buffer, format="PNG", compress_level=9)
    return buffer.getvalue()


def write(path: Path, mesh: WatertightMesh, texture: bytes) -> None:
    verts = np.asarray(mesh.verts)
    left, right = verts[:, 0].min(), verts[:, 0].max()
    mesh.uvs = [((x - left) / (right - left), 1.0 - y / HEIGHT) for x, y, _z in mesh.verts]
    write_glb(path, mesh, "Polished oak circular lining", "indemma-blue-oak", .38)
    doc, binary = glb_share_picture.read(path.read_bytes())
    image = len(doc["bufferViews"])
    doc["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(texture)})
    doc["images"] = [{"bufferView": image, "mimeType": "image/png"}]
    doc["textures"] = [{"source": 0}]
    doc["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"] = {"index": 0}
    binary = binary + texture
    doc["buffers"][0]["byteLength"] = len(binary)
    path.write_bytes(glb_share_picture.write(doc, binary))


def generate(out: Path = OUT) -> None:
    texture = oak_texture()
    write(out / "blue-oak-arc.glb", arc(), texture)
    write(out / "blue-oak-return-north.glb", entrance_return(-1), texture)
    write(out / "blue-oak-return-south.glb", entrance_return(1), texture)


def placements() -> list[dict]:
    def at(piece, side, x, z, facing):
        along = x if side in ("north", "south") else z
        off = 8.0 - (abs(z) if side in ("north", "south") else abs(x))
        return dict(prop="wall_relief", pieces=[piece], anchor="wall", side=side, along=round((along + 8.0) / 16.0, 8),
                    off=round(off, 8), up=0.0, facing=round(facing, 8), height=HEIGHT, tint="none",
                    evidence='FEAT.633 (104157 A Blue Room): "The solid walls of soft, polished oak are without windows"; circular lining inside the existing room, returning to the west door.')
    result = []
    into = {"north": 180., "east": 270., "south": 0., "west": 90.}
    for index in range(32):
        if index in (15, 16):
            continue
        angle = STEP * (index + .5)
        x, z = RADIUS * math.cos(angle), RADIUS * math.sin(angle)
        side = ("east" if x > 0 else "west") if abs(x) > abs(z) else ("south" if z > 0 else "north")
        yaw = math.degrees(math.atan2(-math.cos(angle), -math.sin(angle)))
        bearing = (180.0 - yaw) % 360.0
        facing = (bearing - into[side] + 180.0) % 360.0 - 180.0
        result.append(at("rivendell_blue_oak_arc", side, x, z, facing))
    for sign, which in ((-1, "north"), (1, "south")):
        x, z = return_centre(sign)
        result.append(at("rivendell_blue_oak_return_" + which, "west", x, z, 0.0))
    return result


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, default=OUT)
    generate(parser.parse_args().out)


if __name__ == "__main__":
    main()
