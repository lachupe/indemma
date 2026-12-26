import argparse
import json
from array import array
from contextlib import closing
from pathlib import Path

from bake.layout_rooms import kinds
from bake.shared import game_file, store


def columns(ids, tx):
    keys = {str(rid): key for key, rid in tx.field("room", "map_id").items()}
    sides = tx.field(kinds.OUTPUT, "beside")
    sides.pop(kinds.META)
    numbers = {rid: row for row, rid in enumerate(ids)}
    if len(numbers) != len(ids) or numbers.keys() != keys.keys() or set(keys.values()) != sides.keys():
        raise ValueError("the room table and layout pieces cover different rooms")
    starts = array("i", [0])
    neighbours = array("i")
    for rid in ids:
        lists = json.loads(sides[keys[rid]])
        if len(lists) != 4 or not all(isinstance(side, list) for side in lists):
            raise ValueError(f"{rid} needs four ordered lists")
        for side in lists:
            neighbours.extend(numbers[other] for other in side)
            starts.append(len(neighbours))
    return {"starts": starts, "neighbours": neighbours}


def main():
    parser = argparse.ArgumentParser(description="Extract existing layout_room neighbours in map.var order for tools/beside_probe.gd")
    parser.add_argument("--store", required=True)
    parser.add_argument("--table", required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    _, table = game_file.read_file(args.table)
    ids = table["ids"]
    with closing(store.Store(args.store, create=False)) as source:
        source.db.execute("BEGIN")
        packed = columns(ids, source.reader())
    trial = game_file.rows_file({"ids": ids, **packed}, {}, {})
    args.out.write_bytes(trial)
    print(f"rooms={len(ids)} sides={len(packed['starts'])-1} references={len(packed['neighbours'])} "
          f"columns_bytes={sum(len(a) * a.itemsize for a in packed.values())} "
          f"columns_deflate_file_bytes={len(game_file.rows_file(packed, {}, {}))} trial_with_ids_bytes={len(trial)}")


if __name__ == "__main__":
    main()
