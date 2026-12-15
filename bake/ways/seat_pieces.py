from __future__ import annotations

import argparse
import sys

SEAT = "way_ground_seat"
HEIGHT = "way_height"
KINDS = (SEAT, HEIGHT)

READS = "way_seat_reads"
BY = "way_seat"
STEP = "8s"
ANCHOR = "end"


def stage_kinds():
    from bake.ways import gate_pieces, shell_pieces, wall_pieces, way_pieces
    return (way_pieces.END, way_pieces.SIDE, gate_pieces.KIND, wall_pieces.KIND) + shell_pieces.KINDS


def inputs():
    from bake.ways import land_ways
    return land_ways.BASE_INPUTS + stage_kinds()


class Seated:
    def __init__(self, ground, heights, woken, held, gone=(), whole=True):
        self.ground, self.heights, self.woken, self.held = ground, heights, woken, held
        self.gone, self.whole = set(gone), whole


def put(tx, shell_ends, seated):
    from bake.ways import way_records
    if isinstance(shell_ends, Shell):
        shell_ends = {rid: shell_ends.get(rid) for rid in seated.woken}
    old, new = way_records.ground_ends(shell_ends), way_records.ground_ends(seated.ground)
    if old != new:
        raise ValueError("way records: over the ground on one land only: %s" % sorted(old ^ new)[:20])
    if seated.whole:
        way_records.put_kind(tx, SEAT, {rid: ground_of(own) for rid, own in seated.ground.items() if ground_of(own)}, BY)
        way_records.put_kind(tx, HEIGHT, seated.heights, BY)
        way_records.put_kind(tx, READS, seated.held, BY)
    else:
        for rid in sorted(seated.woken):
            own = ground_of(seated.ground.get(rid) or {})
            if own:
                tx.put(SEAT, rid, own, BY)
            else:
                tx.remove(SEAT, rid, BY)
            rows = seated.heights.get(rid)
            if rows:
                tx.put(HEIGHT, rid, rows, BY)
            else:
                tx.remove(HEIGHT, rid, BY)
            tx.put(READS, rid, seated.held[rid], BY)
        for rid in sorted(seated.gone):
            tx.remove(SEAT, rid, BY)
            tx.remove(HEIGHT, rid, BY)
            tx.remove(READS, rid, BY)
    return sorted(new)


def lay(doc, tx):
    from bake.ways import way_records
    way_records.lay_seats(doc, tx.all(SEAT))
    way_records.put_heights(doc, tx.all(HEIGHT))


def ground_of(records):
    return {d: e for d, e in records.items() if e.get("ground")}


class Shell:
    def __init__(self, tx):
        self.tx = tx
        self.rooms = {}

    def get(self, rid):
        from bake.ways import shell_pieces, way_pieces, way_records
        if rid not in self.rooms:
            ends = {rid: self.tx.get(way_pieces.END, rid) or {}}
            down = ends[rid].get("down")
            if down and down.get("far") and way_records.follows_up(down):
                far = down["far"]
                ends[far] = self.tx.get(way_pieces.END, far) or {}
            seats = {(room, direction): anchor for room in ends
                     for direction, anchor in (self.tx.get(shell_pieces.SEAT, room) or {}).items()}
            way_records.set_shell({"ends": ends}, seats)
            self.rooms[rid] = ends[rid]
        return self.rooms[rid]


def reads_change(tx, kind, key):
    from bake.ways import land_ways
    return land_ways.reads_change(tx, kind, key)


def main(argv=None):
    from bake.ways import way_records
    parser = argparse.ArgumentParser(prog="python3 -m bake.ways.seat_pieces",
                                     description="The ground ends seated on the final land (its layout laid out in Python "
                                     "and put as the seat stage's layout pieces, the ends decided in Python) and every end's heights over the "
                                     "records through the cave shell, put as pieces (way_ground_seat, way_height).")
    for name in ("map", "world"):
        parser.add_argument("--" + name, required=True)
    parser.add_argument("--store", default=None)
    from bake.ways.seat_queue import seat
    from bake.layout_rooms import solve
    solve.seeded(argv)
    a = parser.parse_args(argv)
    from bake.layout_py import world_surface
    from bake.props import pieces
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        seat(store, a.map, a.world)
    except (ValueError, way_records.NoWayBake, world_surface.NoLand, pieces.NoProps, LookupError) as error:
        print(error, file=sys.stderr)
        return 1
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
