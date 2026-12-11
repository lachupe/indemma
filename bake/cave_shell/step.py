"""The cave shell's bake step: every place of the waves (data/cave_shell_waves.json) into one file, cave_shell.bin, in a bake folder.

    python3 -m bake.cave_shell.step --out=DIR [--frames=LIST.json] [--edges=...] [--map=...] [--ways=...]

The file: b"CSH6" (packing.MAGIC), u32 length of a JSON header, the header, then the tiles, each packed on its own with zstd (bake/cave_shell/packing.py).
Header: {"tile": units, "layers": [the surfaces' names, in the order of the points' layer bytes (tone.LAYERS)], "overlays": [tone.OVERLAYS],
"frames": {frame: {"rock": html colour (ICE_ROCK for a frame tone.stone_of() makes ice), "rooms": [ids], "halls": {place: {x, y, up, range, veils}},
"storeys": {storey: {"tx,tz": [byte offset from the end of the header, packed size, raw size]}},
"fields": [the same, of every room's map of its hollow and floor]}}}.
The client (src/shared/map/cave_shell_file.gd) reads the header, then only the tiles round the player; no file, no change."""
from __future__ import annotations

import argparse
import copy
import heapq
import json
import os
import pickle
import struct
import sys
import time

FORK_SAFE = "numpy" not in sys.modules or os.environ.get("OMP_NUM_THREADS") == "1"
os.environ.setdefault("OMP_NUM_THREADS", "1")
os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")

from bake.shared import call_cache, code_ran
from bake.cave_shell import formations, mesh, packing, ways, rooms as room_data, secrets, surface, tone, zones
from bake.cave_shell.field import StoreyField


WAVES = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "data", "cave_shell_waves.json")
PILOT = os.path.join(os.path.dirname(WAVES), "cave_shell_pilot.json")


UNDER_ROCK = "under_rock"


def under_rock(frame) -> bool:
    """Whether every room of a frame (the edge table's `frames` entry) lies under rock: a cavern, a tunnel or water, its sky underground."""
    rows = list(frame.get("rooms", {}).values())
    return bool(rows) and not frame.get("vessel") and all(
        r[8] == "underground" and (r[9] in ("CAVERN", "TUNNEL") or r[9] in room_data.WET_TERRAINS) for r in rows)


def wave_frames(path=WAVES, table=None):
    """Every frame of every wave of data/cave_shell_waves.json, in order, once. A wave whose `rule` is UNDER_ROCK also takes every frame of
    `table` (the bake's edge table) whose rooms all lie under rock (under_rock()): a cave the found rules make a place of its own after the
    list was written (a one-room cave with two ways out, 20680 under the Pine Forest) is the shell's without a name in the list."""
    with open(path) as handle:
        waves = json.load(handle)["waves"]
    out = []
    for wave in waves:
        out.extend(wave["frames"])
        if wave.get("rule") == UNDER_ROCK and table is not None:
            out.extend(sorted(f for f, v in (table.get("frames") or {}).items() if under_rock(v)))
    return list(dict.fromkeys(out))


def in_bake(out, map_path, say=print, given=None):
    """The release bake's step (world_bake.py, after the planes stage): the waves' frames from the bake's own edge table, into OUT/cave_shell.bin.
    Nothing in a folder with no edge table (a bake run that makes none). The shell is baked in a process of its own (`python3 -m
    bake.cave_shell.step`), so that its pool forks from a small process, not from the world bake's. `given`: the way bake's records the
    world bake was handed (its --ways), which the shell takes in as take_in() does (bake/ways/way_records.py shell_input()), never the
    OUT/ways.json.gz it rewrites."""
    if not os.path.exists(os.path.join(out, "edges.json.gz")):
        return
    import subprocess
    from bake.shared import step_record
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    env = dict(os.environ, OMP_NUM_THREADS="1", OPENBLAS_NUM_THREADS="1")
    done = subprocess.run(step_record.command("bake.cave_shell.step", "--out", out, "--edges", os.path.join(out, "edges.json.gz"),
                                              *(["--map", map_path] if map_path else []), *(["--ways", given] if given else [])), cwd=root, env=env, capture_output=True, text=True)
    if done.returncode != 0:
        raise RuntimeError("cave shell: the step failed (exit %d): %s" % (done.returncode, (done.stderr or done.stdout)[-2000:]))
    say("  cave shell: " + done.stdout.strip().splitlines()[-1])
    say("  cave shell: " + verify(out))
    from bake import play_zones
    play_zones.write(out, say)


def verify(out):
    """FIX.657: OUT/cave_shell.bin read as the game reads it (checks.file_faults()); a ValueError where it does not read whole."""
    from bake.cave_shell import checks
    faults = checks.file_faults(os.path.join(out, "cave_shell.bin"))
    if faults:
        raise ValueError("cave_shell.bin: %d faults (%s)" % (len(faults), "; ".join(faults[:5])))
    return "the file reads whole"


def storey_parts(f, place, storey):
    """The mesh parts of one storey as the file carries them (built_parts()), its ways seated first (ways.seat()) on `f`, then built on the
    field of the seated ways (their collars, field.collars()), as the step's tasks build it."""
    ways.seat({storey: f}, place)
    seated = StoreyField(place, storey)
    if hasattr(f, "aprons"):
        seated.aprons = f.aprons
    return built_parts(seated, place, storey)


def built_parts(f, place, storey):
    """The mesh parts of one storey whose ways up are seated: the shell's, a void's column left open down, a way down's shaft cut through ground
    and lid (ways.cut_shafts(), B10b: the one place the vertical ways' footprint is cut, at the spot the way records give), and a way up's
    opening through the ceiling (B10c, ADR 0185)."""
    whole = mesh.open_voids(mesh.build(f), place.open_over(storey))
    downs = [box for _k, box in ways.shaft_boxes(place, storey)]
    ups = [box for _k, box in ways.up_boxes(place, storey)]
    parts = ways.cut_shafts(ways.cut_shafts(whole, downs), ups, ways.CEILING_PARTS)
    return ways.lined(ways.lined(parts, whole, downs, "down"), whole, ups, "up")


SPLIT_ROOMS = 100
PLAN_ROOMS = 25
ROOMS_PART = 12
WORKER_GB = 1.0
LONG_TASK = 30.0


def workers(jobs=None):
    """The pool's processes: `jobs`, else BAKE_WORKERS of machine.conf (ctx.machine_workers()), lowered so that what is free now (MemAvailable)
    keeps room for one capture Godot (GODOT_SLOT_GB of machine.conf, 8 GB by default) beside WORKER_GB a worker. At least 1."""
    from bake.shared import ctx, paths
    want = jobs if jobs else ctx.machine_workers()
    try:
        with open("/proc/meminfo") as handle:
            free = next(int(line.split()[1]) for line in handle if line.startswith("MemAvailable:")) / 1048576.0
    except (OSError, StopIteration):
        return max(1, want)
    keep = float(paths.machine("GODOT_SLOT_GB", "") or 8)
    return max(1, min(want, int((free - keep) / WORKER_GB)))


def placed(place_bytes, spots):
    """The frame as loaded, its ways as seated at a storey's turn."""
    place = pickle.loads(place_bytes)
    place.way_spots = copy.deepcopy(spots)
    return place


def frame_prep(frame, edges, map_path, records=None):
    """{place: the frame as loaded (pickled), info: its header's rock, stone and rooms, doors: as loaded, spots: [(storey, its ways as seated
    then)], ways: the header's ways (all seated), secrets: {storey: [its hidden ways' places in place.secrets]}, members: {storey: its shell
    rooms}}."""
    with open(PILOT) as handle:
        pilot = json.load(handle)
    place = room_data.load(frame, edges, map_path, PILOT, records)
    stone = tone.stone_of(place.rooms.values())
    rock = pilot.get("rock", {}).get(frame, tone.ICE_ROCK if stone == "ice" else "6a6058")
    for r in place.rooms.values():
        r.tint = tone.tint_of(r, rock)
    loaded = pickle.dumps(place)
    info = {"rock": rock, "rooms": sorted(r.id for r in place.rooms.values() if r.shell),
            "forms": {r.id: r.owner for r in place.rooms.values() if r.shell}}
    doors = copy.deepcopy(place.doors)
    ways.seat({storey: StoreyField(place, storey) for storey in place.storeys()}, place)
    ways.floor_rises(place)
    spots = [(storey, copy.deepcopy(place.way_spots)) for storey in place.storeys()]
    hidden = {storey: [i for i, row in enumerate(place.secrets) if place.rooms[row[0]].storey == storey] for storey, _ in spots}
    words = {step: word for word, step in room_data.STEP.items()}
    crossings = {(r.id, words[step]): r.way_frame.from_plan(point) for r in place.rooms.values() for step, point in r.crossings.items()}
    return {"frame": frame, "place": loaded, "info": info, "doors": doors, "spots": spots, "ways": ways.seated(place), "secrets": hidden,
            "crossings": crossings,
            "members": {storey: len(place.on(storey)) for storey, _ in spots}}


def plan_task(place_bytes, spots, storey):
    """(plans, aprons) of a storey: what grows in each room, and the floor's build-up round it."""
    f = StoreyField(placed(place_bytes, spots), storey)
    plans = formations.plan(f)
    return plans, formations.aprons(f, plans)


def plan_part(place_bytes, spots, storey, lo, hi):
    """[(room id, its pieces)] of the storey's rooms lo..hi (formations.room_pieces(): each room's pieces are its own, from its own seed)."""
    f = StoreyField(placed(place_bytes, spots), storey)
    return [(r.id, formations.room_pieces(f, r)) for r in f.members[lo:hi]]


def joined_plan(place_bytes, spots, storey, parts):
    """(plans, aprons) of a storey from its plan_part()s in their rooms' order: what plan_task() gives."""
    plans = {k: pieces for part in parts for k, pieces in part}
    return plans, formations.aprons(StoreyField(placed(place_bytes, spots), storey), plans)


def storey_task(place_bytes, spots, storey, plans, aprons):
    """A storey's blocks and rows: tiles_task(), openings_task() and rooms_task() in one."""
    return dict(tiles_task(place_bytes, spots, storey, aprons), **openings_task(place_bytes, spots, storey, aprons),
                **rooms_task(place_bytes, spots, storey, plans, aprons))


def tiles_task(place_bytes, spots, storey, aprons):
    """A storey's shell: {triangles, loose: its hollow's loose edges, folds, tiles: [(cell, packed, raw size)]}."""
    place = placed(place_bytes, spots)
    f = StoreyField(place, storey)
    f.aprons = aprons
    parts = built_parts(f, place, storey)
    out = {"triangles": sum(len(tri) for _, _, tri in parts.values()), "tiles": []}
    out["loose"] = [[round(float(c), 1) for c in m] for m in mesh.loose_edges(f, parts, folds=False)]
    out["folds"] = len(mesh.loose_edges(f, parts)) - len(out["loose"])
    for (tx, tz), batches in sorted(packing.tiles_of(parts).items()):
        raw = packing.pack_tile(batches, lambda v: surface.at(f, v), lambda v, floor: tone.layers_at(f, v[:, 0], -v[:, 2], floor))
        out["tiles"].append(("%d,%d" % (tx, tz), packing.compress(raw), len(raw)))
    return out


def openings_task(place_bytes, spots, storey, aprons):
    """A storey's openings: {halls, clears: {door: clearance} of its doors, windows: the plain windows' widths}."""
    place = placed(place_bytes, spots)
    f = StoreyField(place, storey)
    f.aprons = aprons
    out = {"halls": mesh.hearts(f), "clears": {}, "windows": mesh.plain_widths(f, place, storey)}
    for key, door in place.doors.items():
        room = place.rooms[key.split(":")[0]]
        if room.storey == storey and "clear" not in door:
            other = place.rooms.get(door["other"])
            out["clears"][key] = mesh.door_clear(f, room, other) if other is not None and other.storey == storey and room_data.shared_side(room, other) \
                else mesh.side_clear(f, room, room_data.STEP[key.split(":")[1]])
    return out


def rooms_task(place_bytes, spots, storey, plans, aprons):
    """A storey's rooms: {standing: their play zones, maps: their fields, grown: [(cell, packed, raw size)] of their formations}: its
    rooms_part()s over all its rooms and its grown_task(), joined."""
    count = len(placed(place_bytes, spots).on(storey))
    return joined_rooms([rooms_part(place_bytes, spots, storey, plans, aprons, lo, lo + ROOMS_PART) for lo in range(0, count, ROOMS_PART)],
                        grown_task(place_bytes, spots, storey, plans))


def rooms_part(place_bytes, spots, storey, plans, aprons, lo, hi):
    """The storey's rooms lo..hi: {standing: their play zones, maps: their fields} (each room's are its own, made on the storey's field)."""
    f = StoreyField(placed(place_bytes, spots), storey)
    f.aprons = aprons
    members = f.members[lo:hi]
    return {"standing": zones.rows_of(f, members), "maps": [(r.id, *mesh.room_field(f, r), plans[r.id]) for r in members if not r.wet]}


def grown_task(place_bytes, spots, storey, plans):
    """[(cell, packed, raw size)] of the storey's rooms' formations, a section a tile."""
    members = placed(place_bytes, spots).on(storey)
    sections = packing.pack_formations([(r.id, r.centre[0], -r.centre[1], r.floor, plans[r.id]) for r in members if plans[r.id]], formations.INDEX)
    return [("%d,%d" % (tx, tz), packing.compress(raw), len(raw)) for (tx, tz), raw in sorted(sections.items())]


def joined_rooms(parts, grown):
    """rooms_task()'s result from its rooms_part()s in their rooms' order and its grown_task()."""
    return {"standing": {k: row for part in parts for k, row in part["standing"].items()}, "maps": [m for part in parts for m in part["maps"]],
            "grown": grown}


def secret_task(place_bytes, spots, storey, index, aprons):
    """([(key, header row, packed, raw size)], {door: clearance}) of the hidden way at `index` of place.secrets: its patch is cut from the
    storey's own field (secrets.patches()); a door it opens takes the clearance it gives."""
    place = placed(place_bytes, spots)
    main = StoreyField(place, storey)
    main.aprons = aprons
    before = {k for k, door in place.doors.items() if "clear" in door}
    rows = [(key, patch, packing.compress(raw), len(raw)) for key, patch, raw in secrets.patches(place, storey, aprons, main, which={index})]
    return rows, {k: door["clear"] for k, door in place.doors.items() if "clear" in door and k not in before}


def whole_task(frame, edges, map_path, records=None):
    """A small frame in one task: frame_prep() and every storey's and hidden way's task in turn; (prep, {storey: (storey_task, [secret_task])})."""
    prep = frame_prep(frame, edges, map_path, records)
    done = {}
    for storey, spots in prep["spots"]:
        plans, aprons = plan_task(prep["place"], spots, storey)
        done[storey] = (storey_task(prep["place"], spots, storey, plans, aprons),
                        [secret_task(prep["place"], spots, storey, i, aprons) for i in prep["secrets"][storey]])
    return prep, done


def _call(task):
    """(the task's result, its seconds, the files it opened for reading: what the task store holds an entry by, call_cache.recorded())."""
    fn, args = task
    started = time.perf_counter()
    result, files, code = call_cache.recorded(lambda: fn(*args))
    return result, time.perf_counter() - started, files, code


KEPT_TASKS = (plan_part, tiles_task, openings_task, rooms_part, grown_task, secret_task)
IMPORT_READS = ("data/vocab/terrain_kinds.json", "data/world/bake.json",
                "data/folk_sizes.json")


def open_store():
    """The cave shell's task store, or None (MUME_BAKE_CALL_CACHE=off)."""
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    return call_cache.TaskStore.open("cave-shell", [os.path.join(root, name) for name in IMPORT_READS])


def task_chunks(args):
    """A task's arguments as the store keys them: bytes as they are (the frame's pickle), the rest pickled."""
    return [arg if isinstance(arg, bytes) else pickle.dumps(arg, protocol=4) for arg in args]


class Bake:
    """The frames' tasks, in a pool or in turn: largest first, the big frames' chains before the small frames, the results kept by frame.

    A frame of SPLIT_ROOMS rooms or more (every frame with a task store) is baked as tasks: frame_prep() loads it and seats its ways against
    every storey's field; then each storey's plan_part()s (PLAN_ROOMS rooms each, joined in the rooms' order), its tiles_task() (the shell's
    mesh, one storey), openings_task() (halls, doors' clearance, plain windows), rooms_part()s (ROOMS_PART rooms each: zones and fields,
    joined in the rooms' order) and grown_task() (formations), and each hidden way's secret_task(). A smaller frame is one whole_task().
    No float crosses a task but by pickle, which is exact, so the file is the same however the tasks are cut and in whatever order they end.
    The store keeps every task of KEPT_TASKS by its arguments, the files its modules read when imported (IMPORT_READS) and, in the entry,
    the files and code it ran: an unchanged frame's tasks are read back, a changed one's are baked again."""

    def __init__(self, frames, sizes, edges, map_path, split=None, store=None, records=None):
        self.edges, self.map_path = edges, map_path
        self.ready, self.seq, self.waiting = [], 0, 0
        self.store, self.store_keys, self.read_back, self.baked = store, {}, 0, 0
        self.preps, self.storeys, self.secrets, self.wholes, self.plans, self.rooms, self.grown = {}, {}, {}, {}, {}, {}, {}
        self.slowest, self.long = [], []
        for frame in frames:
            if sizes.get(frame, 0) >= (SPLIT_ROOMS if split is None else split):
                self.add((0, -sizes[frame]), ("prep", frame), frame_prep, (frame, edges, map_path, records))
            else:
                self.add((3, -sizes.get(frame, 0)), ("whole", frame), whole_task, (frame, edges, map_path, records))

    def add(self, rank, key, fn, args):
        if self.store is not None and fn in KEPT_TASKS:
            kept = self.store.key(fn.__name__, task_chunks(args))
            result = self.store.load(kept)
            if result is not call_cache.MISS:
                self.read_back += 1
                self.waiting += 1
                self.done(key, result, 0.0)
                return
            self.store_keys[key] = kept
        heapq.heappush(self.ready, (rank, self.seq, key, (fn, args)))
        self.seq += 1
        self.waiting += 1

    def done(self, key, result, seconds, files=(), code=None):
        """A task's result kept (and, a task of the store's that ran, kept there with the `files` it read); the tasks it opens made ready."""
        self.waiting -= 1
        if key in self.store_keys:
            self.baked += 1
            self.store.save(self.store_keys.pop(key), result, files, code)
        self.slowest = sorted(self.slowest + [(seconds, key)], reverse=True)[:8]
        if seconds > LONG_TASK:
            self.long.append((seconds, key))
        kind, frame = key[0], key[1]
        if kind == "whole":
            self.wholes[frame] = result
        elif kind == "prep":
            self.preps[frame] = result
            for storey, spots in result["spots"]:
                n = result["members"][storey]
                cuts = list(range(0, n, PLAN_ROOMS)) or [0]
                self.plans[(frame, storey)] = [None] * len(cuts)
                for i, lo in enumerate(cuts):
                    self.add((1, -min(PLAN_ROOMS, n - lo)), ("plan", frame, storey, i), plan_part, (result["place"], spots, storey, lo, lo + PLAN_ROOMS))
        elif kind == "plan":
            storey = key[2]
            parts = self.plans[(frame, storey)]
            parts[key[3]] = result
            if any(part is None for part in parts):
                return
            prep = self.preps[frame]
            spots = dict(prep["spots"])[storey]
            plans, aprons = joined_plan(prep["place"], spots, storey, parts)
            self.add((2, -len(plans)), ("tiles", frame, storey), tiles_task, (prep["place"], spots, storey, aprons))
            self.add((2, -len(plans) // 2), ("openings", frame, storey), openings_task, (prep["place"], spots, storey, aprons))
            n = prep["members"][storey]
            cuts = list(range(0, n, ROOMS_PART))
            self.rooms[(frame, storey)] = [None] * len(cuts)
            self.add((2, 0), ("grown", frame, storey), grown_task, (prep["place"], spots, storey, plans))
            for i, lo in enumerate(cuts):
                self.add((2, -min(ROOMS_PART, n - lo)), ("rooms", frame, storey, i), rooms_part, (prep["place"], spots, storey, plans, aprons, lo, lo + ROOMS_PART))
            for i in prep["secrets"][storey]:
                self.add((2, 0), ("secret", frame, storey, i), secret_task, (prep["place"], spots, storey, i, aprons))
        elif kind in ("tiles", "openings"):
            self.storeys.setdefault((frame, key[2]), {}).update(result)
        elif kind in ("rooms", "grown"):
            if kind == "grown":
                self.grown[(frame, key[2])] = result
            else:
                self.rooms[(frame, key[2])][key[3]] = result
            parts = self.rooms[(frame, key[2])]
            if (frame, key[2]) in self.grown and all(part is not None for part in parts):
                self.storeys.setdefault((frame, key[2]), {}).update(joined_rooms(parts, self.grown[(frame, key[2])]))
        else:
            self.secrets[(frame, key[2], key[3])] = result

    def run(self, jobs):
        if jobs <= 1:
            while self.ready:
                _rank, _n, key, task = heapq.heappop(self.ready)
                self.done(key, *pickle.loads(pickle.dumps(_call(task), protocol=pickle.HIGHEST_PROTOCOL)))
            return
        import multiprocessing as mp
        from concurrent.futures import FIRST_COMPLETED, ProcessPoolExecutor, wait
        running = {}
        with ProcessPoolExecutor(max_workers=jobs, mp_context=mp.get_context("fork")) as pool:
            while self.waiting:
                while self.ready and len(running) < jobs:
                    _rank, _n, key, task = heapq.heappop(self.ready)
                    running[pool.submit(_call, task)] = key
                done, _ = wait(running, return_when=FIRST_COMPLETED)
                for future in sorted(done, key=lambda f: repr(running[f])):
                    key = running.pop(future)
                    self.done(key, *future.result())

    def frame(self, frame):
        """(prep, {storey: (storey_task, [secret_task in place.secrets' order])}) of a frame, however it was baked."""
        if frame in self.wholes:
            return self.wholes[frame]
        prep = self.preps[frame]
        return prep, {storey: (self.storeys[(frame, storey)], [self.secrets[(frame, storey, i)] for i in prep["secrets"][storey]])
                      for storey, _ in prep["spots"]}


LOOSE_MOST = 0


def run(out, only=None, edges=None, map_path=None, jobs=None, given=None):
    with code_ran.step("cave shell"):
        return _run(out, only, edges, map_path, jobs, given)


def _run(out, only=None, edges=None, map_path=None, jobs=None, given=None):
    edges = edges or "data/world/edges.json.gz"
    table = room_data.sources(edges, map_path or room_data.default_map())[0]
    frames = only if only is not None else wave_frames(table=table)
    sizes = {frame: len((table.get("frames", {}).get(frame) or {}).get("rooms") or ()) for frame in frames}
    count = workers(jobs) if FORK_SAFE else 1
    started = time.perf_counter()
    store = open_store()
    source = (given, out)
    bake = Bake(frames, sizes, edges, map_path, 0 if store is not None else None if count > 1 else float("inf"), store, source)
    bake.run(count)
    header, blob, at = {"tile": packing.TILE, "layers": list(tone.LAYERS), "overlays": list(tone.OVERLAYS), "formations": list(formations.INDEX), "frames": {}}, [], 0
    triangles, tiles, raw_total, largest = 0, 0, 0, 0
    standing = {}
    seated = {}
    widths = {}
    crossings = {}
    loose = {}
    folds = 0

    def put(packed, raw_size):
        nonlocal at
        blob.append(packed)
        at += len(packed)
        return [at - len(packed), len(packed), raw_size]
    for frame in frames:
        prep, done = bake.frame(frame)
        doors = copy.deepcopy(prep["doors"])
        row = dict(prep["info"], storeys={}, halls={}, doors=doors, formations={}, secrets={})
        maps = []
        for storey, _spots in prep["spots"]:
            part, hidden = done[storey]
            row["halls"].update(part["halls"])
            for rows, clears in hidden:
                for key, patch, packed, raw_size in rows:
                    patch["block"] = put(packed, raw_size)
                    row["secrets"][key] = patch
                for key, clear in clears.items():
                    doors[key].setdefault("clear", clear)
            for key, clear in part["clears"].items():
                doors[key].setdefault("clear", clear)
            widths.update(part.get("windows", {}))
            triangles += part["triangles"]
            folds += part.get("folds", 0)
            if part.get("loose"):
                loose.setdefault(frame, []).extend(part["loose"])
            cells = {}
            for cell, packed, raw_size in part["tiles"]:
                cells[cell] = put(packed, raw_size)
                tiles += 1
                raw_total += raw_size
                largest = max(largest, len(packed))
            row["storeys"][str(storey)] = cells
            standing.update(part["standing"])
            maps += part["maps"]
            row["formations"][str(storey)] = {cell: put(packed, raw_size) for cell, packed, raw_size in part["grown"]}
        crossings.update(prep["crossings"])
        seated.update(prep["ways"])
        raw = packing.pack_fields(maps, formations.INDEX)
        row["fields"] = put(packing.compress(raw), len(raw))
        header["frames"][frame] = row
    if sum(len(v) for v in loose.values()) > LOOSE_MOST:
        raise ValueError("cave_shell: the hollow stands open (FIX.796 step 3, mesh.loose_edges()): %d loose edges in %d frames, the most in %s" % (
            sum(len(v) for v in loose.values()), len(loose), "; ".join("%s %d (first at %s)" % (k, len(v), v[0])
                                                                     for k, v in sorted(loose.items(), key=lambda kv: -len(kv[1]))[:5])))
    text = json.dumps(header, separators=(",", ":")).encode()
    path = os.path.join(out, "cave_shell.bin")
    with open(path + ".tmp", "wb") as handle:
        handle.write(packing.MAGIC + struct.pack("<I", len(text)) + text + b"".join(blob))
    os.replace(path + ".tmp", path)
    zones.write(out, standing)
    records = room_data.way_records(edges, source)
    if records is not None:
        from bake.ways import way_records
        way_records.set_shell(records, seated)
        way_records.set_shell_windows(records, widths)
        way_records.set_shell_crossings(records, crossings)
        way_records.write(way_records.path_in(out), records)
    rooms = sum(len(row["rooms"]) for row in header["frames"].values())
    if store is not None:
        store.prune()
    return "cave_shell.bin: %d frames, %d rooms, %d triangles (hollow: 0 holes, %d folded edges), %d tiles, %d KB (header %d KB, unpacked %d KB, largest tile %d KB); %d workers, %.0f s, slowest task %.0f s %s; %s" % (
        len(header["frames"]), rooms, triangles, folds, tiles, os.path.getsize(path) // 1024, len(text) // 1024, raw_total // 1024, largest // 1024,
        count, time.perf_counter() - started, bake.slowest[0][0] if bake.slowest else 0.0, bake.slowest[0][1] if bake.slowest else "",
        "no task store" if store is None else "%d tasks read back from the store, %d baked" % (bake.read_back, bake.baked)) + long_tasks(bake.long)


def long_tasks(rows):
    """The summary's tail: how many tasks took longer than LONG_TASK seconds, and the longest of them."""
    if not rows:
        return ""
    rows = sorted(rows, reverse=True)
    return "; %d tasks over %.0f s: %s" % (len(rows), LONG_TASK, ", ".join("%.0f s %s" % (seconds, " ".join(map(str, key))) for seconds, key in rows[:6]))


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--out", required=True)
    ap.add_argument("--frames", help="a JSON file listing the frames to bake, instead of the waves' (data/cave_shell_waves.json)")
    ap.add_argument("--edges", help="the edge table (default: data/world/edges.json.gz)")
    ap.add_argument("--map", help="the map (default: the bake's)")
    ap.add_argument("--ways", help="the way bake's records the world folder takes in (bake/ways/way_records.py source(); default: data/world's)")
    ap.add_argument("--jobs", type=int, help="the pool's processes (default: BAKE_WORKERS, lowered by free memory; 1: in turn)")
    ap.add_argument("--split-rooms", type=int, help="bake a frame of at least this many rooms a storey and a hidden way at a time "
                                                    "(default SPLIT_ROOMS; 0: every frame, as the tests do)")
    args = ap.parse_args()
    if args.split_rooms is not None:
        SPLIT_ROOMS = args.split_rooms
    print(run(args.out, json.load(open(args.frames)) if args.frames else None, args.edges, args.map, args.jobs, args.ways))
    sys.exit(0)
