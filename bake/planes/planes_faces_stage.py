#!/usr/bin/env python3
"""The planes-and-faces stage (TERRAIN-METHOD-2026-10-19, M2-M5 at once): after tools/world_bake.py has written the world, the land is
solved again tile by tile with bake/planes/planes_faces.py -- the rooms' planes (natural rooms tilt, built ones flat, cultivated in between),
the faces between them where the words or the land say so, one membrane solve per tile held at its edge by the land round it, the
rivers carved and filled -- and the world's files are rewritten in place.

    python3 tools/planes_faces_stage.py WORLD_DIR --inputs=SURFACE_DUMP.pkl --map=MAP.xml [--block=X0,X1,Y0,Y1] [--tile=16]
    (world_bake.py --planes-faces=block|all runs it at the end of a bake)

Tiles of TILE x TILE cells (TILE_CELLS), in the colours' order (tiles_of(): no two tiles of one colour near each other), each solved on
the land the tiles of earlier colours near it left (ADR 0322), the rooms they solved held
at the whole map's planes (bake/planes/room_planes.py, planes_faces.GLOBAL_PLANES); a tile is laid by the process that solved it, into grids they all share
(bake/planes/tile_laying.py): its own cells (its land eased over BLEND points into what is round it, never under water that stays) and its water; the
documents are folded once after the last (bake/planes/tile_documents.py); then one pass joins the reaches of neighbouring tiles with steps and lets the bed down
under the water's sheet (water_verdict.sheet_beds()). A tile that fails keeps the land it had and is named in the report.
After the tiles the up/down steps between rooms that touch and the hand's massifs (bake/planes/massifs.py) are laid: a cut face along
the step's side; plateaus at the rooms' planes, parted by cut faces (cuts.bin); then the rooms' strong word cliffs
(bake/planes/word_cliffs.py): the land beyond a side whose words state a cliff or a wall, behind a cut face.
The side facts are measured again after every pass on the land written (side_probes.json, shape_checks.side_facts_final()), and
heights.json carries each one's height and the final land's rise past it (`side_facts`: letter -> [way, height, got]).
Writes WORLD_DIR's height_fine.bin, water.bin, water.json, classes.bin, heights.json, surface.json, cuts.bin, rock.bin,
paint_classes.bin, world.json, massifs.json, steps.json, and planes_faces.json (the report: the tiles, the joins, the massifs).
"""
import argparse
import collections
import functools
import hashlib
import json
import os
import pickle
import signal
import sys
import time
import traceback
import zlib

# One thread for OpenMP before numpy loads it: a forked child's large sort would wait on its parent's OpenMP team (world_bake.py).
os.environ.setdefault("OMP_NUM_THREADS", "1")
from bake.planes import abrupt_face, footprint_levels, settled_ground
from bake.planes.stage_folder import StageFolder, kept_pass
from bake.surface import constraint_pieces, surface_plates
from bake.surface import surface_bake as sb
from bake.water import marsh as marsh_rule
from bake.land import landform_field
from bake.sockets import waterway
from bake.shared import channel
from bake.land import aloft_deck, house_solve
from bake.side_plan import closed_sides, side_hand, side_record  # noqa: E402
from bake import shape_checks  # noqa: E402
from bake.shared import code_ran, mapxml, paths as store_paths
from bake.shared.dirty import die_with_parent
from bake.shared.land_samples import load_fine, sample_inside  # noqa: E402
from bake.shared.world_io import as_folder  # noqa: E402
from bake.shared.common import durations_line, env, is_deck

MISTY_BLOCK = (400, 505, -180, -20)   # the block the user looked at (2026-10-19/20): R1, R2, the High and Lower Pass


# the story's guarantee kinds that are the hand's statements (bake/land/story.py story_enforce()): their rooms keep the story's floors in the planes
HAND_BOUNDS = ("hand_face_line", "hand_drop")


TILE_CELLS = 16


def colours(size, reach):
    """The colours a side of the tiles' grid takes (k): a tile's colour is (row mod k, column mod k), the least k for which two tiles of one
    colour are never near() each other: k - 1 tiles of `size` between them are at least 2 x `reach` cells."""
    return 1 + -(-2 * reach // size)


def near(a, b, reach):
    """Two tiles' cells (x0, x1, y0, y1) within 2 x `reach` cells of each other on both axes: the one's reads can meet the other's writes."""
    gap_x = max(a[0] - b[1], b[0] - a[1]) - 1
    gap_y = max(a[2] - b[3], b[2] - a[3]) - 1
    return gap_x < 2 * reach and gap_y < 2 * reach


def earlier_near(cells, reach):
    """For each tile of `cells` the earlier ones near() it: the only tiles whose work its solve can see."""
    return [[j for j in range(k) if near(cells[j], cells[k], reach)] for k in range(len(cells))]


def colour_of(cells, block, size, k):
    """A tile's colour (0 .. k * k - 1) by its row and column on the block's grid of `size` cells, from the block's north-west corner."""
    row, column = (block[3] - cells[3]) // size, (cells[0] - block[0]) // size
    return (row % k) * k + column % k


def tiles_of(inputs, block, size, reach):
    """The tiles of `size` cells over the block (X0, X1, Y0, Y1), its cells inclusive on every side, from the north-west: [((x0, x1, y0,
    y1) cells, inclusive; the rooms whose middle is in it)], the tiles with a room only. Every cell of the block is in one tile, its east
    column X1 and south row Y0 too (FIX.316 PS-2). Their order is the colours' (colours()): every tile of colour 0, then 1, ..., each colour
    in reading order, so a tile is solved on the land of every earlier colour near it and of none of its own (PERF.76). The order is a
    function of the tiles' places alone."""
    from bake.planes.planes_faces import room_in
    X0, X1, Y0, Y1 = block
    k = colours(size, reach)
    centres = [(s["rect"][0] + s["rect"][2] / 2, s["rect"][1] + s["rect"][3] / 2) for s in inputs["specs"]]
    out = []
    for row, y in enumerate(range(Y1, Y0 - 1, -size)):
        for column, x in enumerate(range(X0, X1 + 1, size)):
            cells = (x, min(x + size - 1, X1), max(y - size + 1, Y0), y)
            n = sum(1 for cx, cy in centres if room_in(cx, cy, cells))
            if n:
                out.append((colour_of(cells, block, size, k), row, column, cells, n))
    return [(cells, n) for _colour, _row, _column, cells, n in sorted(out)]


def whole_block(inputs):
    xs = [s["rect"][0] for s in inputs["specs"]] + [s["rect"][0] + s["rect"][2] for s in inputs["specs"]]
    ys = [s["rect"][1] for s in inputs["specs"]] + [s["rect"][1] + s["rect"][3] for s in inputs["specs"]]
    return int(min(xs)) - 1, int(max(xs)) + 1, int(min(ys)) - 1, int(max(ys)) + 1


TILES_STEP = "planes_tiles"
WINDOWS_STEP = "planes_windows"
PEAK_FILE = "window-%03d.mb"
STARTED_FILE = "window-%03d.started"
ENDED_FILE = "windows.ended"
WINDOW_ERRORS = "windows.error"


def bake_jobs():
    """(tiles, windows): the processes that solve the tiles and those that make their windows ahead (WindowsAhead), at once. The bake's one memory rule
    (pool_size.workers_for()) says how many fit together, each charged as a tile; a third of them make windows, about their share of the
    work, and none where fewer than three fit. BAKE_PIECE_WORKERS=N gives N tiles and N - 1 windows."""
    from bake.shared import pool_size
    if os.environ.get(pool_size.ENV, "").isdigit():
        tiles = pool_size.workers_for(TILES_STEP)
        return tiles, tiles - 1
    most = pool_size.jobs()
    fit = pool_size.workers_for(TILES_STEP, want=2 * most - 1)
    windows = min(most - 1, fit // 3)
    return min(most, fit - windows), windows


def tiles_side_by_side(tiles, jobs, ready, work, take, reach):
    """The tiles as the loop one after another makes them, in up to `jobs` processes (FEAT.107). A tile reads and writes the land only within `reach`
    cells of its own, so it depends only on the tiles before it that come within 2 * reach of it: its neighbours (near()). In the colours' order
    (tiles_of()) those are of earlier colours: the tiles of one colour run at once, and a tile's turn comes as soon as its earlier neighbours are done.
    Then ready(k), in this process: True, the tile is done here (its kept block pasted), and no process is started for it. Else work(k) runs in a
    process forked from this one, the state as it stands, nothing pickled in; it writes its land into the shared grids itself, and take(k, outcome, the
    time it started, its seconds) gets what it returns, here, as it comes. A process that ends without a result stops the stage: the grids may hold
    half of its land. The processes end with this one, however it ends. Returns the clock: the processes' seconds together, this process's own and its
    waiting ones, the most processes at once, the most private memory one took (MB)."""
    import multiprocessing
    from multiprocessing.connection import wait
    before = earlier_near([cells for cells, _n in tiles], reach)
    fork, parent = multiprocessing.get_context("fork"), os.getpid()

    def child(k, conn):
        die_with_parent(signal.SIGKILL, parent)
        began = time.time()
        outcome = work(k)
        from bake.shared import pool_size
        code_ran.settle()
        conn.send((outcome, time.time() - began, pool_size.worker_peak_mb()))
        conn.close()

    done, waiting, running = set(), list(range(len(tiles))), {}
    clock = {"work": 0.0, "here": 0.0, "wait": 0.0, "most": 0, "peak_mb": 0}
    asked = set()
    try:
        while len(done) < len(tiles):
            began = time.time()
            for k in list(waiting):
                if not all(j in done for j in before[k]):
                    continue
                if k not in asked:
                    asked.add(k)
                    if ready(k):
                        done.add(k)
                        waiting.remove(k)
                        continue
                if len(running) >= jobs:
                    continue
                receive, send = fork.Pipe(duplex=False)
                sys.stdout.flush()
                sys.stderr.flush()
                process = fork.Process(target=child, args=(k, send), daemon=True)
                process.start()
                send.close()
                waiting.remove(k)
                running[receive] = (k, process, time.time())
                clock["most"] = max(clock["most"], len(running))
            clock["here"] += time.time() - began
            if not running:
                continue
            began = time.time()
            arrived = wait(list(running))
            clock["wait"] += time.time() - began
            began = time.time()
            for receive in arrived:
                k, process, started = running.pop(receive)
                try:
                    outcome, seconds, peak = receive.recv()
                except EOFError:
                    process.join()
                    raise RuntimeError("tile %d: its process ended without a result (exit %s)" % (k, process.exitcode)) from None
                finally:
                    receive.close()
                process.join()
                clock["work"] += seconds
                clock["peak_mb"] = max(clock["peak_mb"], peak)
                take(k, outcome, started, seconds)
                done.add(k)
            clock["here"] += time.time() - began
    finally:
        for receive, (_k, process, _t) in running.items():
            process.kill()
            process.join()
            receive.close()
    return clock


class TilesRun:
    """One run of the tiles on their land: `ground` the land (tile_laying.Land), `kept` what the store keeps of them (planes_keep.NoKeep or PieceKeep),
    solve(k) a tile's (report, result, run timings). After run(): `failures` {tile: (the error, its trace)}, `clocks` {tile: (its process's seconds, its
    timings)} of the tiles solved or laid here."""

    def __init__(self, tiles, ground, kept, solve, say):
        self.tiles, self.ground, self.kept, self.solve, self.say = tiles, ground, kept, solve, say
        self.seen, self.standing, self.failures, self.clocks, self.began = {}, set(), {}, {}, time.time()

    def _progress(self):
        count = len(self.ground.laid) + len(self.failures)
        if count % 10 == 0 or count == len(self.tiles):
            self.say("  %d of %d tiles (%.0fs)" % (count, len(self.tiles), time.time() - self.began))

    def ready(self, k):
        """In the stage's process, once tile k's earlier neighbours are done: whether its kept block stands, which is then pasted."""
        self.seen[k] = self.ground.seen(k)
        if not self.kept.stands(k, self.seen[k]):
            return False
        self.standing.add(k)
        block = self.kept.block(k)
        if block is None or block["key"] != self.ground.key(k, self.kept.results[k]):
            return False
        self.ground.paste(k, block)
        self.ground.take(k, block)
        self.kept.pasted(k, self.seen[k])
        self._progress()
        return True

    def work(self, k):
        """Tile k solved, unless its kept result stands, and laid on the land as it stands: ("laid", its run timings, its result's bytes or None where
        the kept one stands, its block's bytes), or ("failed", the error, its trace) with nothing of it in the grids. The grids are written last. A read no key names is no failed tile: it stops the stage."""
        from bake.planes.planes_keep import TileReadError, block_bytes, outcome_bytes
        try:
            if k in self.standing:
                result, (_rep, res), timing = self.kept.results[k], self.kept.outcome(k), {}
            else:
                rep, res, timing = self.solve(k)
                result = outcome_bytes(rep, res)
            began = time.time()
            block = self.ground.lay(k, res, self.ground.key(k, result))
            self.ground.check(k, block)
            timing["lay"] = time.time() - began
            began = time.time()
            made = None if k in self.standing else result, block_bytes(block)
            timing["keep"] = time.time() - began
        except TileReadError:
            raise
        except Exception as e:
            return "failed", repr(e), traceback.format_exc()[-1500:]
        self.ground.paste(k, block)
        return "laid", timing, *made

    def take(self, k, outcome, started, seconds):
        """What tile k's process made, taken into the stage; the time from its start to here is logged."""
        from bake.planes.planes_keep import block_of
        if outcome[0] == "failed":
            self.failures[k] = outcome[1:]
            self.ground.fail(k)
            self.kept.failed(k)
            self.say("  tile T%03d %s failed: %s" % (k, self.tiles[k][0], outcome[1][:200]))
        else:
            waited = max(0.0, time.time() - started - seconds)
            self.kept.take(k, self.seen[k], *outcome[2:])
            self.ground.take(k, block_of(outcome[3]))
            self.clocks[k] = seconds, outcome[1]
            self.say("planes and faces:" + durations_line("tile T%03d" % k, {
                "process": seconds, "wait": waited, **{"step " + name: spent for name, spent in outcome[1].items()}}, time.time() - started))
        self._progress()

    def run(self, jobs):
        """Every tile, in up to `jobs` processes (one: in this one). Returns tiles_side_by_side()'s clock (one: nothing)."""
        from bake.planes.planes_faces import READ_CELLS
        if jobs > 1:
            return tiles_side_by_side(self.tiles, jobs, self.ready, self.work, self.take, READ_CELLS)
        for k in range(len(self.tiles)):
            started = time.time()
            if not self.ready(k):
                outcome = self.work(k)
                self.take(k, outcome, started, time.time() - started)
        return None


def build_window(inputs, cells, whole, pieces=None):
    """The surface's context (the one fork context) of today's bake for a tile's window, which the stage hands to planes_region.run();
    `whole` the whole map's parts (surface_bake.whole_map_of(), made once before the tiles fork)."""
    from bake.planes import planes_faces as pf
    from bake.planes.planes_keep import seen_whole
    local = pf.sub_inputs(inputs, cells, pf.MARGIN + pf.SUB_EXTRA)
    return sb.build_constraints(local, 1, lambda m: None, pieces=pieces, whole=seen_whole(whole, cells), planes_only=True)


def parse_ahead():
    """The code record closed once here, before the forks: every tile's and window's process inherits the parsed modules, so its own
    code_ran.settle() parses only the files it ran beyond them (0.2 s a tile instead of 1.1 s, FIX.1180)."""
    code_ran.code()


class WindowsAhead:
    """Each tile's window constraints (build_window(): sub_inputs() and surface_bake.build_constraints() over the tile's
    window) made ahead, side by side, while the tiles run (FEAT.107): they read only the bake's surface inputs and the tile's cells,
    never the land the tiles before wrote, yet each took about a second of the tiles' chain. A launcher forked here forks one process a
    tile, `jobs` at a time, each from the fork context (surface_bake.ctx.fork_context()) as it stands here (the tiles do not change it), which builds the
    tile's window and keeps the context less the whole map's parts (surface_bake.window_state(): every process holds `whole` by the fork)
    as a pickle in `folder`; take(k), in tile k's process, puts it back into that context as build_window() would have left it, or
    returns False when it is not ready yet (the tile builds it itself). `skip`: the tiles replayed, no window needed. The launcher is a
    plain forked process, no pool, whose threads the tiles' own forks would copy mid-lock."""

    def __init__(self, inputs, tiles, jobs, folder, whole, skip=(), pieces=None):
        import multiprocessing
        self.inputs, self.tiles, self.folder, self.whole = inputs, tiles, folder, whole
        args = (jobs, inputs, tiles, folder, whole, set(skip), os.getpid(), pieces)
        sys.stdout.flush()
        sys.stderr.flush()
        self.launcher = multiprocessing.get_context("fork").Process(target=_windows_ahead, args=args, daemon=True)
        self.launcher.start()

    def take(self, k):
        path = os.path.join(self.folder, "window-%03d.pkl" % k)
        from bake.planes.planes_keep import seen_whole
        if not os.path.exists(path):
            _mark(self.folder, STARTED_FILE % k)
            return False
        with open(path, "rb") as handle:
            kept = pickle.load(handle)
        C = sb.ctx.fork_context()
        sb.install_window(C, kept, seen_whole(self.whole, self.tiles[k][0]))
        return C

    def close(self, wait):
        """The launcher's end: after the tiles it starts no window more and is waited for, when the tiles failed it is killed. Returns the
        most private memory one of its processes took (MB; 0: none was made)."""
        try:
            if not wait:
                return 0
            _mark(self.folder, ENDED_FILE)
            self.launcher.join()
        finally:
            if self.launcher.is_alive():
                self.launcher.kill()
                self.launcher.join()
        if self.launcher.exitcode:
            reason = "window launcher exit %d" % self.launcher.exitcode
            try:
                with open(os.path.join(self.folder, WINDOW_ERRORS), encoding="utf-8") as handle:
                    reason += "\n" + handle.read()
            except FileNotFoundError:
                pass
            raise RuntimeError(reason)
        peaks = [0]
        for k in range(len(self.tiles)):
            path = os.path.join(self.folder, PEAK_FILE % k)
            if os.path.exists(path):
                with open(path, encoding="ascii") as handle:
                    peaks.append(int(handle.read() or 0))
        return max(peaks)


def _mark(folder, name):
    with open(os.path.join(folder, name), "w", encoding="ascii"):
        pass


def _window_failure(folder, context):
    detail = "%s\n%s" % (context, traceback.format_exc())
    try:
        with open(os.path.join(folder, WINDOW_ERRORS), "a", encoding="utf-8") as handle:
            handle.write(detail)
    except OSError:
        print(detail, file=sys.stderr, flush=True)


def _make_window(k, inputs, cells, folder, whole, pieces):
    from bake.shared import pool_size
    context = build_window(inputs, cells, whole, pieces)
    path = os.path.join(folder, "window-%03d.pkl" % k)
    with open(path + ".part", "wb") as handle:
        pickle.dump(sb.window_state(context), handle, protocol=pickle.HIGHEST_PROTOCOL)
    try:
        code_ran.settle()
    except OSError:
        print("window %d left to the tile because its code could not be recorded" % k, file=sys.stderr)
        traceback.print_exc()
        sys.stderr.flush()
        os.remove(path + ".part")
        return
    os.replace(path + ".part", path)
    with open(os.path.join(folder, PEAK_FILE % k), "w", encoding="ascii") as handle:
        handle.write("%d" % pool_size.worker_peak_mb())


def _windows_ahead(jobs, inputs, tiles, folder, whole, skip, parent, pieces):
    from bake.shared import pool_size
    alive = {}

    def reap():
        pid, status = os.wait()
        k = alive.pop(pid)
        code = os.waitstatus_to_exitcode(status)
        if code:
            raise RuntimeError("window %d worker %d exit %d" % (k, pid, code))

    try:
        die_with_parent(signal.SIGKILL, parent)
        launcher = os.getpid()
        pool_size.note_swapped()
        for k in range(len(tiles)):
            if k in skip:
                continue
            if len(alive) >= jobs:
                reap()
            if os.path.exists(os.path.join(folder, ENDED_FILE)):
                break
            if os.path.exists(os.path.join(folder, STARTED_FILE % k)):
                continue
            pid = os.fork()
            if pid == 0:
                code = 1
                try:
                    die_with_parent(signal.SIGKILL, launcher)
                    _make_window(k, inputs, tiles[k][0], folder, whole, pieces)
                    code = 0
                except BaseException:
                    _window_failure(folder, "window %d worker %d" % (k, os.getpid()))
                finally:
                    os._exit(code)
            alive[pid] = k
        while alive:
            reap()
    except BaseException:
        _window_failure(folder, "window launcher")
        for pid in alive:
            os.kill(pid, signal.SIGKILL)
            os.waitpid(pid, 0)
        raise SystemExit(1) from None


def write_sea_mask(world, cspec):
    """The sea's mask (bake/land/sea.py, FEAT.54) of `world`'s classes.bin as it is now: sea_mask.bin and sea_mask.json. Returns its
    sea texels. `world`: its path or a WorldFolder."""
    from bake.land import sea as sea_mask
    world = as_folder(world)
    packed = world.read_bytes(cspec["file"])
    mask = sea_mask.sea_mask(zlib.decompress(packed), int(cspec["width"]), int(cspec["height"]))
    world.write_bytes("sea_mask.bin", zlib.compress(bytes(mask), 9))
    sm = world.load("sea_mask.json") if world.exists("sea_mask.json") else {"file": "sea_mask.bin"}
    sm.update({"tool": "bake/land/sea.py", "width": int(cspec["width"]), "height": int(cspec["height"]), "classes_sha256": hashlib.sha256(packed).hexdigest(),
               "sea_texels": sum(1 for b in mask if b)})
    world.dump("sea_mask.json", sm, end="\n", indent=1)
    return sm["sea_texels"]


JOIN_ARGS_FILE = "join_args.pkl"
JOIN_RUN_ARGS = ("store",)


def join_args(waded, descs, rooms_seen, reaches_before, door_list, inputs, falls, map_path, held_faces, people, keep=None, levels=None, spaces=None):
    return {"waded": waded, "descs": descs, "rooms_seen": rooms_seen, "reaches_before": reaches_before, "door_list": door_list,
            "inputs": inputs, "falls": falls, "map_path": map_path, "held_faces": held_faces, "people": people, "levels": levels, "spaces": spaces,
            "store": (keep or {}).get("store")}


def join_case_folder():
    """The folder MUME_BAKE_JOIN_CASE names for this run's join case (None: no case asked), made here at the stage's start. A folder that
    stands is refused: a case is one run's files, never a mix of two. os.mkdir() alone, for a look at a folder outside the step's own is a read
    the step's record refuses (bake/step_folders.py)."""
    case = env("MUME_BAKE_JOIN_CASE")
    if not case:
        return None
    try:
        os.mkdir(case)
    except FileExistsError:
        raise ValueError("MUME_BAKE_JOIN_CASE: %s stands already; name a new folder" % case) from None
    return case


def write_join_case(case, folder, args):
    """A join case in the folder `case` (the input of a join run outside a bake): the held world folder `folder` as the join is about to
    find it, every file copied, and JOIN_ARGS_FILE, `args` (join_args()) without JOIN_RUN_ARGS. The held files are written to the disk
    first (folder.flush()); the join then goes on in the same folder. Returns the names of the files written."""
    import shutil
    folder.flush()
    names = sorted(name for name in os.listdir(folder.folder) if os.path.isfile(folder.path(name)))
    if JOIN_ARGS_FILE in names:
        raise ValueError("%s holds a %s of its own" % (folder.folder, JOIN_ARGS_FILE))
    for name in names:
        shutil.copyfile(folder.path(name), os.path.join(case, name))
    with open(os.path.join(case, JOIN_ARGS_FILE), "wb") as handle:
        pickle.dump({name: value for name, value in args.items() if name not in JOIN_RUN_ARGS}, handle)
    return names + [JOIN_ARGS_FILE]


def run(world, inputs_path, map_path, block=MISTY_BLOCK, size=TILE_CELLS, say=print, readings=None, statements=None, keep=None, footprints=None, paired=None, constraints=None):
    """The stage (run_in() below) with its scratch folder, in store_paths.scratch(), removed when it ends."""
    import shutil
    store_paths.sweep_dead_scratch("planes_faces_", say=say); scratch = store_paths.scratch_dir("planes_faces_", owned=True)  # FIX.343
    try:
        return run_in(world, inputs_path, map_path, block, size, say, readings, scratch, statements, keep, footprints, paired, constraints)
    finally:
        shutil.rmtree(scratch, ignore_errors=True)


def hold_decks(pc, fixed, exits):
    """What the decks up trees were raised over (bake/land/aloft_deck.py): the land of their cells, plain land no neighbour's side reaches into and
    the solve keeps as it is given, and the floors of the rooms at their ladders' feet, which the plane solve has no row for."""
    pc.deck_cells.update(aloft_deck.deck_cells(fixed))
    pc.vacated_cells.update(pc.deck_cells)
    pc.hold.update(aloft_deck.ladder_feet(fixed, exits))


def hold_settled(pc, inputs):
    """The settlements' own cells (settled_ground.cells()), plain land no neighbour's side reaches into, as the decks' (hold_decks())."""
    pc.settled_cells.update(settled_ground.cells(inputs.get("entrances"), inputs["specs"]))
    pc.vacated_cells.update(pc.settled_cells)


def run_in(world, inputs_path, map_path, block, size, say, readings, scratch, statements=None, keep=None, footprints=None, paired=None, constraints=None):
    """The stage over `block` (cells x0, x1, y0, y1; None: every room's cell) of the world folder `world`, in place. `readings`: the
    reading facts whose orders the rooms' planes hold (the store's; None: none). `statements`: the hand's height
    statements (None: the shipped layer, bake.shared.hand_layer_files.path_of("heights")). The front
    stairs from the layout step's pieces (stair_pieces.stored_ids()), the people from the people step's (people_pieces.stored_ids()).
    `paired`: land_features.paired_rooms() of the surface stage's constraints (None: the constraints are built here for them).
    `constraints`: constraint_pieces.handed() of the same ones, for the room planes (None: built here)."""
    from bake.inputs import hand_layers
    from bake.shared import hand_layer_files
    statements = statements or hand_layer_files.path_of("heights")
    join_case = join_case_folder()
    os.environ["PYTHONHASHSEED"] = "0"
    from bake.shared.common import CpuLaps
    started = lapped = time.time()
    parts = {}
    cpu = CpuLaps()

    def lap(name):
        nonlocal lapped
        now = time.time()
        parts[name] = round(now - lapped, 1)
        cpu.lap(name)
        lapped = now
    from bake.planes import planes_faces as pf, planes_region, rim_level, tile_laying
    from bake.planes.planes_context import PlanesContext
    pc = PlanesContext(world, map_path)
    # the sea the tiles and the word cliffs keep off (planes_faces.load_sea()): this bake's own, from the classes it wrote, never a
    # mask an earlier bake left in `world` (FIX.260: a trial's new folder had none, and the tiles drew a river across the Gulf of Lhun)
    say("planes and faces: the sea before the tiles: %d texels" % write_sea_mask(world, json.load(open(os.path.join(world, "world.json")))["classes"]))
    pc.sea = pf.load_sea(world)
    pc.aprons = pf.load_aprons(world)
    from bake.ways import way_records
    from bake.layout_rooms import stair_pieces
    stored = stair_pieces.stored_ids(store_paths.bake_store())
    pc.front_stairs = way_records.front_stair_boxes(world, stored)
    pc.front_stairs_at_face = way_records.front_stair_boxes(world, stored, at_face=True)
    say("planes and faces: the front stairs of %d rooms, the layout step's pieces: their plates are made where they stand" % len(pc.front_stairs))
    for row in hand_layers.statements(statements):
        pc.hold.update(str(r) for r in row.get("rooms", []))
    # ... and every room the bake's statement rows name (heights.json: a lake's rooms, its neighbours and its shore, which its level is
    # held against; a waterfall's top and foot, `falls`, FEAT.137 P3: the drop the water stage kept, no bank stepping its top down)
    hdoc = json.load(open(os.path.join(world, "heights.json")))
    for row in (hdoc.get("statements") or []) + (hdoc.get("hand_floors") or []) + (hdoc.get("falls") or []):     # hand_floors: the lakes and the `at` floors
        for field in ("rooms", "neighbours", "shore"):
            pc.hold.update(str(r) for r in row.get(field) or [])
    # ... and the two rooms of every hand bound the story stood (heights.json story.guarantees of HAND_BOUNDS: a hand face line, FIX.798 call
    # C, is a height statement across its side): the plane solve has no row for them and let them back toward each other (bake1204: 5567
    # over 5555 6.25 at the write stage, 4.12 after the planes; 112028 over 112027 6.00 -> 4.45)
    for kind, upper, lower, _need in (hdoc.get("story") or {}).get("guarantees") or ():
        if kind in HAND_BOUNDS:
            pc.hold.update((str(upper), str(lower)))
    # ... and the room a gem's raised door opens onto: its bed was laid from that floor (socket_fit.threshold_rooms()), a plane re-solved there
    # slid it toward the bed and off the threshold (gem.goblin-town, s1122n: 8345 from 49.81 to 48.95, the bed's level 48.5)
    from bake.sockets import socket_fit
    pc.hold.update(socket_fit.threshold_rooms((json.load(open(os.path.join(world, "surface.json"))).get("sockets") or {}).get("list") or ()))
    # FIX.442: the cells the rooms of the local spaces left (heights.json `vacated`, world_bake.py's), held as plain land
    pc.vacated_cells.update((int(c[0]), int(c[1])) for c in hdoc.get("vacated") or [])
    hold_decks(pc, hdoc.get("fixed") or {}, aloft_deck.exits_of(mapxml.rooms_of(map_path)))
    # the hand's edges of word-rocks (land_hand.json `rock_edges`: 101929's south sheer, north climbable)
    pc.rock_edges.update(pf.load_rock_edges(hand_layer_files.path_of("land")))
    from bake.inputs.hand_readers import read_ground_patches, read_land_extras
    from bake.planes import laid_ground
    pc.level_floor.update(read_land_extras()["level_floor"])
    pc.bed_half.update(read_land_extras()["bed_half"])
    pc.laid_ground.update(laid_ground.by_cell(read_ground_patches()))
    # the walls and drops the rooms' words state on a side (tools/side_facts.py): PF_SIDE_FACTS=off leaves them out
    if env("PF_SIDE_FACTS", "on") != "off":
        from bake.side_plan import side_facts
        facts, counts = side_facts.facts_for_map(map_path, statements=statements)
        pc.side_facts.update(facts)
        say("planes and faces: side facts on %d sides of %d rooms" % (counts["sides with a fact"], counts["rooms with a fact"]))
    # the side kinds (tools/side_kinds.py stage(), BAKE.12): on the land this bake wrote, the sea mask just made among it; the face kinds
    # and the rock barrier masses below read the table from `world`, not a committed one
    from bake.planes import side_kinds
    side_kinds.stage(world, map_path, say=lambda text: say("planes and faces: " + text))
    lap("sea, holds, side facts, side kinds")
    # the feature catalogue's land features (tools/land_features.py): PF_LAND_FEATURES (default on; =off leaves them out) adds its walls on the sides side_facts.py has
    # no fact on (hook A) and its trenches, ledges and corners as each tile's soft targets (hook B)
    from bake.shared.common import Clock
    feat = Clock()          # the laps of "land features" and "inputs, features fitted" (FEAT.223 J0), one line after load_descs
    pc.footprint_cells.update(footprints or ())         # world_bake.py's: the spaces' footprints, held at their laid level
    lf_report = None
    if env("PF_LAND_FEATURES", "on") != "off":
        from bake.planes import land_features
        lf = land_features.catalogue(map_path, pc.side_facts, canyons=landform_field.canyon_rooms(landform_field.load(world)))
        lf_report = lf["report"]
    lap("land features")
    feat.lap("catalogue")
    inputs = pickle.load(open(inputs_path, "rb"))
    sb.setup_context(sb.ctx.fork_context(), inputs)
    hold_settled(pc, inputs)
    feat.lap("inputs pickle")
    # the rooms of open water the game wades (MapTerrain.waded() through bake_facts.gd): their bed carved at wading depth, listed in water.json
    pc.waded.update(str(i) for i in inputs.get("waded") or [])
    if lf_report is not None:
        if paired is None:
            paired = land_features.stage_rooms(pf, inputs)
        feat.lap("stage_rooms")
        land_features.fit_to_bake(lf, *paired)
        feat.lap("fit_to_bake")
        land_features.merge_walls(pc.side_facts, lf["walls"])
        pc.land_shapes.update(lf["shapes"])
        feat.lap("merge_walls")
        say("planes and faces: land features: walls on %d sides, shapes %s, %d candidates of unread rooms, fitted %s" % (
            lf_report["walls_kept"], lf_report["shapes_kept"], lf_report["candidates_used"], lf_report["fit_to_bake"]))
    # the rock barrier masses (FEAT.91 package 10): a closed rock side of the hills or the mountains with no room across, the weakest
    # fact, after the words and the catalogue's walls; PF_TERRAIN_MASS=off leaves them out
    if env("PF_SIDE_FACTS", "on") != "off" and env("PF_TERRAIN_MASS", "on") != "off":
        from bake.side_plan import side_facts
        masses, mass_counts = side_facts.terrain_facts(map_path, pc.side_facts, os.path.join(world, side_kinds.TABLE_NAME))
        side_facts.merge_terrain(pc.side_facts, masses)
        say("planes and faces: rock barrier masses on %d sides (%s)" % (mass_counts["terrain mass sides"], ", ".join(
            "%s %d" % (k[len("terrain mass "):], v) for k, v in sorted(mass_counts.items()) if k.startswith("terrain mass ") and k != "terrain mass sides")))
    feat.lap("terrain_facts")
    descs = pf.load_descs(pc.mapxml)
    feat.lap("load_descs")
    say("planes and faces:" + feat.line("land features and inputs (catalogue to load_descs)"))
    lap("inputs, features fitted")
    # the rooms' planes for the whole map at once, before any land (bake/planes/room_planes.py, the one plane solver, BAKE.11): the tiles
    # hold every room at its plane, so the floors depend neither on the land the old solver left (the bake's mode) nor on the tiles' order
    from bake.planes import room_planes
    land = landform_field.load(world)
    hill_faces = landform_field.face_pairs(land)     # FEAT.226: held at the side by the planes, drawn as rock cliffs
    canyon_walls = landform_field.canyon_pairs(land)     # FEAT.227 R2: the canyons' walls, the same (rim, member, depth)
    pc.hill_exclusions.update({frozenset((i, j)): why for i, j, why in landform_field.hill_boundaries(land) if why})
    pc.hand_slopes.update(side_hand.slopes(side_hand.hand_sides(hand_layer_files.OVERLAYS)))
    pc.rim_sides.update(side_hand.rim_sides(hand_layer_files.OVERLAYS, map_path))
    pc.abrupt_faces.update(abrupt_face.hill_faces(land, pc.hand_slopes))
    pc.abrupt_faces.update(abrupt_face.canyon_faces(land.canyons, canyon_walls))      # (inside a member's cell too: its walls stand there)
    pc.canyons[:] = land.canyons
    pc.crests[:], pc.saddles[:] = land.crests, land.saddles       # FEAT.227 Ridges B: the crests before the canyons (crest_planes.py)
    wdoc_today = pf.world_json(world, "water.json")
    water_today = {str(rid): float(wdoc_today["reaches"][k - 1]["level"]) for rid, k in wdoc_today["rooms"].items()}
    from bake.planes import join_pieces
    solved = {}
    pc.global_planes.update(join_pieces.solved_planes(room_planes.solve, solved, keep, inputs, descs, pc.hold,
                                                      pc.side_facts, say, water_levels=water_today,
                                                      orders=room_planes.story_orders(map_path, readings),
                                                      hill_faces=hill_faces, canyon_walls=canyon_walls,
                                                      bounds=(hdoc.get("story") or {}).get("guarantees") or (),
                                                      level_floor=pc.level_floor, constraints=constraint_pieces.taken(constraints, say)))
    planes_rep = solved["report"]
    lap("room planes")
    surface_now = json.load(open(os.path.join(world, "surface.json")))      # a `level: "way"` pad takes its way's solved floor (socket_fit.pads_follow_ways())
    followed = socket_fit.pads_follow_ways(inputs.get("sockets") or [], (surface_now.get("sockets") or {}).get("list") or [],
                                           surface_now["plates"], pc.global_planes)
    pc.waterways[:] = waterway.settle(inputs.get("sockets") or [], (surface_now.get("sockets") or {}).get("list") or [], water_today)
    if followed or pc.waterways:
        with open(os.path.join(world, "surface.json"), "w", encoding="utf-8") as handle:
            handle.write(json.dumps(surface_now, separators=(",", ":")) + "\n")
        kept_inputs = pickle.load(open(inputs_path, "rb"))          # (the later stages lay the beds again from this file)
        socket_fit.pads_follow_ways(kept_inputs.get("sockets") or [], (surface_now.get("sockets") or {}).get("list") or [], {}, pc.global_planes)
        waterway.settle(kept_inputs.get("sockets") or [], (surface_now.get("sockets") or {}).get("list") or [], water_today)
        with open(inputs_path, "wb") as handle:
            pickle.dump(kept_inputs, handle, protocol=4)
        say("planes and faces: pads at their ways' floors: %s" % ", ".join("%s %.2f" % kv for kv in sorted(followed.items())))
    lap("pads at their ways, inputs written again")
    # the hand's massifs (bake/planes/massifs.py, FEAT.71; data/overlays/massifs.json, PF_MASSIFS=off leaves them out): the tiles keep what
    # each massif's window needs, and after them its land is laid as plateaus parted by cut faces
    from bake.planes import massifs
    massif_states = massifs.prepare(massifs.load(), inputs, inputs["box"])
    if massif_states:
        say("planes and faces: massifs %s" % ", ".join("%s (%s, %d rooms)" % (m.entry["id"], m.entry["style"], len(m.rooms)) for m in massif_states))
    # the up/down steps between rooms that touch (FEAT.74, PF_STEPS=off leaves them out): a cut face along their side, laid after the
    # tiles like the massifs (and under them)
    step_states, steps_prep = [], None
    if env("PF_STEPS", "on") != "off":
        in_massifs = {r for m in massif_states for r in m.rooms}
        step_states, steps_prep = massifs.prepare_steps(solved["steps"], solved["rooms"], solved["klass"],
                                                        pc.global_planes, inputs["box"], in_massifs)
        say("planes and faces: up/down steps %s" % json.dumps(steps_prep, sort_keys=True))
    # the rooms' strong word cliffs (bake/planes/word_cliffs.py, FEAT.71 step 1; PF_WORD_CLIFFS=off leaves them out): the tiles keep what
    # each side's window needs, and after them (and the massifs) the land beyond is laid at the fact's height behind a cut face
    from bake.planes import word_cliffs
    cliff_sides = word_cliffs.candidates(pc.side_facts, inputs, inputs["box"], {r for m in massif_states for r in m.rooms}, pc.settled_cells)
    say("planes and faces: word cliffs: %d strong sides" % len(cliff_sides))
    if block is None:
        block = whole_block(inputs)
    tiles = tiles_of(inputs, block, size, pf.READ_CELLS)
    say("planes and faces: %d tiles of %d cells over x %d..%d, y %d..%d, in %d colours" % ((len(tiles), size) + tuple(block)
                                                                                          + (colours(size, pf.READ_CELLS) ** 2,)))
    lap("massifs, steps, word cliffs prepared")
    report = {"block": list(block), "tile": size, "tiles": [], "planes": planes_rep, "faced": faced(pc.side_facts)}
    rooms_seen = {}
    abrupt_sides = {}                               # the abrupt faces' side records (bake/planes/abrupt_face.py census())
    reaches_before = len(wdoc_today["reaches"])
    for k, (cells, _n) in enumerate(tiles):
        pc.regions["T%03d" % k] = {"cells": cells}
    from bake.planes.planes_keep import NoKeep, PieceKeep, TileInputs
    tile_inputs = TileInputs(inputs)
    whole = sb.whole_map_of(tile_inputs)
    places = [c for c, _n in tiles]
    ground = tile_laying.Land(world, places, earlier_near(places, pf.READ_CELLS), pc.sea, pc.aprons)
    kept = PieceKeep(keep["store"], places, ground.box, say, pc, inputs, descs, world, whole, ground.surface()) if (keep or {}).get("store") else NoKeep(places)
    lap("tiles, their land and keys read")
    pieces = constraint_pieces.window_pieces() if len(kept.reuse) < len(tiles) else None
    lap("window constraints read")
    held_faces, rim_records = [], []
    ahead = None

    def solve(k):
        began = time.time()
        C = ahead.take(k) if ahead is not None else False
        built = not C
        if built:
            C = build_window(tile_inputs, tiles[k][0], whole, pieces)
        windowed = time.time()
        rep, res, timing = planes_region.run(pc, C, "T%03d" % k, tile_inputs, descs, ground.today(k))
        timing["window_built" if built else "window_ahead"] = windowed - began
        return rep, res, timing

    made = TilesRun(tiles, ground, kept, solve, say)
    from bake.shared import pool_size
    with pool_size.sizing():
        jobs, windows = bake_jobs() if len(tiles) > 1 else (1, 0)
        promise = pool_size.promised(TILES_STEP, jobs, beside={WINDOWS_STEP: windows})
    if jobs > 1:
        import gc
        say("planes and faces: the tiles in up to %d processes (BAKE_JOBS and memory), their windows made ahead in %d" % (jobs, windows))
        parse_ahead()
        with promise:
            gc.freeze()
            try:
                ahead = WindowsAhead(tile_inputs, tiles, windows, scratch, whole, skip=kept.reuse, pieces=pieces) if windows else None
                ended = False
                try:
                    clock = made.run(jobs)
                    ended = True
                finally:
                    window_peak = ahead.close(ended) if ahead is not None else 0
            finally:
                gc.unfreeze()
        pool_size.note_peak(TILES_STEP, clock["peak_mb"])
        if windows:
            pool_size.note_peak(WINDOWS_STEP, window_peak)
        say("planes and faces: the tiles' processes: solving and laying %(work).0fs, here pasting and collecting %(here).1fs and waiting %(wait).0fs, "
            "most at once %(most)d" % clock)
    else:
        made.run(1)
    pieces = None
    failures, tile_clocks = made.failures, made.clocks
    kept.finish()
    say("planes and faces: %d tiles laid here, %d of them solved, %d kept blocks pasted, %d failed" % (
        len(kept.laid), len(kept.solved), len(tiles) - len(kept.laid) - len(failures), len(failures)))
    lap("tiles")
    written = ground.write()
    lap("tiles' documents and files")
    for k, (cells, n) in enumerate(tiles):
        row = {"key": "T%03d" % k, "cells": list(cells), "rooms": n}
        report["tiles"].append(row)
        if k in failures:
            row.update(failed=failures[k][0][:300], trace=failures[k][1])
            continue
        rep, res = kept.outcome(k)
        game = res["game"]
        rooms_seen.update(game["rooms"])
        abrupt_face.census(game["side_kinds"], game["reg_ids"], pc.abrupt_faces, abrupt_sides)
        rim_records.append(res.get("rim_level"))
        if res["held_faces"] is not None:
            held_faces.append(res["held_faces"])
        for states in (massif_states, cliff_sides, step_states):
            massifs.stash(states, res)
        row.update(converged=rep["converged"], write=written[k], side_facts=rep.get("side_facts"), door_openings=rep.get("door_openings", 0), canyons=rep.get("canyons"),
                   crests=rep.get("crests"), front_stairs_unheld=rep.get("front_stairs_unheld") or [], cores_narrowed=rep.get("cores_narrowed"))
    ground = kept = made = None
    report["rim_level"] = rim_level.gather(rim_records)
    report["abrupt_face_sides"] = abrupt_face.summary(abrupt_sides)
    report["canyons"] = abrupt_face.canyon_summary([row.get("canyons") for row in report["tiles"]])
    report["crests"] = abrupt_face.canyon_summary([row.get("crests") for row in report["tiles"]])
    say("planes and faces: abrupt face sides %s, by %s" % (json.dumps(report["abrupt_face_sides"]["kinds"], sort_keys=True),
                                                           json.dumps(report["abrupt_face_sides"]["why"], sort_keys=True)))
    steps = collections.Counter()
    solve_total = 0.0
    for k in sorted(tile_clocks):
        solve_s, timing = tile_clocks[k]
        solve_total += solve_s
        steps.update(timing)
    say("planes and faces:" + durations_line(
        "planes tiles, steps summed over %d tiles (seconds in the tiles' processes)" % len(tile_clocks), steps, solve_total))
    folder = StageFolder(world)
    lap("tiles' results stashed")
    from bake.shared import snapshots
    snapshots.probe_world("planes.tiles", folder, "the tiles solved, before the massifs")
    # the side facts' probes (planes_faces.py): measured again after every later pass, the last on the final land (shape_checks.py)
    probes = []
    for r in report["tiles"]:
        probes.extend((r.get("side_facts") or {}).pop("probes", None) or [])
    folder.dump("side_probes.json", {"tool": "bake/planes/planes_faces.py", "facts": probes}, separators=(",", ":"))
    by_pass = {}

    def measure(name):
        m_ = shape_checks.side_facts_final(folder, probes=probes)
        by_pass[name] = {k_: m_[k_] for k_ in ("measured", "met_on_tile", "met_final", "lost", "gained", "word_sides", "word_sides_held")}
        return m_
    measure("tiles")
    walls_before = abrupt_face.heights_at(load_fine(folder), held_faces)
    report["massifs"] = massifs.apply(massif_states, folder, say, step_states, steps_prep)
    measure("massifs")
    lap("massifs laid")
    snapshots.probe_world("planes.massifs", folder, "the massifs and up/down steps laid")
    report["word_cliffs"] = kept_pass(keep, "word_cliffs", folder, {"sides": [side.values() for side in cliff_sides]},
                                      functools.partial(word_cliffs.apply, cliff_sides, folder, say), say)
    # the strong sides the stage left to the floors' order (a room across): measured too, as the word cliffs' own probes
    have = {(str(p_["room"]), p_["side"]) for p_ in probes}
    probes.extend(p_ for p_ in report["word_cliffs"].pop("probes", []) if (str(p_["room"]), p_["side"]) not in have)
    folder.dump("side_probes.json", {"tool": "bake/planes/planes_faces.py, bake/planes/word_cliffs.py", "facts": probes}, separators=(",", ":"))
    measure("word_cliffs")
    held_faces, covered = abrupt_face.laid_over(held_faces, walls_before, load_fine(folder), report["rim_level"])
    say("planes and faces: %d held wall points keep the land the massifs, steps and word cliffs laid on them" % covered)
    lap("word cliffs laid")
    # (the cave mouths' land, FEAT.224 bake/planes/mouth_land.py, is laid in the join, on the floors the rooms ship at: planes_join.join_tiles())
    snapshots.probe_world("planes.word_cliffs", folder, "the word cliffs laid, before the join")
    # the portals' doors (bake/edges/door_sites.py): held at their floors by the join, the last pass that writes the land
    from bake.planes import planes_join
    from bake.edges.door_sites import doors_of
    from bake.people import people_pieces
    door_list = doors_of(inputs.get("entrances"), {s["id"]: s["rect"] for s in inputs["specs"]})
    from bake.shared import found_layer
    from bake.sockets import gem_fronts
    gem_fronts.mark_doors(door_list, gem_fronts.hand_fronts(map_path))
    found_spaces = (found_layer.load().get("bake") or {}).get("spaces") or {}
    joining = join_args(pc.waded, descs, rooms_seen, reaches_before, door_list, inputs, list(inputs.get("falls") or []), map_path,
                        held_faces, people_pieces.stored_ids(store_paths.bake_store()), keep, solved["levels"], found_spaces)
    if join_case:
        say("planes and faces: join case: %d files in %s" % (len(write_join_case(join_case, folder, joining)), join_case))
    report["joined"] = kept_pass(keep, "join", folder, {name: value for name, value in joining.items() if name not in JOIN_RUN_ARGS},
                                 lambda: planes_join.join_tiles(pf, sb, folder, **joining), say)
    report["mouth_land"] = report["joined"].pop("mouth_land", None)
    say("planes and faces: doors: %(doors)d portal doors, %(held)d thresholds held at their floors (%(points_moved)d points, the most "
        "%(most).2f)" % report["joined"]["doors"])
    measure("joined")
    lap("join")
    # no cut through a floor (B7, bake/planes/floor_cuts.py): after every cut writer of the join, before the contract records the files
    from bake.water import fall_cliff
    from bake.planes import floor_cuts
    from bake.shared.world_io import as_folder
    report["floor_cuts"] = floor_cuts.apply(as_folder(folder), say, skip=set(fall_cliff.falls_of(inputs or {})))
    levelled = folder.load("heights.json")
    room_planes.write_levels(levelled["rooms"], solved["levels"])
    folder.dump("heights.json", levelled)
    report["contract"] = contract(pf, folder, keep, say)
    final = measure("contract")
    lap("contract")
    report["side_facts_final"] = {"by_pass": by_pass, "lost": final["rows"]}
    # the faces' kinds on the final land (FEAT.91 package 6): faces.bin, after the last pass that changes the land
    from bake.planes import face_kinds
    report["face_kinds"] = kept_pass(keep, "face_kinds", folder, {"map": map_path, "abrupt": [(sorted(sides), owner) for sides, owner in pc.abrupt_faces.items()]},
                                     functools.partial(face_kinds.run, folder, map_path, say, abrupt=pc.abrupt_faces), say)
    # FIX.688: the gem beds' rim cliffs (owner "cliff") join the census beside the room pairs' faces
    report["abrupt_face_sides"] = abrupt_face.summary(abrupt_sides, report["face_kinds"].pop("rims", None))
    if report["abrupt_face_sides"]["rims"]:
        say("planes and faces: gem beds' rim cliffs %s" % json.dumps(report["abrupt_face_sides"]["rims"], sort_keys=True))
    lap("face kinds")
    # each measured fact's height and the final land's rise (fall) past it, for the client (RoomBorders.cliff_side(): half of it at least)
    hdoc = marsh_rule.with_marshiness(folder.load("heights.json"), map_path)     # BAKE.5 M1: the one marsh rule
    for rid, L, way, hgt, got in final["facts"]:
        row = hdoc["rooms"].get(str(rid))
        if row is not None:
            row.setdefault("side_facts", {})[L] = [way, hgt, got]
    closed_sides.keep_fact_words(hdoc["rooms"], pc.side_facts)
    folder.dump("heights.json", hdoc)
    say("planes and faces: side facts met on the tiles %d, on the final land %d (lost %d, gained %d); by pass %s; the word cliffs' "
        "sides the stage left to the order: %d, the land holds %d" % (
        final["met_on_tile"], final["met_final"], final["lost"], final["gained"], json.dumps({k_: v_["lost"] for k_, v_ in by_pass.items()}),
        final["word_sides"], final["word_sides_held"]))
    report["failed"] = [r["key"] for r in report["tiles"] if "failed" in r]
    sfs = [r["side_facts"] for r in report["tiles"] if r.get("side_facts")]
    if lf_report is not None:
        got = collections.defaultdict(collections.Counter)
        for x in sfs:
            for k_, c_ in (x.get("land_shapes") or {}).items():
                got[k_].update(c_)
            got["walls"].update(x.get("catalogue_walls") or {})
        lf_report["in_the_land"] = {k_: dict(c_) for k_, c_ in sorted(got.items())}
        report["land_features"] = lf_report
        say("planes and faces: land features in the land %s" % json.dumps(lf_report["in_the_land"], sort_keys=True))
    # (their orders, the contradicted and the unmet ones: room_planes.solve()'s, report["planes"]["side_facts"] and ["unmet"])
    report["side_facts"] = {"met": sum(x["met"] for x in sfs), "unmet": sum(len(x["unmet"]) for x in sfs),
                            "skipped": sum(x["skipped"] for x in sfs)}
    say("planes and faces: side facts met %(met)d, unmet %(unmet)d, skipped %(skipped)d" % report["side_facts"])
    # the portals' door openings the tiles kept clear of the side facts (planes_faces.door_openings(): "Doors beat side facts")
    report["door_openings"] = sum(int(r.get("door_openings") or 0) for r in report["tiles"])
    report["front_stairs_unheld"] = sorted({rid for r in report["tiles"] for rid in r.get("front_stairs_unheld") or ()})
    say("planes and faces: %d rooms whose front stairs no core holds (a defect: their stairs stand off the plate): %s"
        % (len(report["front_stairs_unheld"]), report["front_stairs_unheld"][:20]))
    say("planes and faces: %d portal door openings kept clear" % report["door_openings"])
    lap("report")
    say("planes and faces:" + durations_line("planes_faces_stage (parts, seconds each; the tiles' lap holds the replay and the solve)", parts, cpu=cpu.cpu))
    # BAKE.5's verdicts on the final land, the last change to heights.json before the folder is written: each bridge's arch
    from bake.land.settle import arch_verdicts
    from bake.land.story import reseat_storeys
    hdoc = folder.load("heights.json")
    report["storeys_reseated"] = reseat_storeys(hdoc)
    say("planes and faces: %d rooms off storey 0 seated again on the final floors" % len(report["storeys_reseated"]))
    was_closed = {rid: r.get("sides") for rid, r in hdoc["rooms"].items()}

    def settle_sides(rooms):
        return closed_sides.stage(rooms, folder, map_path, landform_field.canyon_rooms(land)), side_record.apply_map(rooms, map_path)

    hdoc["spaces"], (report["closed_sides"], report["exit_sides"]), report["footprint_levels"] = footprint_levels.stage(
        hdoc["rooms"], inputs.get("levels") or {}, room_planes.space_levels(inputs.get("levels"), solved["levels"]), folder, map_path, settle_sides, hdoc.get("fixed"))
    report["opened_sides"] = side_record.opened_since(was_closed, hdoc["rooms"])
    report["arches"] = arch_verdicts(hdoc, folder.load("water.json"))
    folder.dump("heights.json", hdoc)
    say("planes and faces: %d bridges arched over their rivers (heights.json fixed `arch`): %s; sides by the map's exits %s" % (len(report["arches"]), json.dumps(report["arches"], sort_keys=True), json.dumps(report["exit_sides"], sort_keys=True)))
    folder.dump("planes_faces.json", report, indent=1, default=str, sort_keys=True)
    lap("closed sides, exit sides, arches")
    written = folder.flush()
    lap("flush")
    say("planes and faces: the world's files written once: %s" % ", ".join(written))
    say("planes and faces:" + durations_line("planes_faces_stage (after the report)", {k: parts[k] for k in ("closed sides, exit sides, arches", "flush")}, cpu=cpu.cpu))
    say("planes and faces: %d tiles, %d failed, joins %s, in %.1fs" % (len(tiles), len(report["failed"]), report["joined"], time.time() - started))
    return report


def faced(side_facts):
    """The report's `faced`: {room id: {letter: "up"|"down"}} for every side the stage holds a face on, a side fact or the catalogue's
    wall (planes_faces.SIDE_FACTS after merge_walls()). The client's checks read it: a footprint lies below or above its room across
    such a side, as the words say, and meets it as one ground elsewhere (ground_edges_smoke)."""
    return {rid: {letter: str(f.get("way") or "") for letter, f in sorted(by.items())} for rid, by in sorted(side_facts.items()) if by}


def contract(pf, world, keep=None, say=print):
    """The world's own contract after the tiles (bake/tools/verify.py): every plate's floor is what the land reads at its middle (within
    0.05); the changed files' sha256 and size in world.json (bake.json is the recipe, input only: BAKE.3 step 3). The paint and
    corridors.bin stand on the plates and the land as they end, so they are made after this stage (bake/paint/paint_stage.py, BAKE.3 step 2b): no
    plate goes back to the bake's middle for a paint made before. `world`: a WorldFolder (the stage's, held) or its path."""
    from bake.edge_land import land_cells_step, side_banks
    from bake.shared import tile_keep
    world = as_folder(world)
    meta = world.load("world.json")
    surface = world.load("surface.json")
    plates = surface["plates"]
    fine = load_fine(world)
    box = meta["box"]
    paint = meta["surface"].get("paint") or {}
    refloored = watered = 0
    # a room of water's plate carries its reach's level, as the bake writes it (surface_bake.build(): plates[rid]["water"]): the tiles made
    # the reaches again, and a room their channel now fills is a room of water there
    wdoc = world.load("water.json")
    level_of = {r["id"]: r["level"] for r in wdoc["reaches"]}
    for rid, reach in wdoc.get("rooms", {}).items():
        if rid in plates and reach in level_of:
            if plates[rid].get("water") != level_of[reach]:
                watered += 1
            plates[rid]["water"] = level_of[reach]

    def read(c):
        return sample_inside(fine, box, c[0], c[1], pf.FINE)

    waterway.slabs(plates)
    for key, plate in plates.items():
        if plate.get("kind") in ("bridge", "built"):
            continue
        if "water" in plate or is_deck(plate) or channel.bed_at_centre(plate):
            continue
        value = read(plate["c"])
        if value is None:
            continue
        if abs(value - plate["f"]) > surface_plates.FLOOR_READ:
            plate["f"] = round(float(value), 4)
            refloored += 1
    hdoc = world.load("heights.json")
    stepped = surface_plates.refloor_unheld_steps(plates, (surface.get("terraces") or {}).get("list") or (), hdoc["rooms"], read, box)
    if stepped:
        world.dump("heights.json", hdoc)
    house_solve.drop_plates(world, surface)     # FEAT.271: the last of the houses' rooms (bake/land/house_solve.py)
    world.dump("surface.json", surface, end="\n", separators=(",", ":"))
    dry_over = []
    for rid, reach in wdoc.get("rooms", {}).items():
        plate = plates.get(rid)
        if plate is None or reach not in level_of:
            continue
        value = read(plate["c"])
        if value is not None and value > level_of[reach] + 0.05:
            dry_over.append([rid, round(float(value - level_of[reach]), 3)])
    for name, spec in (("height_fine.bin", meta["height_fine"]), (paint.get("classes", {}).get("file"), paint.get("classes"))):
        if not name or spec is None or not world.exists(name):
            continue
        data = world.read_bytes(name)
        digest = hashlib.sha256(data).hexdigest()       # the file as stored (verify.verify_fine() reads it so)
        spec["sha256"], spec["bytes"] = digest, len(data)
    write_sea_mask(world, meta["classes"])
    stage = tile_keep.stage_name(keep)
    meta["land_cells"] = land_cells_step.run(world, stage, say=say)
    side_banks.run(world, stage, say=say)
    world.dump("world.json", meta, indent="\t", ensure_ascii=False)
    return {"plates_refloored": refloored, "stepped_refloored": stepped, "plates_of_water": watered,
            "water_rooms_bed_over_their_water": sorted(dry_over, key=lambda row: -row[1])}


def in_a_process(args, planes_dump, footprints, paired=None, constraints=None):
    """The planes stage (planes_faces_stage.main(--bake)) in a fresh Python process, as `--from-stage planes` runs it (FEAT.107): its
    tiles' forked processes and its passes ran about half as fast again inside the bake's own process, which holds every stage's
    arrays and objects by then. It reads only the world folder, the surface's inputs and these arguments; this bake's snapshot run
    (MUME_BAKE_SNAPSHOT_RUN) takes its probes. Returns its report (planes_faces.json). MUME_PLANES_IN_PROCESS=1 runs it in this one."""
    import subprocess
    import tempfile
    from bake.shared import snapshots, stage_clocks, tile_keep
    clock = stage_clocks.Laps()
    with tempfile.TemporaryDirectory(prefix="planes-run-", dir=store_paths.scratch()) as folder:
        foot = os.path.join(folder, "footprints.json")
        with open(foot, "w") as handle:
            json.dump(sorted(footprints), handle)
        rooms = os.path.join(folder, "paired_rooms.json")
        with open(rooms, "w") as handle:
            json.dump(paired, handle)
        built = os.path.join(folder, "constraints.pkl")
        with open(built, "wb") as handle:
            pickle.dump(constraints, handle, protocol=pickle.HIGHEST_PROTOCOL)
        env = dict(os.environ)
        if snapshots.ACTIVE is not None:
            env["MUME_BAKE_SNAPSHOT_RUN"] = snapshots.ACTIVE.path
        from bake.shared import step_record
        command = step_record.command("bake.planes.planes_faces_stage", args.out, "--inputs", planes_dump, "--map", args.map,
                                      "--block", "misty" if args.planes_faces == "misty" else "all", "--bake", "--footprints", foot, "--paired-rooms", rooms, "--constraints", built, "--readings", "store")
        command += tile_keep.planes_flags(args)
        sys.stdout.flush()
        sys.stderr.flush()
        clock.lap("arguments")
        subprocess.run(command, env=env, check=True, cwd=store_paths.ROOT)
        clock.lap("the process, its start, stage and record")
    if snapshots.ACTIVE is not None:
        snapshots.ACTIVE.record = snapshots.Run.open(snapshots.ACTIVE.path).record     # the probes the stage's process added
    with open(os.path.join(args.out, "planes_faces.json")) as handle:
        report = json.load(handle)
    clock.lap("report read")
    print(clock.line("of the planes process"), flush=True)
    return report


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("world")
    ap.add_argument("--inputs", required=True)
    ap.add_argument("--map", required=True)
    ap.add_argument("--block", default="misty", help="x0,x1,y0,y1 in cells, 'misty' (the Misty block) or 'all'")
    ap.add_argument("--tile", type=int, default=TILE_CELLS)
    ap.add_argument("--readings", default=None, choices=("store", "off"), help="the reading facts whose orders the planes hold ('store' or 'off')")
    ap.add_argument("--statements", default=None, help="the hand's height statements (default the shipped layer)")
    ap.add_argument("--footprints", default=None, help="a JSON list of the spaces' footprint cells [x, y] (PlanesContext.footprint_cells)")
    ap.add_argument("--paired-rooms", default=None, help="a JSON file of land_features.paired_rooms() of the surface stage (default: built here)")
    ap.add_argument("--constraints", default=None, help="a pickle of constraint_pieces.handed() of the surface stage (default: built here)")
    ap.add_argument("--tiles-store", default=None, metavar="STEP", help="the tiles' outcomes as pieces of STEP in the piece store (bake/planes/planes_keep.py "
                    "PieceKeep, FEAT.517): solved again where an input piece a tile reads changed")
    ap.add_argument("--bake", action="store_true", help="the stage of a bake (in_a_process()): its log, its snapshot "
                    "run (MUME_BAKE_SNAPSHOT_RUN), exit 0 with failed tiles (the report lists them)")
    a = ap.parse_args(argv)
    block = MISTY_BLOCK if a.block == "misty" else None if a.block == "all" else tuple(int(v) for v in a.block.split(","))
    footprints = None
    if a.footprints:
        with open(a.footprints) as handle:
            footprints = {(int(x), int(y)) for x, y in json.load(handle)}
    paired = None
    if a.paired_rooms:
        with open(a.paired_rooms) as handle:
            paired = json.load(handle)
    constraints = None
    if a.constraints:
        with open(a.constraints, "rb") as handle:
            constraints = pickle.load(handle)
    say = print
    if a.bake:
        from bake.shared import snapshots
        from bake.shared import stage_clocks
        from bake.shared.common import log as say
        say(stage_clocks.begun("of the planes process's start"))
        if env("MUME_BAKE_SNAPSHOT_RUN"):
            snapshots.ACTIVE = snapshots.Run.open(env("MUME_BAKE_SNAPSHOT_RUN"))
    rep = run(a.world, a.inputs, a.map, block, a.tile, say=say, readings=a.readings, statements=a.statements,
              keep={"store": a.tiles_store} if a.tiles_store else None, footprints=footprints, paired=paired, constraints=constraints)
    return 0 if a.bake else 1 if rep["failed"] else 0


if __name__ == "__main__":
    if os.environ.get("PYTHONHASHSEED") != "0":
        os.environ["PYTHONHASHSEED"] = "0"
        os.execv(sys.executable, [sys.executable] + sys.orig_argv[1:])
    sys.exit(main(sys.argv[1:]))
