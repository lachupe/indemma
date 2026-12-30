import argparse
import dataclasses
import json
import os
import sys

import numpy as np

PLACES = {"passage": ("space:escape-route", "18093"), "cavern": ("space:sloping-corridor", "8148"), "rough": ("space:inner-caves", "8118")}
EYE, FIGURE_AHEAD, ROOM_HALF = 1.6, 5.0, 8.0


def views_of(step, mesh, place_name, f, room, storey):
    x, y = room.centre
    bearings = np.radians(np.arange(0.0, 360.0, 10.0))
    steps = np.arange(0.25, 3.0 * ROOM_HALF, 0.25)
    px, py = x + np.cos(bearings)[:, None] * steps, y + np.sin(bearings)[:, None] * steps
    rock = f(px, py) > 0.0
    reach = np.where(rock.any(axis=1), steps[np.argmax(rock, axis=1)], steps[-1])
    best = int(np.argmax(reach + np.roll(reach, 1) + np.roll(reach, -1)))
    along = np.array([np.cos(bearings[best]), np.sin(bearings[best])])
    side = np.array([-along[1], along[0]])
    floor = float(mesh.heights(f, np.array([x]), np.array([y]))[0][0]) + storey * mesh.LEVEL

    def at(point, up):
        return [round(float(point[0]), 2), round(float(floor + up), 2), round(float(-point[1]), 2)]
    stand = np.array([x, y])
    far = float(reach[best])
    figure = stand + along * min(FIGURE_AHEAD, far * 0.7) + side * 1.0
    wall = stand + along * far * 0.8 + side * far * 0.45
    ahead = stand + along * far
    return {"%s-ahead" % place_name: {"eye": at(stand, EYE), "look": at(ahead, EYE), "figure": at(figure, 0.0), "lamp": at(stand + along * 1.5, 0.0)},
            "%s-wall" % place_name: {"eye": at(stand, EYE), "look": at(wall, EYE + 0.4), "figure": at(stand + (wall - stand) * 0.7, 0.0), "lamp": at(stand + along, 0.0)}}


def export(variant, out, edges, wanted):
    from bake.cave_shell import field as fields
    from bake.cave_shell import mesh, packing, step, tone
    from bake.cave_shell import rooms as room_data
    from bake.tiles import pack
    if variant == "soft":
        fields.FINISHES["natural"] = dataclasses.replace(fields.FINISHES["natural"], block=fields.NATURAL_BLOCK_SOFT)
    views = {}
    for place_name in wanted:
        frame, room_id = PLACES[place_name]
        prep = step.frame_prep(room_data.frame_inputs(frame, edges, room_data.default_map(), step.PILOT))
        header = {"tile": packing.TILE, "materials": packing.MATERIALS, "layers": list(tone.LAYERS), "overlays": list(tone.OVERLAYS),
                  "layer_bytes": packing.LAYER_BYTES, "formations": [], "frames": {frame: dict(prep["info"], storeys={})}}
        blob, at = [], 0
        for storey, spots in prep["spots"]:
            cuts = step.brows_task(prep["place"], spots, storey)
            plan = step.plan_part(prep["place"], spots, storey, cuts, 0, prep["members"][storey])
            _plans, aprons = step.joined_plan(prep["place"], spots, storey, [plan])
            done = step.tiles_task(prep["place"], spots, storey, cuts, aprons)
            cells = header["frames"][frame]["storeys"][str(storey)] = {}
            for cell, packed, raw_size in done["tiles"]:
                cells[cell] = [at, len(packed), raw_size]
                blob.append(packed)
                at += len(packed)
            f = step.storey_field(step.placed(prep["place"], spots), storey, cuts, aprons)
            for room in f.members:
                if room.id == room_id:
                    views.update(views_of(step, mesh, place_name, f, room, storey))
        path = os.path.join(out, "%s-%s.bin" % (place_name, variant))
        pack.write_store(path, header, blob)
        print("%s: %s, room %s, %d bytes" % (path, frame, room_id, os.path.getsize(path)))
    return views


def main():
    parser = argparse.ArgumentParser(description="Writes one cave frame's shell for tools/house_lab/cave_face_view.gd")
    parser.add_argument("--out", required=True)
    parser.add_argument("--edges", required=True, help="edges.json.gz of a baked world")
    parser.add_argument("--variant", choices=("before", "after", "soft"), required=True)
    parser.add_argument("--code", help="the checkout whose bake/ builds the shell (before: one of the commit before the change)")
    parser.add_argument("--places", nargs="*", default=list(PLACES), choices=list(PLACES))
    args = parser.parse_args()
    out, edges = os.path.abspath(args.out), os.path.abspath(args.edges)
    code = os.path.abspath(args.code or os.path.join(os.path.dirname(__file__), "..", ".."))
    sys.path.insert(0, code)
    os.chdir(code)
    os.makedirs(out, exist_ok=True)
    views = export(args.variant, out, edges, args.places)
    if args.variant == "after":
        with open(os.path.join(out, "views.json"), "w") as handle:
            json.dump(views, handle, indent=1)


if __name__ == "__main__":
    main()
