import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake import land_inputs as li  # noqa: E402
from bake import regions  # noqa: E402


def main(source, out):
    made = json.load(open(source))
    overlay = made["overlay"]
    box = li.Box(made["box"]["west"], made["box"]["north"], made["box"]["wide"], made["box"]["deep"])
    rooms = [{"id": r["id"], "x": r["x"], "y": r["y"], "terrain": r["terrain"],
              "land": regions.land_of_room(r["area"], r["id"], {**overlay, "rooms": overlay.get("rooms", {})})} for r in made["rooms"]]
    colours = li.palette(overlay)
    rock = li.region_rock(rooms, made["ranges"], made["spots"], overlay, box, colours["rock_color"])
    whole, partial = li.plate_cut({str(n): tuple(p) for n, p in enumerate(made["plates"])})
    with open(os.path.join(out, "country.bin"), "wb") as handle:
        handle.write(li.country(rooms, box).tobytes())
    with open(os.path.join(out, "rock.bin"), "wb") as handle:
        handle.write(rock.tobytes())
    json.dump({"palette": {k: [float(c) for c in v] for k, v in colours.items()}, "whole": sorted(whole), "partial": partial},
              open(os.path.join(out, "python.json"), "w"))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
