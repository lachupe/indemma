import copy
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.tiles import pack  # noqa: E402

shipped, fresh = sys.argv[1:3]
header, start, data = pack.read_store(shipped)
new, new_start, new_data = pack.read_store(fresh)
base = len(data) - start


def moved(row):
    return [row[0] + base, *row[1:]]


for frame, row in new["frames"].items():
    row = copy.deepcopy(row)
    for part in ("storeys", "formations"):
        row[part] = {storey: {cell: moved(at) for cell, at in cells.items()} for storey, cells in row[part].items()}
    for patch in row["secrets"].values():
        patch["block"] = moved(patch["block"])
    row["fields"] = moved(row["fields"])
    old = header["frames"][frame]
    print(frame, "keys only in the shipped row", sorted(set(old) - set(row)), "rooms the same", old["rooms"] == row["rooms"])
    header["frames"][frame] = {**old, **row}
pack.write_store(shipped, header, [data[start:], new_data[new_start:]])
