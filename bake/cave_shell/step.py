"""The cave shell's bake step: every place of the waves (data/cave_shell_waves.json) into one file, cave_shell.bin, in a bake folder.

    python3 -m bake.cave_shell.step --out=DIR --edges=FILE --ways-from=STORE [--frames=LIST.json] [--map=...]   one step, as the bake makes it
    python3 -m bake.cave_shell.step --out=DIR --edges-piece=STAGE --map=... --zones      release step 7k: step 7's edge table from the store

The file: a tile store (bake/tiles/pack.py write_store()), read by TileStore.
"""
from __future__ import annotations

import argparse
import copy
import heapq
import json
import os
import pickle
import sys
import time

FORK_SAFE = "numpy" not in sys.modules or os.environ.get("OMP_NUM_THREADS") == "1"
os.environ.setdefault("OMP_NUM_THREADS", "1")
os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")

from bake.shared import call_cache, code_ran, fault
from bake.cave_shell import blocks, carved, carved_mesh, carved_volume, formations, isles, laid_floors, mesh, openings, packing, pits, ways, rooms as room_data, secrets, shaft_edge, tone, worked_slabs, worked_walls, worn, zones
from bake.tiles import pack
from bake.cave_shell.field import StoreyField
from bake.cave_shell.frame_rule import shell_takes


WAVES = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "data", "cave_shell_waves.json")
PILOT = os.path.join(os.path.dirname(WAVES), "cave_shell_pilot.json")


UNDER_ROCK = "under_rock"


def wave_frames(path=WAVES, table=None):
    """Every frame of every wave of data/cave_shell_waves.json, in order, once. A wave whose `rule` is UNDER_ROCK also takes every frame of
    `table` (the bake's edge table) the shell takes whole (shell_takes(): all under rock, or all inside a tree's trunk): a cave the found rules make a place of its own after the
    list was written (a one-room cave with two ways out, 20680 under the Pine Forest) is the shell's without a name in the list."""
    with open(path) as handle:
        waves = json.load(handle)["waves"]
    out = []
    for wave in waves:
        out.extend(wave["frames"])
        if wave.get("rule") == UNDER_ROCK and table is not None:
            out.extend(sorted(f for f, v in (table.get("frames") or {}).items() if shell_takes(v)))
    return list(dict.fromkeys(out))


def in_bake(out, map_path, say=print):
    if not os.path.exists(os.path.join(out, "edges.json.gz")):
        return
    import subprocess
    from bake.shared import step_record
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    env = dict(os.environ, OMP_NUM_THREADS="1", OPENBLAS_NUM_THREADS="1")
    done = subprocess.run(step_record.command("bake.cave_shell.step", "--out", out, "--edges", os.path.join(out, "edges.json.gz"), "--zones",
                                              *(["--map", map_path] if map_path else [])), cwd=root, env=env, capture_output=True, text=True)
    if done.returncode != 0:
        raise RuntimeError("cave shell: the step failed (exit %d): %s" % (done.returncode, (done.stderr or done.stdout)[-2000:]))
    for line in done.stdout.strip().splitlines():
        say("  cave shell: " + line.strip())


def zoned(out, store_path, say=print, map_path=None):
    """After the shell: OUT/cave_shell.bin read whole (verify()), then OUT/play_zones.json from the hand layer and the shell's
    play_zones_cave.json (bake/play_zones.py write()), its game twin play_zones.var and the zoned rooms as pieces (play_zones.put())."""
    from bake import play_zones
    from bake.shared import game_rows
    say(verify(out))
    play_zones.put(store_path, play_zones.write(out, say, map_path=map_path))
    game_rows.write(os.path.join(out, play_zones.FILE))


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
    """The mesh parts of one storey whose ways up are seated: the shell's, a void's column left open down, its ways up and down opened
    (ways.opened()), tool-cut walls broken into faces (blocks.cut()), natural rock carved (carved.carve())."""
    return carved.carve(f, plain_parts(f, place, storey))


def plain_parts(f, place, storey):
    return blocks.cut(f, ways.opened(mesh.open_voids(mesh.build(f), f), place, storey))


PLAN_ROOMS = 25
ROOMS_PART = 12
LONG_TASK = 30.0


POOL_STEP = "cave_shell"


def workers(jobs=None):
    """The pool's processes: `jobs`, else BAKE_WORKERS of machine.conf (ctx.machine_workers()), as the bake's one memory rule allows
    (pool_size.workers_for())."""
    from bake.shared import ctx, pool_size
    return pool_size.workers_for(POOL_STEP, want=jobs if jobs else ctx.machine_workers())


def placed(place_bytes, spots):
    """The frame as loaded, its ways as seated at a storey's turn."""
    place = pickle.loads(place_bytes)
    place.way_spots = copy.deepcopy(spots)
    return place


def frame_prep(inputs):
    """The frame loaded and seated, with its supports."""
    frame, pilot = inputs["frame"], inputs["pilot"]
    place = room_data.load_from(inputs)
    stone = tone.stone_of(place.rooms.values())
    rock = pilot.get("rock", {}).get(frame, tone.ICE_ROCK if stone == "ice" else "6a6058")
    for r in place.rooms.values():
        r.tint = tone.tint_of(r, rock)
    loaded = pickle.dumps(place)
    info = {"rock": rock, "rooms": sorted(r.id for r in place.rooms.values() if r.shell),
            "forms": {r.id: r.owner for r in place.rooms.values() if r.shell},
            "surfaces": {r.id: tone.surface_of(r) for r in place.rooms.values() if r.shell}}
    stood = sorted(k for held in place.isles for k in held.isles)
    if stood:
        info["isles"] = stood
    if place.open_faces:
        info["open"] = place.open_faces
    if place.under_open:
        info["under_open"] = place.under_open
    shafts = shaft_edge.lines(place)
    if shafts:
        info["shafts"] = shafts
    seen = room_data.sights(place)
    if seen:
        info["sights"] = seen
    doors = copy.deepcopy(place.doors)
    ways.seat({storey: StoreyField(place, storey) for storey in place.storeys()}, place)
    ways.floor_rises(place)
    spots = [(storey, copy.deepcopy(place.way_spots)) for storey in place.storeys()]
    hidden = {storey: hidden_sets(place, storey) for storey, _ in spots}
    words = {step: word for word, step in room_data.STEP.items()}
    crossings = {(r.id, words[step]): r.way_frame.from_plan(point) for r in place.rooms.values() for step, point in r.crossings.items()}
    return {"frame": frame, "place": loaded, "info": info, "doors": doors, "spots": spots, "ways": ways.seated(place), "secrets": hidden,
            "crossings": crossings, "supports": place.supports,
            "members": {storey: len(place.on(storey)) for storey, _ in spots}}


def hidden_sets(place, storey):
    """The hidden ways of each patch of the storey (secrets.wanted()); the storey's field is made only where a level way's reach may bear on them."""
    place = room_data.seen_from(place, storey)
    both = secrets.hidden_ways(place, storey) and any(place.rooms[row[0]].storey == storey for row in place.secrets)
    return secrets.wanted(place, storey, StoreyField(place, storey) if both else None)


def storey_field(place, storey, brows, aprons=()):
    f = StoreyField(place, storey)
    f.aprons = aprons
    cuts, rock = brows
    mesh.give_brow_cuts(f, cuts)
    if rock is not None:
        carved_volume.give_rock(f, rock)
    return f


def brows_task(place_bytes, spots, storey):
    """(the storey's brow cuts, the points of its plain rock where that is carved): what every later task of the storey would else make again."""
    f = StoreyField(placed(place_bytes, spots), storey)
    cuts = mesh.brow_cuts(f)
    mesh.give_brow_cuts(f, cuts)
    return cuts, carved_volume.rock_points(f) if worn.on(f) else None


def plan_part(place_bytes, spots, storey, cuts, lo, hi):
    f = storey_field(placed(place_bytes, spots), storey, cuts)
    return [(r.id, formations.room_pieces(f, r)) for r in f.members[lo:hi]]


def joined_plan(place_bytes, spots, storey, parts):
    """(plans, aprons) of a storey from its plan_part()s in their rooms' order: what grows in each room, and the floor's build-up round it."""
    plans = {k: pieces for part in parts for k, pieces in part}
    return plans, formations.aprons(StoreyField(placed(place_bytes, spots), storey), plans)


def door_clear(f, room, word, other):
    """The arch of `room`'s rock door `word`: between the two rooms where `other` shares that side on the storey, else at the side alone."""
    o = f.place.rooms.get(other)
    if o is not None and o.storey == room.storey and room_data.shared_side(room, o):
        return mesh.door_clear(f, room, o)
    return mesh.side_clear(f, room, room_data.STEP[word])


def tiles_task(place_bytes, spots, storey, cuts, aprons):
    place = placed(place_bytes, spots)
    f = storey_field(place, storey, cuts, aprons)
    plain = plain_parts(f, place, storey)
    holes, folds = mesh.loose_edges(f, plain)
    parts = carved.carve(f, plain)
    out = {"triangles": sum(len(tri) for _, _, tri in parts.values()), "tiles": []}
    out["leaks"] = carved_mesh.leaks(f, plain, parts) if worn.on(f) else []
    out["blocked"] = carved_mesh.blocked(f, plain, parts) if worn.on(f) else []
    out["loose"] = [[round(float(c), 1) for c in m] for m in holes]
    out["folds"] = len(folds)
    if f.worked:
        out["unfit"] = worked_walls.unfit(f)
    out["parapets"] = openings.lips(isles.of(f), isles.floor_of(f), parts.get("floor"))
    out["pools"] = pits.waters(f, mesh.FLOOR_OVER)
    out["tones"] = {}
    for key, door in place.doors.items():
        room_id, word = key.split(":")
        room = place.rooms[room_id]
        if room.storey == storey:
            clear = door.get("clear") or door_clear(f, room, word, door["other"])
            mean = secrets.door_tone(f, parts, room, word, door["other"], clear)
            if mean:
                out["tones"][key] = mean
    parts = laid_floors.lay(f, parts)
    out["laid"] = sorted(name for name in parts if name in packing.LAID)
    for (tx, tz), batches in sorted(packing.tiles_of(parts).items()):
        raw = packing.pack_tile(batches, lambda v: carved.shaded(f, v), lambda v, floor: tone.layers_at(f, v[:, 0], -v[:, 2], floor))
        out["tiles"].append(("%d,%d" % (tx, tz), pack.compress(raw), len(raw)))
    return out


def openings_task(place_bytes, spots, storey, cuts, aprons):
    f = storey_field(placed(place_bytes, spots), storey, cuts, aprons)
    place = f.place
    out = {"halls": mesh.hearts(f), "clears": {}, "windows": mesh.plain_widths(f, place, storey), "seams": mesh.seam_roofs(f), "slabs": worked_slabs.facts(f)}
    for key, door in place.doors.items():
        room = place.rooms[key.split(":")[0]]
        if room.storey == storey and "clear" not in door:
            out["clears"][key] = door_clear(f, room, key.split(":")[1], door["other"])
    return out


def rooms_part(place_bytes, spots, storey, cuts, plans, aprons, lo, hi):
    f = storey_field(placed(place_bytes, spots), storey, cuts, aprons)
    members = f.members[lo:hi]
    return {"standing": zones.rows_of(f, members), "maps": [(r.id, *carved_volume.room_field(f, r), plans[r.id]) for r in members if not r.wet]}


def grown_task(place_bytes, spots, storey, plans):
    """[(cell, packed, raw size)] of the storey's rooms' formations, a section a tile."""
    members = placed(place_bytes, spots).on(storey)
    sections = packing.pack_formations([(r.id, r.centre[0], -r.centre[1], r.floor, plans[r.id]) for r in members if plans[r.id]], formations.INDEX)
    return [("%d,%d" % (tx, tz), pack.compress(raw), len(raw)) for (tx, tz), raw in sorted(sections.items())]


def joined_rooms(parts, grown):
    """{standing: their play zones, maps: their fields, grown: the formations' sections} of a storey's rooms from its rooms_part()s in their
    rooms' order and its grown_task()."""
    return {"standing": {k: row for part in parts for k, row in part["standing"].items()}, "maps": [m for part in parts for m in part["maps"]],
            "grown": grown}


def secret_task(place_bytes, spots, storey, some, cuts, aprons):
    main = storey_field(placed(place_bytes, spots), storey, cuts, aprons)
    place = main.place
    before = {k for k, door in place.doors.items() if "clear" in door}
    blocked = []
    rows = [(key, patch, pack.compress(raw), len(raw)) for key, patch, raw in secrets.patches(place, storey, aprons, main, which=[some], blocked=blocked)]
    return rows, {k: door["clear"] for k, door in place.doors.items() if "clear" in door and k not in before}, \
        {k: door["tone"] for k, door in place.doors.items() if "tone" in door}, blocked


def _call(task):
    """(the task's result, its seconds, the files it opened for reading: what the task store holds an entry by, call_cache.recorded())."""
    fn, args = task
    started = time.perf_counter()
    result, files, code = call_cache.recorded(lambda: fn(*args))
    return result, time.perf_counter() - started, files, code


def _pooled_call(task):
    """_call() in a pool's worker, with the worker's peak of its own memory (pool_size.worker_peak_mb()) after it."""
    from bake.shared import pool_size
    return _call(task), pool_size.worker_peak_mb()


KEPT_TASKS = (frame_prep, brows_task, plan_part, tiles_task, openings_task, rooms_part, grown_task, secret_task)


def open_store():
    """The cave shell's task store, or None (MUME_BAKE_CALL_CACHE=off)."""
    return call_cache.TaskStore.open("cave-shell")


def task_chunks(args):
    """A task's arguments as the store keys them: bytes as they are (the frame's pickle), the rest pickled."""
    return [arg if isinstance(arg, bytes) else pickle.dumps(arg, protocol=4) for arg in args]


class Bake:
    def __init__(self, frames, sizes, edges, map_path, store=None, records=None):
        self.edges, self.map_path = edges, map_path
        self.ready, self.seq, self.waiting = [], 0, 0
        self.store, self.store_keys, self.read_back, self.baked = store, {}, 0, 0
        self.preps, self.storeys, self.secrets, self.plans, self.rooms, self.grown = {}, {}, {}, {}, {}, {}
        self.cuts = {}
        self.slowest, self.long = [], []
        for frame in frames:
            inputs = room_data.frame_inputs(frame, edges, map_path, PILOT, records)
            self.add((0, -sizes.get(frame, 0)), ("prep", frame), frame_prep, (inputs,))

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
        self.waiting -= 1
        if key in self.store_keys:
            self.baked += 1
            self.store.save(self.store_keys.pop(key), result, files, code)
        self.slowest = sorted(self.slowest + [(seconds, key)], reverse=True)[:8]
        if seconds > LONG_TASK:
            self.long.append((seconds, key))
        kind, frame = key[0], key[1]
        if kind == "prep":
            self.preps[frame] = result
            for storey, spots in result["spots"]:
                self.add((1, -result["members"][storey]), ("brows", frame, storey), brows_task, (result["place"], spots, storey))
        elif kind == "brows":
            storey = key[2]
            self.cuts[(frame, storey)] = result
            prep = self.preps[frame]
            spots = dict(prep["spots"])[storey]
            n = prep["members"][storey]
            starts = list(range(0, n, PLAN_ROOMS)) or [0]
            self.plans[(frame, storey)] = [None] * len(starts)
            for i, lo in enumerate(starts):
                self.add((1, -min(PLAN_ROOMS, n - lo)), ("plan", frame, storey, i), plan_part, (prep["place"], spots, storey, result, lo, lo + PLAN_ROOMS))
        elif kind == "plan":
            storey = key[2]
            parts = self.plans[(frame, storey)]
            parts[key[3]] = result
            if any(part is None for part in parts):
                return
            prep = self.preps[frame]
            spots = dict(prep["spots"])[storey]
            plans, aprons = joined_plan(prep["place"], spots, storey, parts)
            found = self.cuts[(frame, storey)]
            self.add((2, -len(plans)), ("tiles", frame, storey), tiles_task, (prep["place"], spots, storey, found, aprons))
            self.add((2, -len(plans) // 2), ("openings", frame, storey), openings_task, (prep["place"], spots, storey, found, aprons))
            n = prep["members"][storey]
            cuts = list(range(0, n, ROOMS_PART))
            self.rooms[(frame, storey)] = [None] * len(cuts)
            self.add((2, 0), ("grown", frame, storey), grown_task, (prep["place"], spots, storey, plans))
            for i, lo in enumerate(cuts):
                self.add((2, -min(ROOMS_PART, n - lo)), ("rooms", frame, storey, i), rooms_part, (prep["place"], spots, storey, found, plans, aprons, lo, lo + ROOMS_PART))
            for some in prep["secrets"][storey]:
                self.add((2, 0), ("secret", frame, storey, some), secret_task, (prep["place"], spots, storey, some, found, aprons))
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
        from concurrent.futures import FIRST_COMPLETED, wait
        from bake.shared import piece_runner, pool_size
        running = {}
        peak = 0
        with piece_runner.pool(jobs) as pool:
            while self.waiting:
                while self.ready and len(running) < jobs:
                    _rank, _n, key, task = heapq.heappop(self.ready)
                    running[pool.submit(_pooled_call, task)] = key
                done, _ = wait(running, return_when=FIRST_COMPLETED)
                for future in sorted(done, key=lambda f: repr(running[f])):
                    key = running.pop(future)
                    got, mb = future.result()
                    peak = max(peak, mb)
                    self.done(key, *got)
        pool_size.note_peak(POOL_STEP, peak)

    def frame(self, frame):
        """(prep, {storey: (its tasks' results in one, [secret_task in secrets.wanted()'s order])}) of a frame."""
        prep = self.preps[frame]
        return prep, {storey: (self.storeys[(frame, storey)], [self.secrets[(frame, storey, some)] for some in prep["secrets"][storey]])
                      for storey, _ in prep["spots"]}


LOOSE_MOST = 0
LEAKS_MOST = 60


def run(out, only=None, edges=None, map_path=None, jobs=None, ways_store=None, ways_from=None):
    with code_ran.step("cave shell"):
        return _run(out, only, edges, map_path, jobs, ways_store, ways_from)


def _run(out, only=None, edges=None, map_path=None, jobs=None, ways_store=None, ways_from=None):
    if not edges:
        raise ValueError("cave shell: --edges is required")
    table = room_data.sources(edges, map_path or room_data.default_map())[0]
    frames = only if only is not None else wave_frames(table=table)
    sizes = {frame: len((table.get("frames", {}).get(frame) or {}).get("rooms") or ()) for frame in frames}
    started = time.perf_counter()
    store = open_store()
    source = (ways_store or ways_from,)
    bake = Bake(frames, sizes, edges, map_path, store, source)
    from bake.shared import pool_size
    with pool_size.sizing():
        count = workers(jobs) if FORK_SAFE else 1
        promise = pool_size.promised(POOL_STEP, count)
    with promise:
        bake.run(count)
    header, blob, at = {"tile": packing.TILE, "materials": packing.MATERIALS, "layers": list(tone.LAYERS), "overlays": list(tone.OVERLAYS),
                        "layer_bytes": packing.LAYER_BYTES, "formations": list(formations.INDEX), "frames": {}}, [], 0
    triangles, tiles, raw_total, largest = 0, 0, 0, 0
    standing = {}
    seated = {}
    widths = {}
    crossings = {}
    supports = {}
    slabs = {}
    loose, leaks, blocked = {}, [], []
    folds = 0
    unfit = []

    def put(packed, raw_size):
        nonlocal at
        blob.append(packed)
        at += len(packed)
        return [at - len(packed), len(packed), raw_size]
    for frame in frames:
        prep, done = bake.frame(frame)
        doors = copy.deepcopy(prep["doors"])
        row = dict(prep["info"], storeys={}, halls={}, doors=doors, formations={}, secrets={}, seams={})
        supports.update(prep.get("supports") or {})
        maps = []
        for storey, _spots in prep["spots"]:
            part, hidden = done[storey]
            row["halls"].update(part["halls"])
            for rows, clears, tones, stands in hidden:
                blocked += [(frame, storey, at) for at in stands]
                for key, patch, packed, raw_size in rows:
                    patch["block"] = put(packed, raw_size)
                    row["secrets"][key] = patch
                for key, clear in clears.items():
                    doors[key].setdefault("clear", clear)
                for key, mean in tones.items():
                    doors[key].setdefault("tone", mean)
            for key, clear in part["clears"].items():
                doors[key].setdefault("clear", clear)
            for key, mean in part["tones"].items():
                doors[key].setdefault("tone", mean)
            widths.update(part.get("windows", {}))
            slabs.update(part.get("slabs", {}))
            for room, sides in part["seams"].items():
                row["seams"].setdefault(room, {}).update(sides)
            if part.get("parapets"):
                row.setdefault("parapets", {})[str(storey)] = part["parapets"]
            if part.get("pools"):
                row.setdefault("pools", {})[str(storey)] = part["pools"]
            triangles += part["triangles"]
            folds += part.get("folds", 0)
            header["materials"] = packing.materials(header["materials"][len(packing.MATERIALS):] or part.get("laid", ()))
            unfit += part.get("unfit", [])
            if part.get("loose"):
                loose.setdefault(frame, []).extend(part["loose"])
            leaks += [(rays, frame, storey, room) for room, rays in part.get("leaks", ())]
            blocked += [(frame, storey, at) for at in part.get("blocked", ())]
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
        row["fields"] = put(pack.compress(raw), len(raw))
        header["frames"][frame] = row
    hollow_closed(loose)
    unbroken(leaks)
    unblocked(blocked)
    path = os.path.join(out, "cave_shell.bin")
    header_bytes = pack.write_store(path, header, blob)
    zones.write(out, standing)
    if ways_store is not None:
        from bake.ways import shell_pieces
        shell_pieces.step(ways_store, seated, widths, crossings, supports, slabs)
    rooms = sum(len(row["rooms"]) for row in header["frames"].values())
    if store is not None:
        store.prune()
    return "cave_shell.bin: %d frames, %d rooms, %d triangles (hollow: 0 holes, %d folded edges), %d tiles, %d KB (header %d KB, unpacked %d KB, largest tile %d KB); %d workers, %.0f s, slowest task %.0f s %s; %s" % (
        len(header["frames"]), rooms, triangles, folds, tiles, os.path.getsize(path) // 1024, header_bytes // 1024, raw_total // 1024, largest // 1024,
        count, time.perf_counter() - started, bake.slowest[0][0] if bake.slowest else 0.0, bake.slowest[0][1] if bake.slowest else "",
        "no task store" if store is None else "%d tasks read back from the store, %d baked" % (bake.read_back, bake.baked)) + long_tasks(bake.long) + left_out(unfit)


def hollow_closed(loose):
    """`loose` {frame: [edge, ...]}, the hollow's loose edges (mesh.loose_edges()), held to LOOSE_MOST."""
    count = sum(len(v) for v in loose.values())
    if count <= LOOSE_MOST:
        return
    words = "cave_shell: the hollow stands open (FIX.796 step 3, mesh.loose_edges()): %d loose edges in %d frames, the most in %s" % (
        count, len(loose), "; ".join("%s %d (first at %s)" % (k, len(v), v[0]) for k, v in sorted(loose.items(), key=lambda kv: -len(kv[1]))[:5]))
    if not fault.tell(words):
        raise ValueError(words)


def unbroken(leaks):
    """[(rays, frame, storey, room)] of the eyes that see out through carved rock (carved_mesh.leaks()), each held to LEAKS_MOST."""
    found = sorted((row for row in leaks if row[0] > LEAKS_MOST), reverse=True)
    if not found:
        return
    words = "cave_shell: carved rock stands open: %d rooms, the most %s" % (
        len(found), "; ".join("%s storey %s room %s: %d of %d rays" % (frame, storey, room, rays, 6 * carved_mesh.RAYS ** 2) for rays, frame, storey, room in found[:5]))
    if not fault.tell(words):
        raise ValueError(words)


def unblocked(rows):
    """`rows` [(frame, storey, shell point)]: where carved rock stands across a way (carved_mesh.blocked()), held to none."""
    if rows:
        words = "cave_shell: carved rock stands across a way at %d places: %s" % (len(rows), "; ".join("%s storey %s at %s" % row for row in rows[:8]))
        if not fault.tell(words):
            raise ValueError(words)


def left_out(rows):
    """The summary's words on what does not fit the rooms of worked stone (worked_walls.unfit()), "" where all does."""
    if not rows:
        return ""
    sides = {step: side for side, step in room_data.STEP.items()}
    return "; %d things left out of rooms of worked stone: %s" % (len(rows), ", ".join(" ".join(w for w in (str(k), sides.get(tuple(step), ""), what + ":", why) if w)
                                                                                 for k, step, what, why in sorted(rows)))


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
    edges_from = ap.add_mutually_exclusive_group(required=True)
    edges_from.add_argument("--edges", help="the edge table, a finished folder's edges.json.gz")
    edges_from.add_argument("--edges-piece", help="release step 7k: the edge table the world bake of this stage put in the store (world_io.put_files())")
    ap.add_argument("--map", help="the map (default: the bake's)")
    ways_of = ap.add_mutually_exclusive_group()
    ways_of.add_argument("--ways-store", help="the piece store the way records' layers come from and the shell's way pieces go to (bake/ways/shell_pieces.py)")
    ways_of.add_argument("--ways-from", metavar="STORE", help="read the way records' layers from this piece store and write nothing into it "
                                                             "(a preview of what the bake makes)")
    ways_of.add_argument("--no-ways", action="store_true", help="bake without any way record, so not the caves the bake makes (made-up tables, quick tiers)")
    ap.add_argument("--jobs", type=int, help="the pool's processes (default: BAKE_WORKERS, lowered by free memory; 1: in turn)")
    ap.add_argument("--zones", action="store_true", help="release step 7k: the file read back whole, the play zones written with their twin "
                                                       "(zoned()), the way pieces in the bake's store unless --ways-store names another")
    args = ap.parse_args()
    if not (args.ways_store or args.ways_from or args.no_ways or args.zones):
        ap.error("the way records are missing, and without them these are not the caves the bake makes: name the piece store that holds the "
                 "walls stage's records (--ways-from STORE, read only), or ask for none (--no-ways)")
    if args.zones and (args.ways_from or args.no_ways):
        ap.error("--zones is the bake's step: it takes --ways-store or the bake's own store")
    if args.ways_from and not os.path.isfile(args.ways_from):
        ap.error("--ways-from: no piece store at %s" % args.ways_from)
    from bake.shared import paths as store_paths
    from bake.shared import world_io
    edges = world_io.EdgesPiece(args.edges_piece) if args.edges_piece else args.edges
    ways_store = args.ways_store or (store_paths.bake_store() if args.zones else None)
    print(run(args.out, json.load(open(args.frames)) if args.frames else None, edges, args.map, args.jobs, ways_store, args.ways_from))
    if args.zones:
        zoned(args.out, ways_store, map_path=args.map)
    sys.exit(0)
