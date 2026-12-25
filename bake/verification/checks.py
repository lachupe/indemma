"""The verify (the steps of STAGES): a bake folder read back as the client will, check by check (verify_fine()). STAGES is the one table of which
step judges which check: the first one behind the last writer of all the check reads. It calls the bake's readers; no step of the bake
imports it (tests/test_step_code.py). Each check's verdict is a piece of the store
(Verdicts), reused where the check's calculation code and every file it read are unchanged.

    python3 -m bake.tools.verify DIR [--layout-exported] [--out OUT]

Exit 0 when every check holds, 1 when one fails. With --out, a pass stamps DIR as verified into OUT/verified.json (tools/store_check.py
verified, its own process: the stamp's writer is no code of the verify)."""
from __future__ import annotations

import contextlib
import hashlib
import io
import json
import math
import os
import sys
import traceback
import zlib
from typing import NamedTuple

import numpy as np

from bake.shared import count_bands, keyed_table
from bake.shared import reads, surface_resume
from bake.shared.common import PROJECT, is_deck, log
from bake.land import aloft_deck, landform_field
from bake.shared.world_io import derived_coarse
from bake.shared.fineio import read_fine
from bake.shared.grid import CELL_UNITS, FINE, STEP_MAX, rect_texels
from bake.inputs import hand_receipts
from bake.inputs.hand_readers import read_hand_summits, read_land_extras
from bake.shared.manifest import outputs_off
from bake.planes.mouth_faults import mouth_faults
from bake.verification.place_checks import verify_places, verify_standing_houses
from bake.land.deck_floor import down_of, headroom_faults, model_hang
from bake.land.settle import DECK_UNDERSIDE, MODEL_KEPT, deck_end_gap, passage_floor
from bake.land.story import STORY_CAP, ground_at, stacked_storeys, storey_seat
from bake.shared.story_levels import STORY_LEVEL_TOLERANCE, STORY_STEP_DEFAULT, STORY_TOLERANCE
from bake.shared.world_io import inflate, read_coarse, read_fine_grid, read_raster, read_runs, runs_labels, runs_mask
from bake.ways import way_records


OWN_BANDS = os.path.join(PROJECT, "data", "verify_bands.json")
ROOMS, LAND, SIDES, CAVES, PIECES, RELEASE = "rooms", "land", "sides", "caves", "pieces", "release"


class Stage(NamedTuple):
    """One judging step of the release: its tag, the kind its verdicts are kept under, the name it has in the store, its checks."""
    tag: str
    kind: str
    step: str
    checks: tuple


STAGES = {
    ROOMS: Stage("3y", "verify_rooms_verdict", "verify.rooms", ("door_secrets",)),
    LAND: Stage("7y", "verify_land_verdict", "verify.land", (
        "fine_file", "doors", "surface_floors", "pits", "held", "straight_faces", "open_sides", "mouth_land", "water_verdict",
        "planes_tiles", "canyon_exits", "ground", "seats", "land_faces", "statements", "guarantees", "summit_floors", "deck_ends", "deck_passage", "deck_headroom", "aloft_decks",
        "gem_thresholds", "house_faults", "house_pads", "dry_plates_sea", "gem_rims", "landmarks", "edge_table", "side_letters", "footprint_levels",
        "way_in_words", "water_spikes", "places", "storey_seats")),
    SIDES: Stage("7sy", "verify_sides_verdict", "verify.sides", ("frame_water", "secret_faces", "art_walls", "own_walls", "side_rows", "support")),
    CAVES: Stage("7ky", "verify_caves_verdict", "verify.caves", ("masonry",)),
    PIECES: Stage("8y", "verify_pieces_verdict", "verify.pieces", ("ground_ways", "layout_pieces", "way_records", "way_sides", "hand_receipts", "door_parts", "standing_houses")),
    RELEASE: Stage("10", "verify_verdict", "verify", ("far_levels", "land_place", "manifest")),
}


def verify_bands():
    """data/count_bands.json and, over it, the rows only the verify reads (data/verify_bands.json)."""
    shared, own = count_bands.load(), count_bands.load(OWN_BANDS)
    return {part: {**shared[part], **own[part]} for part in ("rule", "counting")}


def stage_of(name):
    found = [stage for stage, row in STAGES.items() if name in row.checks]
    if len(found) != 1:
        raise ValueError("the check %s stands in %s of STAGES, not in one stage" % (name, " and ".join(found) or "no row"))
    return found[0]


def checked(folder, exported=False, stages=tuple(STAGES), judged=()):
    """(every check holds, [checks reused], [checks run]) of `stages` on `folder`; the verdicts of the stages in `judged` are read back only."""
    rows, reused, ran = [], [], []
    for stage in tuple(judged) + tuple(stages):
        pieces = Judged(stage=stage) if stage in judged else Verdicts(stage=stage)
        rows += verify_fine(folder, pieces=pieces, exported=exported)
        pieces.done()
        reused += pieces.reused
        ran += pieces.ran
    return all(row["ok"] for row in rows), reused, ran


def layouts_code(exported, pieces):
    from bake.layout import baked_layout, transform_layout
    code = "exported" if exported else ""
    if pieces is None:
        return code
    kinds = [*transform_layout.KINDS, transform_layout.EXPORT]
    kinds += [baked_layout.kind_of(kind, baked_layout.SEAT) for kind in (baked_layout.FIELD, baked_layout.ROOM, baked_layout.SPACE)]
    return " ".join((code, pieces_code(pieces, kinds)))


_QUIET = False


def say(*parts):
    """print(), unless verify_fine(quiet=True) runs."""
    if not _QUIET:
        print(*parts)


class _World:
    """The files every check reads, decoded once a verify (world.json, heights.json, the fine grid). Each call names the file to the check
    that asks (reads.touch()): a check reused (Verdicts) did not decode it, and one that runs after another did is still stamped with it."""

    def __init__(self, folder):
        self.folder = folder
        self._memo = {}

    def _json(self, name):
        reads.touch(os.path.join(self.folder, name))
        if name not in self._memo:
            with open(os.path.join(self.folder, name)) as handle:
                self._memo[name] = json.load(handle)
        return self._memo[name]

    def world(self):
        return self._json("world.json")

    def heights(self):
        return self._json("heights.json")

    def water(self):
        return self._json("water.json") if os.path.exists(os.path.join(self.folder, "water.json")) else {}

    def surface(self, name="surface.json"):
        return self._json(name)

    def side_probes(self):
        return self._json("side_probes.json") if os.path.exists(os.path.join(self.folder, "side_probes.json")) else {}

    def landform_doc(self):
        return self._json("landform_groups.json") if os.path.exists(os.path.join(self.folder, "landform_groups.json")) else {}

    def landform(self):
        path = os.path.join(self.folder, "landform_groups.json")
        if os.path.exists(path):
            reads.touch(path)
        if "landform" not in self._memo:
            self._memo["landform"] = landform_field.load(self.folder)
        return self._memo["landform"]

    def runs(self):
        path = os.path.join(self.folder, "water.bin")
        if os.path.exists(path):
            reads.touch(path)
        if "runs" not in self._memo:
            self._memo["runs"] = read_runs(self.folder)
        return self._memo["runs"]

    def wet(self):
        runs, fine = self.runs(), self.fine()
        if "wet" not in self._memo:
            self._memo["wet"] = None if runs is None else runs_mask(runs, fine.shape)
        return self._memo["wet"]

    def labels(self):
        runs, fine = self.runs(), self.fine()
        if "labels" not in self._memo:
            self._memo["labels"] = None if runs is None else runs_labels(runs, fine.shape)
        return self._memo["labels"]

    def water_wet(self):
        from bake.tools import ground_census as gc
        fine = self.fine()
        for name in ("world.json", "water.json", "water.bin", "water_sheet.bin"):
            path = os.path.join(self.folder, name)
            if os.path.exists(path):
                reads.touch(path)
        if "water_wet" not in self._memo:
            self._memo["water_wet"] = gc.read_wet(self.folder, fine)
        return self._memo["water_wet"]

    def cuts(self):
        from bake.shared import land_samples
        spec = (self.world().get("surface") or {}).get("cuts")
        if spec:
            path = os.path.join(self.folder, spec["file"])
            if os.path.exists(path):
                reads.touch(path)
        if "cuts" not in self._memo:
            self._memo["cuts"] = land_samples.load_cuts(self.folder)
        return self._memo["cuts"]

    def layout_rows(self):
        from bake.layout_py.world_surface import WorldRows
        from bake.shared import game_file
        path = os.path.join(self.folder, "layout.var")
        if not os.path.exists(path):
            return None
        reads.touch(path)
        if "layout_rows" not in self._memo:
            doc = game_file.read_file(path)
            self._memo["layout_rows"] = (doc, WorldRows.from_doc(doc, path, ("grounds",)))
        return self._memo["layout_rows"]

    def layout_grounds(self):
        from bake.layout.land_layout import surfaced_record
        got = self.layout_rows()
        if got is None:
            return None
        if "layout_grounds" not in self._memo:
            doc, rows = got
            def points(flat):
                return way_records.Packed(tuple(flat[i:i + 3]) for i in range(0, len(flat), 3))
            climbs, surfaced = [], set()
            for room in sorted(doc["tables"]["grounds"]["index"]):
                row = rows.row("grounds", room)
                if surfaced_record(row):
                    surfaced.add(room)
                for climb in row.get("pc") or []:
                    way = dict(climb["way"], profile=points(climb["way"]["profile"]))
                    if "course" in way:
                        way["course"] = points(way["course"])
                    if "legs" in way:
                        way["legs"] = [points(leg) for leg in way["legs"]]
                    climbs.append(("%s|%s at %s" % (climb["from"], climb["to"], room), way))
            self._memo["layout_grounds"] = (climbs, surfaced)
        return self._memo["layout_grounds"]

    def _once(self, path, read):
        reads.touch(path)
        if path not in self._memo:
            self._memo[path] = read(path)
        return self._memo[path]

    def edges(self):
        from bake.shared import paths
        return self._once(os.path.join(self.folder, "edges.json.gz"), paths.read_json)

    def ways(self):
        return self._once(way_records.path_in(self.folder), way_records.read)

    def planes_faces(self):
        return self._json("planes_faces.json")

    def side_pieces(self):
        """(the header, the rows) of side_pieces.bin."""
        from bake.side_pieces import side_pieces_file
        return self._once(os.path.join(self.folder, "side_pieces.bin"), side_pieces_file.read)

    def mouth_seats(self):
        return self._json("mouth_seats.json")

    def rooms(self):
        """The map's rooms as mapxml reads them."""
        from bake.shared import mapxml
        return self._once(mapxml.default_map(), lambda path: list(mapxml.rooms_of(path)))

    def fine_path(self):
        return os.path.join(self.folder, self.world()["height_fine"]["file"])

    def fine_flat(self):
        """height_fine.bin decoded (float16, flat)."""
        spec, path = self.world()["height_fine"], self.fine_path()
        reads.touch(path)
        if "fine_flat" not in self._memo:
            self._memo["fine_flat"] = read_fine(path, spec["codec"], spec["bytes"])
        return self._memo["fine_flat"]

    def fine(self):
        """The fine grid in row order as float16 values."""
        box = self.world()["box"]
        return self.fine_flat().reshape((box["north"] - box["south"] + 1) * FINE, (box["east"] - box["west"] + 1) * FINE)


OUTSIDE = "~outside"
SHEET_STEP = "verify.sheet"


def _plain(value):
    """`value` as JSON gives it back (tuples as lists, numpy numbers as numbers): a reused record and a fresh one look the same."""
    def default(o):
        if isinstance(o, np.generic):
            return o.item()
        if isinstance(o, np.ndarray):
            return o.tolist()
        if isinstance(o, (set, frozenset)):
            return sorted(o, key=repr)
        raise TypeError(type(o))
    return json.loads(json.dumps(value, default=default))


class Verdicts:
    """The checks' verdicts in the store (bake/shared/store.py; store None: the checkout's, store_path()). verify_fine(pieces=Verdicts(...)), then
    done(). `reused` / `ran` name the checks each way."""

    def __init__(self, store=None, quiet=False, stage=RELEASE):
        from bake.shared import step_record
        from bake.shared.dirty import Dirty
        from bake.shared.store import load
        self.stage, self.kind = stage, STAGES[stage].kind
        self.d = Dirty(STAGES[stage].step, [], store=store, calculation=__file__)
        self.kept = {} if self.d.all else {k: load(v) for k, v in self.d.all_bytes(self.kind).items()}
        self.quiet = quiet
        self.folder = None
        self.named = {}
        self.digests = {}
        self.linked = step_record.input_sums() or {}
        self.reused, self.ran = [], []
        old = self.kept.get(OUTSIDE)
        self.outside = {tuple(r[:2]): r[2] for r in old["reads"]} if old else {}
        self.outside_ok = None if old else False

    def args(self, **named):
        for name, path in named.items():
            if path:
                self.named[os.path.abspath(path)] = "arg:" + name

    def _name(self, path):
        if path in self.named:
            return self.named[path]
        if self.folder and (path == self.folder or path.startswith(self.folder + os.sep)):
            return "@" + os.path.relpath(path, self.folder)
        return path

    def _path(self, name):
        if name.startswith("@"):
            return os.path.join(self.folder, name[1:])
        if name.startswith("arg:"):
            return next((p for p, n in self.named.items() if n == name), None)
        return name

    def digest(self, kind, name):
        """What a read saw, now: a file's sha256, a path's kind and size, a folder's names; "none" where nothing is; "foreign" for a path a
        bake step may not read (reads.foreign), which no kept verdict matches."""
        if (kind, name) in self.digests:
            return self.digests[(kind, name)]
        if kind == "f" and name.startswith("@") and name[1:] in self.linked:
            return self.linked[name[1:]]
        path = self._path(name)
        out = "none" if path is None else "foreign" if reads.foreign(path) else reads.digest(kind, path)
        self.digests[(kind, name)] = out
        return out

    def _fresh(self, entry, code):
        if self.outside_ok is None:
            self.outside_ok = all(self.digest(k, n) == d for (k, n), d in self.outside.items())
            if not self.outside_ok:
                self.outside = {}
        return (entry is not None and self.outside_ok and entry.get("code") == code
                and all(self.digest(k, n) == d for k, n, d in entry["reads"]))

    def is_fresh(self, name, code=""):
        return self._fresh(self.kept.get(name), code)

    def record(self, name, part, out, made_rows, records, code=""):
        if not self.quiet:
            sys.stdout.write(out)
        plain_part = _plain(part)
        records.extend(plain_part)
        seen = []
        for kind, path in made_rows:
            n = self._name(path)
            if n.startswith(("@", "arg:")):
                seen.append([kind, n, self.digest(kind, n)])
            else:
                self.outside[(kind, n)] = self.digest(kind, n)
        self.d.put(self.kind, name, {"code": code, "reads": seen, "records": plain_part, "out": out})
        self.ran.append(name)

    def run(self, name, fn, records, code=""):
        """The check `name` (fn() appends to `records` and prints): its verdict back where the files of its making (surface_resume.making()) are
        unchanged, else run and kept."""
        import sys
        entry = self.kept.get(name)
        if self._fresh(entry, code):
            if not self.quiet:
                sys.stdout.write(entry["out"])
            records.extend(entry["records"])
            self.reused.append(name)
            return
        first, buffer = len(records), io.StringIO()
        try:
            with surface_resume.making(name) as (made, _record), contextlib.redirect_stdout(buffer):
                fn()
        except BaseException:
            if not self.quiet:
                sys.stdout.write(buffer.getvalue())
            raise
        part = records[first:]
        del records[first:]
        self.record(name, part, buffer.getvalue(), made.rows(), records, code)

    def done(self):
        """Puts the verdicts and the shared reads (one transaction); returns the store's counts."""
        self.d.put(self.kind, OUTSIDE, {"reads": [[k, n, d] for (k, n), d in sorted(self.outside.items())]})
        counts = self.d.done()
        self.d.close()
        return counts


class Judged(Verdicts):
    def run(self, name, fn, records, code=""):
        entry = self.kept.get(name)
        if self._fresh(entry, code):
            if not self.quiet:
                sys.stdout.write(entry["out"])
            records.extend(entry["records"])
            self.reused.append(name)
            return
        line = "%s: no verdict of the %s verify on these files (release step %s judges them)" % (name, self.stage, STAGES[self.stage].tag)
        say("FAIL: " + line)
        records.append({"check": name, "ok": False, "count": None, "line": line})

    def done(self):
        self.d.close()


class Present(Judged):
    """The checks of a folder that lacks the files `absent` and the piece kinds `unwritten` (their steps crashed in a look-ahead). A check runs
    and is judged only when it asked for none of them; the others are named. A check that breaks by itself fails. Nothing is kept."""

    def __init__(self, absent, unwritten, **named):
        super().__init__(**named)
        self.absent, self.unwritten = set(absent), set(unwritten)

    def run(self, name, fn, records, code=""):
        from bake.shared import store
        first, said, broke = len(records), io.StringIO(), ""
        with store.recording() as kinds:
            try:
                with surface_resume.making(name) as (made, _record), contextlib.redirect_stdout(said):
                    fn()
            except Exception:
                broke = traceback.format_exc()
        asked = {os.path.relpath(path, self.folder) for _kind, path in made.reads} if self.folder else set()
        lost = sorted((asked & self.absent) | (kinds.read & self.unwritten))
        if lost:
            del records[first:]
            say("      %s: not judged, no step made %s" % (name, " ".join(lost)))
            self.reused.append(name)
            return
        sys.stdout.write(said.getvalue() + broke)
        if broke:
            line = "%s: the check broke: %s" % (name, broke.splitlines()[-1])
            say("FAIL: " + line)
            records.append({"check": name, "ok": False, "count": None, "line": line})
        self.ran.append(name)


def asked_present(folder, absent, unwritten=(), exported=False, stage=RELEASE):
    """The checks of `stage` on `folder` that need none of `absent` and `unwritten` (Present); True when all of them hold, None when every one needs some."""
    pieces = Present(absent, unwritten, stage=stage)
    rows = verify_fine(folder, pieces=pieces, exported=exported)
    pieces.done()
    say("      verify of what is there: %d checks judged, %d not: %s" % (len(pieces.ran), len(pieces.reused), " ".join(pieces.reused)))
    return all(row["ok"] for row in rows) if pieces.ran else None


def verify_fine(folder, quiet=False, pieces=None, exported=False):
    """A bake's fine grid in `folder` read back as the client will. The file's sha256 and size; its round trip to the
    box's dimensions; height.bin equal to the mean of the points under each texel; every stamped room's flat core flat
    to 0 (rooms in `overlaps` apart); the range. Prints each check and returns its records, [{"check", "ok", "count", "line"}] in
    order (`check` names the land checks: pits, doors, plates, floors, statements, banks; None for the rest;
    `count` its faults; banks, a report, also `share`): the caller reads the records, not the printed words (BAKE.22).
    `pieces` (Verdicts): each check's verdict a piece of the store, reused where every file it read has the bytes it had (FEAT.517);
    None: every check runs (the whole verify, the nightly run's)."""
    global _QUIET
    _QUIET = quiet
    try:
        return _verify_fine(folder, pieces, exported)
    finally:
        _QUIET = False


def _verify_fine(folder, pieces, exported=False):
    w = _World(folder)
    records = []

    def expect(condition, message, check=None, count=None):
        """A rule check (data/count_bands.json `rule`): each listed item is a defect, it fails on the first."""
        say(("ok:   " if condition else "FAIL: ") + message)
        records.append({"check": check, "ok": bool(condition), "count": count, "line": message})

    def counted(check, value, message):
        """A counting check (data/count_bands.json `counting`, bake/shared/count_bands.py): ok, a warn line, or FAIL past its fail band."""
        verdict, line = count_bands.check(check, value, message, verify_bands())
        say(line)
        records.append({"check": check, "ok": verdict != "fail", "count": value, "line": line, "band": verdict})

    def note(check, line, **more):
        say("      " + line)
        records.append(dict({"check": check, "ok": True, "count": None, "line": line}, **more))
    expect.note = note
    expect.count = counted

    asked = []
    scheduled = []

    def run(name, fn, code=lambda: "", files=(), surface=False):
        """The check `name` where its stage is judged; `files` it needs in the folder (their absence is a verdict as well, noted); `surface`:
        only of a world with a surface."""
        asked.append(name)
        if stage_of(name) != (pieces.stage if pieces is not None else stage_of(name)):
            return
        if surface and not w.world().get("surface"):
            return

        def whole():
            if all([os.path.exists(os.path.join(folder, file)) for file in files]):
                fn()
            else:
                expect.note(name, "%s: not checked, a folder without %s" % (name, " or ".join(files)))

        scheduled.append((name, whole, code))

    def fine_file():
        world, spec, path = w.world(), w.world()["height_fine"], w.fine_path()
        with open(path, "rb") as handle:
            digest = hashlib.sha256(handle.read()).hexdigest()
        expect(digest == spec["sha256"], "sha256 %s... matches world.json" % digest[:12], "fine_sha")
        columns, rows = (world["box"]["east"] - world["box"]["west"] + 1) * FINE, (world["box"]["north"] - world["box"]["south"] + 1) * FINE
        fine = w.fine_flat()
        expect(fine.size == columns * rows == spec["width"] * spec["height"], "%d x %d points = %d, %s, %.1f MB on disk (%.1f MB raw)" % (
            columns, rows, fine.size, spec["codec"], spec["bytes"] / 1e6, fine.size * 2 / 1e6), "fine_size")
        fine = fine.reshape(rows, columns)
        expect(abs(float(fine.min()) - spec["min"]) < 0.01 and abs(float(fine.max()) - spec["max"]) < 0.01, "range %.3f .. %.3f" % (fine.min(), fine.max()), "fine_range")
        coarse = read_coarse(folder, world)
        expect(np.array_equal(coarse, derived_coarse(fine, world["height"]["texels_per_room"])), "height.bin is the mean of the points under each texel", "coarse_mean")

    def manifest():
        with open(os.path.join(folder, "manifest.json")) as handle:
            outputs = json.load(handle).get("outputs", {})
        off = outputs_off(folder, outputs)
        expect(not off, "manifest.json: %d outputs as recorded %s" % (len(outputs) - len(off), off[:6]), "manifest")

    def doors():
        world, heights_json, fine = w.world(), w.heights(), w.fine()
        if world.get("doors") is not None:
            from bake.edges.door_sites import faults, game_floors
            wet = w.wet()
            door_list = world["doors"]["list"]
            from bake.planes.mouth_land import SEATS, laid_mask
            mouths, steps = set(), {}
            if os.path.exists(os.path.join(folder, SEATS)):
                seats = w.mouth_seats()
                for row in (seats.get("buildings") or {}).values():
                    steps.update(row.get("steps") or {})
                mouths = set(seats.get("laid") or {}) - set(seats.get("buildings") or {})
            decks = w.water().get("decks") or {}
            bad = faults(fine, world["box"], [d for d in door_list if "%s:%s" % (d["room"], d["side"]) not in mouths], game_floors(heights_json["rooms"], decks), wet,
                         keep=laid_mask(folder, fine.shape), steps=steps)
            expect(not bad, "the portals' doors: every threshold at its room's floor: %d of %d off %s" % (len(bad), len(door_list), bad[:5]),
                   "doors", len(bad))

    def surface_floors():
        world, heights_json, fine = w.world(), w.heights(), w.fine()
        skip = {k for pair in heights_json["overlaps"] for k in pair}
        wrong = 0
        checked = 0
        surface = world.get("surface")
        if surface:
            plates = w.surface()["plates"]
            box = world["box"]
            off = []
            for key, plate in plates.items():
                if plate.get("kind") == "bridge" or key in skip:
                    continue
                if "water" in plate or is_deck(plate) or plate.get("slab"):
                    continue
                fx = (plate["c"][0] - box["west"] + 0.5) * FINE - 0.5
                fy = (box["north"] + 0.5 - plate["c"][1]) * FINE - 0.5
                i0, j0 = int(math.floor(fx)), int(math.floor(fy))
                block = fine[j0:j0 + 2, i0:i0 + 2].astype(np.float64)
                tx, ty = fx - i0, fy - j0
                value = (block[0, 0] * (1 - tx) + block[0, 1] * tx) * (1 - ty) + (block[1, 0] * (1 - tx) + block[1, 1] * tx) * ty
                checked += 1
                if abs(value - plate["f"]) > 0.05:
                    off.append((key, plate["f"], round(float(value), 3)))
            expect(not off, "plate floors exact at the centre (within 0.05): %d of %d off %s" % (len(off), checked, off[:5]),
                   "plates", len(off))
            for name in ("cuts", "rock"):
                raw = inflate(os.path.join(folder, surface[name]["file"]))
                want = surface[name]["width"] * surface[name]["height"] * (2 if name == "rock" else 1)
                expect(len(raw) == want, "%s.bin %d bytes as %d x %d" % (name, len(raw), surface[name]["width"], surface[name]["height"]), "surface_sizes")
            faces = surface.get("faces")
            if faces:
                raw = inflate(os.path.join(folder, faces["file"]))
                expect(len(raw) == faces["width"] * faces["height"] * 2, "faces.bin %d bytes as %d x %d RG8" % (len(raw), faces["width"], faces["height"]), "faces_size")
                expect(faces.get("untagged_cuts") == 0, "every cut has a face kind (%s without)" % faces.get("untagged_cuts"), "face_kinds")
            mask = np.unpackbits(np.frombuffer(inflate(os.path.join(folder, surface["mask"]["file"])), np.uint8), bitorder="little")
            expect(int(mask.sum()) == surface["mask"]["owned_cells"], "surface_mask.bin: %d owned cells" % int(mask.sum()), "surface_mask")
            paint = surface.get("paint") or {}
            if paint.get("written"):
                west, south, east, north = paint["cells"]
                for part in ("points", "classes", "ways"):
                    if part not in paint:
                        continue
                    spec_p = paint[part]
                    with open(os.path.join(folder, spec_p["file"]), "rb") as handle:
                        data = handle.read()
                    digest_p = hashlib.sha256(data).hexdigest()
                    expect(digest_p == spec_p["sha256"], "%s sha256 %s... matches world.json" % (spec_p["file"], digest_p[:12]), "paint_sha")
                    raw = zlib.decompress(data)
                    per = spec_p["per_cell"]
                    fits = spec_p["width"] == (east - west + 1) * per and spec_p["height"] == (north - south + 1) * per
                    expect(len(raw) == spec_p["width"] * spec_p["height"] * 4 and fits, "%s %d bytes as %d x %d RGBA8 over cells %s" % (
                        spec_p["file"], len(raw), spec_p["width"], spec_p["height"], paint["cells"]), "paint_size")
                pts = read_raster(folder, paint["points"], np.uint8, 4)
                low = []
                for key, plate in plates.items():
                    if plate.get("kind") in ("bridge", "built"):
                        continue
                    pi = int(round((plate["c"][0] - west + 0.5) * FINE - 0.5))
                    pj = int(round((north + 0.5 - plate["c"][1]) * FINE - 0.5))
                    if 0 <= pj < pts.shape[0] and 0 <= pi < pts.shape[1] and pts[pj, pi, 0] < 250:
                        low.append(key)
                expect(not low, "paint.bin: the plates' centres painted as their floors (%d of %d under 250: %s)" % (len(low), len(plates), low[:5]), "paint_plates")
            heights_json = dict(heights_json, rooms={})
        for key, room in heights_json["rooms"].items():
            if key in skip:
                continue
            if "core" not in room:
                continue
            i0, i1, j0, j1 = room["core"]
            core = fine[j0:j1, i0:i1]
            checked += 1
            if core.size == 0 or not np.all(core == np.float16(room["floor"])):
                wrong += 1
        expect(wrong == 0, "floors flat to 0: %d of %d rooms' cores differ from their floor (%d overlapping rooms skipped)" % (wrong, checked, len(skip)),
               "floors", wrong)

    def statements():
        faults, held = statement_faults(folder, loaded=w)
        expect(not faults, "the hand's statements hold in the baked world (0.05 short at most): %d held, %d not %s" % (len(held), len(faults), faults[:6]),
               "statements", len(faults))
        for line in refused_statements(folder, w.heights()):
            expect.note("statements_refused", line)

    if pieces is not None:
        pieces.folder = os.path.abspath(folder)
    run("door_secrets", lambda: verify_door_secrets(pieces, expect), lambda: pieces_code(pieces, DOOR_KINDS))
    run("fine_file", fine_file)
    run("doors", doors)
    run("surface_floors", surface_floors)
    run("pits", lambda: verify_pits(folder, w.fine(), expect, w))
    from bake.land.land_pieces import StepPieces
    from bake.water.water_verdict import WindowSheets
    sheets = WindowSheets(StepPieces(SHEET_STEP, store=pieces.d.store) if type(pieces) is Verdicts and pieces.stage == LAND else None)
    run("held", lambda: verify_held(folder, w.fine(), expect, sheets, w), surface=True)
    run("straight_faces", lambda: verify_straight_faces(folder, w.fine(), expect, w), surface=True)
    run("open_sides", lambda: verify_open_sides(folder, w.fine(), w.world(), expect, w), surface=True)
    run("mouth_land", lambda: verify_mouth_land(folder, w.fine(), w.world(), expect, w), surface=True)
    run("water_verdict", lambda: verify_water_verdict(folder, expect, sheets, w), surface=True)
    run("far_levels", lambda: verify_far_levels(folder, expect), surface=True)
    run("land_place", lambda: verify_land_place(folder, expect), surface=True)
    run("planes_tiles", lambda: verify_planes_tiles(folder, expect, w))
    run("canyon_exits", lambda: verify_canyon_exits(folder, expect, w))
    run("ground", lambda: verify_ground(folder, expect, w))
    run("ground_ways", lambda: verify_ground_ways(folder, w.fine(), w.world(), expect, w.water(), w))
    run("seats", lambda: verify_seats(folder, expect, w))
    run("layout_pieces", lambda: verify_layout_pieces(folder, expect, exported, w, pieces), lambda: layouts_code(exported, pieces))
    run("land_faces", lambda: verify_land_faces(folder, w.world(), expect, w))
    run("statements", statements)
    run("guarantees", lambda: verify_guarantees(folder, expect, w))
    run("storey_seats", lambda: verify_storey_seats(w.heights(), expect))
    run("summit_floors", lambda: verify_summit_floors(w.landform(), w.heights(), expect))
    run("deck_ends", lambda: verify_deck_ends(w.heights(), expect))
    run("deck_passage", lambda: verify_deck_passage(w.heights(), w.water(), expect))
    run("deck_headroom", lambda: verify_deck_headroom(w.heights(), w.rooms(), expect))
    def aloft_decks():
        heights = w.heights()
        wanted = aloft_deck.aloft_of(heights.get("fixed") or {})
        exits = aloft_deck.exits_of([r for r in w.rooms() if r.id in wanted]) if wanted else {}
        verify_aloft_decks(heights, exits, w.fine(), w.world(), expect)

    run("aloft_decks", aloft_decks)
    run("gem_thresholds", lambda: verify_gem_thresholds(folder, expect, w))
    run("house_faults", lambda: verify_house_faults(folder, expect))
    run("house_pads", lambda: verify_house_pads(folder, expect, w))
    run("dry_plates_sea", lambda: verify_dry_plates_sea(folder, expect, w))
    run("gem_rims", lambda: verify_gem_rims(folder, expect, w))
    run("places", lambda: verify_places(folder, w.fine(), w.world(), expect, w), surface=True)
    run("standing_houses", lambda: verify_standing_houses(folder, expect, w), surface=True)
    run("landmarks", lambda: verify_landmarks(folder, expect, w))
    for name, files, check in SHIPPED:
        run(name, lambda check=check: check(w, expect), files=files)
    run("support", lambda: records.append(pieces_on_support(folder)))
    run("manifest", manifest, files=("manifest.json",))
    if sorted(asked) != sorted(name for row in STAGES.values() for name in row.checks):
        raise ValueError("STAGES and the checks of the verify differ: %s" % sorted(set(asked) ^ {name for row in STAGES.values() for name in row.checks}))
    _run_scheduled(folder, w, pieces, scheduled, records)
    if sheets.pieces is not None:
        end_sheets(pieces, sheets)
    return records


SERIAL_CHECKS = frozenset(("held", "water_verdict", "door_secrets", "far_levels", "land_place"))


def _preload_shared(w, stage, todo_names):
    folder = w.folder
    if stage == LAND:
        if os.path.exists(os.path.join(folder, "world.json")):
            world = w.world()
            if world.get("height_fine") and os.path.exists(os.path.join(folder, world["height_fine"]["file"])):
                w.fine()
            surface = world.get("surface") or {}
            if surface.get("document") and os.path.exists(os.path.join(folder, surface["document"])):
                w.surface()
        if os.path.exists(os.path.join(folder, "heights.json")):
            w.heights()
        if os.path.exists(os.path.join(folder, "edges.json.gz")):
            w.edges()
        if os.path.exists(os.path.join(folder, "water.bin")):
            w.runs()
            if "fine_flat" in w._memo:
                w.wet()
                w.labels()
        if os.path.exists(os.path.join(folder, "water.json")):
            w.water()
        if os.path.exists(os.path.join(folder, "mouth_seats.json")):
            w.mouth_seats()
        if os.path.exists(os.path.join(folder, "landform_groups.json")):
            w.landform()
        if os.path.exists(os.path.join(folder, "side_probes.json")):
            w.side_probes()
    elif stage == PIECES:
        if os.path.exists(os.path.join(folder, "world.json")):
            world = w.world()
            if world.get("height_fine") and os.path.exists(os.path.join(folder, world["height_fine"]["file"])):
                w.fine()
            if (world.get("surface") or {}).get("cuts") and os.path.exists(os.path.join(folder, world["surface"]["cuts"]["file"])):
                w.cuts()
        if os.path.exists(os.path.join(folder, "heights.json")):
            w.heights()
        if os.path.exists(way_records.path_in(folder)):
            w.ways()
        if os.path.exists(os.path.join(folder, "edges.json.gz")):
            w.edges()
        if os.path.exists(os.path.join(folder, "water.json")):
            w.water()


def _run_scheduled(folder, w, pieces, scheduled, records):
    from bake.shared import piece_runner, pool_size
    if pieces is None:
        for _name, whole, _code in scheduled:
            whole()
        return
    if type(pieces) is not Verdicts:
        for name, whole, code in scheduled:
            pieces.run(name, whole, records, code())
        return
    items = [(name, whole, code()) for name, whole, code in scheduled]
    todo_parallel = [(name, whole) for name, whole, code_str in items if name not in SERIAL_CHECKS and not pieces.is_fresh(name, code_str)]
    step_name = STAGES[pieces.stage].step
    workers = pool_size.workers_for(step_name, len(todo_parallel)) if len(todo_parallel) >= 2 else 1
    if workers <= 1 or len(todo_parallel) < 2 or piece_runner.in_worker():
        for name, whole, code_str in items:
            pieces.run(name, whole, records, code_str)
        return
    _preload_shared(w, pieces.stage, {name for name, _whole in todo_parallel})

    def run_in_worker(index):
        name, fn = todo_parallel[index]
        first, buffer = len(records), io.StringIO()
        with surface_resume.making(name) as (made, _record), contextlib.redirect_stdout(buffer):
            fn()
        part = records[first:]
        del records[first:]
        return part, buffer.getvalue(), made.rows()

    serial_todo = [(name, whole) for name, whole, code_str in items if name in SERIAL_CHECKS and not pieces.is_fresh(name, code_str)]
    serial_done = {}
    if serial_todo and len(todo_parallel) >= piece_runner.MIN_KEYS:
        pending = piece_runner.start(step_name, list(range(len(todo_parallel))), run_in_worker, workers)
        try:
            for name, whole in serial_todo:
                first, buffer = len(records), io.StringIO()
                with surface_resume.making(name) as (made, _record), contextlib.redirect_stdout(buffer):
                    whole()
                part = records[first:]
                del records[first:]
                serial_done[name] = (part, buffer.getvalue(), made.rows())
            got = pending.take()
        except BaseException:
            if getattr(pending, "closed", None) is not None:
                pending.closed()
            raise
        parallel_done = {todo_parallel[index][0]: got[index] for index in got}
    else:
        got = piece_runner.map_ordered(run_in_worker, list(range(len(todo_parallel))), workers, step=step_name, min_items=2)
        parallel_done = {todo_parallel[index][0]: got[index] for index in range(len(todo_parallel))}
        for name, whole in serial_todo:
            first, buffer = len(records), io.StringIO()
            with surface_resume.making(name) as (made, _record), contextlib.redirect_stdout(buffer):
                whole()
            part = records[first:]
            del records[first:]
            serial_done[name] = (part, buffer.getvalue(), made.rows())
    for name, whole, code_str in items:
        if name in parallel_done:
            part, out, made_rows = parallel_done[name]
            pieces.record(name, part, out, made_rows, records, code_str)
        elif name in serial_done:
            part, out, made_rows = serial_done[name]
            pieces.record(name, part, out, made_rows, records, code_str)
        else:
            pieces.run(name, whole, records, code_str)


def end_sheets(pieces, sheets):
    from bake.shared import code_ran
    inner, outer = sheets.pieces.d, pieces.d
    if sheets.counts["asked"]:
        sheets.done(say, prune=all(name in pieces.ran for name in ("held", "water_verdict")))
    else:
        inner.close()
    outer.run.take(inner.run.code())
    code_ran._data_held(outer.run, inner.run.data)


DOOR_KINDS = ("door", "edge", "edge_land")


def pieces_code(pieces, kinds):
    """What a check of the store's pieces was judged on: the sum of the bytes of every piece of `kinds`, no position of the store."""
    from bake.shared import step_pieces
    if pieces is None:
        return ""
    return " ".join("%s:%s" % row for row in sorted(step_pieces.kinds_digest(kinds, pieces.d.store.path).items()))


def verify_door_secrets(pieces, expect):
    """Each door secret on the faces its edge hides, on step 3's own pieces and under every answer the land may give an edge (kind edge_land)."""
    from bake.verification import world_rules
    if pieces is None:
        expect.note("door_secrets", "door secrets: judged on the store's pieces, not on a folder alone")
        return
    tx = pieces.d.store.reader()
    doors, faults, edges = tx.all("door"), set(), 0
    for key in tx.keys("edge"):
        edges += 1
        faults.update(world_rules.secret_piece_faults(key, [tx.get("edge", key)], doors))
    for key in tx.keys("edge_land"):
        faults.update(world_rules.secret_piece_faults(key, [row["record"] for row in tx.get("edge_land", key)["if"]], doors))
    if not edges:
        expect.note("door_secrets", "door secrets: not checked, a store without step 3's edges")
        return
    expect(not faults, told("a door is secret on the faces its edge hides", sorted(faults)), "door_secrets", len(faults))


def told(what, faults):
    return "%s: %d off %s" % (what, len(faults), faults[:6])


def verify_way_records(w, expect):
    """Every way up and down as shipped: recorded, of its edge's kind, on its room's floor and on the land, arriving clear, leaning, in its column."""
    from bake.shared import land_samples
    from bake.verification import way_rules
    ends, rooms, floors = w.ways()["ends"], w.rooms(), w.heights()["rooms"]
    exits, cuts, box = way_rules.exits_of(rooms), w.cuts(), w.world()["box"]
    rects = way_rules.rects_of(w.edges(), {room.id: (room.x, room.y) for room in rooms})

    def land_at(points):
        return land_samples.sample_drawn_many(w.fine(), cuts, box, points[:, 0] / CELL_UNITS, -points[:, 2] / CELL_UNITS)

    faults = way_rules.kind_faults(w.edges()["edges"], ends)
    expect(not faults, told("a way's kind is its edge's, at both its ends", faults), "way_kinds", len(faults))
    faults = way_rules.record_faults(ends, exits) + way_rules.no_exit(ends, exits)
    expect(not faults, told("every exit up or down has its way record, and no record stands where the map holds no exit (NO_EXIT)", faults), "way_records", len(faults))
    surfaces = {room: (reach, float(floors[room]["floor"])) for room, reach in w.water().get("rooms", {}).items() if room in floors}
    faults = way_rules.ground_faults(ends, rects, land_at, surfaces)
    expect(not faults, told("a way over the ground runs between its two rooms on the land", faults), "ways_on_ground", len(faults))
    faults = way_rules.stand_faults(ends, rects)
    expect(not faults, told("a way in its room stands on its floor, a storey long", faults), "ways_stand", len(faults))
    carried = {room: float(row["floor"]) for room, row in floors.items() if "core" in row}
    expect.note("ways_stand", told("a way down's lid lies at the land", way_rules.lid_faults(ends, carried, rects, land_at, surfaced_rooms(w.folder, w))))
    faults = way_rules.arrive_faults(ends)
    expect(not faults, told("a traveller arrives beside his way, off every way", faults), "ways_arrive", len(faults))
    faults = way_rules.column_faults(ends, rects)
    expect(not faults, told("a linked way stands in its column", faults), "way_columns", len(faults))
    faults = way_rules.lean_faults(ends, rects) + way_rules.ladder_faults(ends, land_at)
    expect(not faults, told("a climbed way leans on something or stands free", faults), "ways_lean", len(faults))


def verify_way_sides(w, expect):
    """The ways through a side as the edge step decided them (edges.json.gz `sides`), carried unchanged into ways.json.gz."""
    from bake.tiles import pack
    from bake.verification import way_rules
    shells = json.loads(pack.read_header(os.path.join(w.folder, "cave_shell.bin"))[0])["frames"]
    faults = way_rules.drifted(w.edges()["sides"], w.ways()["sides"], shells)
    expect(not faults, told("the ways through a side as the edge step decided them", faults), "way_sides", len(faults))


def verify_edge_table(w, expect):
    """The edge table as shipped: the edge step's own rules (bake/edges/checks.py) after step 6e's land answers."""
    from bake.verification import world_rules
    table = w.edges()
    edges = table["edges"]
    faults = world_rules.edge_faults(table, [room.id for room in w.rooms()]) + world_rules.off_model_faults(edges)
    expect(not faults, told("every side is one edge of one kind", faults), "edge_table", len(faults))
    faults = world_rules.second_piece_faults(edges)
    expect(not faults, told("a place's piece holds its ways up and down", faults), "second_pieces", len(faults))


def verify_side_letters(w, expect):
    """heights.json's final side letters and faces against the map's exits, and the walked ways into a miniature's land rooms."""
    from bake.shared import found_layer
    from bake.verification import world_rules
    rows = w.heights()["rooms"]
    faults = world_rules.face_word_faults(rows) + world_rules.letter_faults(rows, w.rooms())
    expect(not faults, told("the side letters keep the exits rule", faults), "side_letters", len(faults))
    land_rooms = (found_layer.load().get("bake") or {}).get("land_rooms") or {}
    floors = {room: row["floor"] for room, row in rows.items() if "floor" in row}
    faults = world_rules.way_in_faults(floors, land_rooms, w.rooms())
    expect(not faults, told("a walked way into a miniature is a walk", faults), "way_in_walks", len(faults))


def verify_footprint_levels(w, expect):
    from bake.verification import world_rules
    faults = world_rules.footprint_faults(w.planes_faces().get("footprint_levels"), w.heights().get("spaces"))
    expect(not faults, told("every world footprint has its level", faults), "footprint_levels", len(faults))


def verify_frame_water(w, expect):
    from bake.side_pieces import frame_land
    from bake.verification import world_rules
    with open(os.path.join(w.folder, "frame_land.bin"), "rb") as handle:
        head, lands = frame_land.decode(handle.read())
    faults = world_rules.frame_water_faults(head, lands, w.edges()["frames"])
    expect(not faults, told("the frames' water keeps the river rules", faults), "frame_water", len(faults))


def verify_hand_receipts(w, expect):
    """Every hand line a receipt answers (bake/inputs/hand_receipts.py) has one: the rooms' fields, the set_in statements, the side lines."""
    from bake.inputs import hand_layers
    from bake.shared import hand_layer_files
    from bake.side_plan import side_hand
    from bake.verification import world_rules
    with open(os.path.join(w.folder, hand_receipts.FILE), encoding="utf-8") as handle:
        receipts = json.load(handle)["receipts"]
    layers, heights = hand_receipts.room_layers(), hand_layer_files.path_of("heights")
    lines, refused = side_hand.face_lines(hand_layer_files.OVERLAYS)
    sides = side_hand.hand_sides(hand_layer_files.OVERLAYS)
    asked = {field: hand_receipts.room_field_rows(layers, field) for field in hand_receipts.receipt_fields()}
    asked["set_in"] = {(os.path.basename(heights), str(row.get("id"))) for row in hand_layers.statements(heights) if row.get("kind") == "set_in"}
    asked["face_line"] = {(side_hand.FILE, "%s %s %s" % (name, room, side)) for room, side, _way, _by, name in lines} | {
        (side_hand.FILE, name) for name, _why in refused}
    asked[side_hand.FIELD] = {(side_hand.FILE, "%s %s %s" % (name, room, side)) for (room, side), (_kind, name) in sides.items()}
    faults = world_rules.receipt_faults(receipts, asked, (side_hand.FIELD,))
    expect(not faults, told("every hand line has its receipt", faults), "hand_receipts", len(faults))


def verify_secret_faces(w, expect):
    from bake.verification import world_rules
    header, pieces = w.side_pieces()
    held = world_rules.header_rows(header, set(np.unique(pieces["edge"]).tolist()))
    faults = world_rules.secret_face_faults(w.edges()["edges"], header, held, w.edges()["doors"])
    expect(not faults, told("a door hidden from one face only has its faces laid", faults), "secret_faces", len(faults))


SIDE_HOLDERS = frozenset(("pieces", "land", "twin", "wall", "ring", "model", "mouth", "bridge", "stretch", "knob", "over_wall", "house"))


def verify_side_rows(w, expect):
    """Every side the bake decided has a row in side_pieces.bin's header, every listed edge a piece or who holds it. Reports, never a red."""
    from bake.verification import world_rules
    header, pieces = w.side_pieces()
    drawn = set(np.unique(pieces["edge"]).tolist())
    missing = world_rules.unrecorded_faces(w.edges()["edges"], world_rules.header_rows(header, drawn))
    expect.count("side_no_row", len(missing), told("faces the bake decided with no row", missing))
    bare = world_rules.bare_edges(header, drawn)
    expect.count("side_bare", len(bare), told("listed edges with no piece that nothing holds", bare))
    listing = header.get("listing") or {}
    expect.count("side_unlisted", listing.get("unlisted", 0), "closed sides nothing draws and nothing says why: %d" % listing.get("unlisted", 0))
    left = sum(n for why, n in listing.items() if why not in SIDE_HOLDERS and why != "unlisted")
    expect.count("side_left", left, "closed sides with a reason and nothing that holds them: %d" % left)
    expect.note("side_listing", "closed sides by what holds them: %s" % ", ".join("%s %d" % row for row in sorted(listing.items())))
    gaps = sorted(header.get("open_sides") or ())
    expect.count("side_open", len(gaps), told("sides with no exit and a walkable gap", gaps))


def verify_door_parts(w, expect):
    """The leaves of the way records with no wall beside them, with no frame, and the doors with no leaf: a report until the user has seen it."""
    from bake.verification import way_rules
    for part, rows in way_rules.door_parts(way_records.sides(w.ways())).items():
        expect.note("door_parts", told(part, rows))


def verify_art_walls(w, expect):
    from bake.room_rules import wall_kits
    from bake.verification import world_rules
    header, pieces = w.side_pieces()
    faults = world_rules.art_window_faults(w.edges()["edges"], header, pieces, {wall_kits.kit_file(file) for file in wall_kits.windows()})
    expect(not faults, told("a wall its words fill with art has no window", faults), "art_walls", len(faults))


def verify_own_walls(w, expect):
    from bake.tools import taken_walls_census
    header, pieces = w.side_pieces()
    faults = ["%s: its wall laid by the way %s" % pair for pair in sorted(taken_walls_census.taken(w.edges(), header, pieces))]
    faults += ["%s: no piece and no stated reason" % key for key in taken_walls_census.unanswered(w.edges(), header, pieces)]
    expect(not faults, told("a closed kit side has its own wall or a stated reason", faults), "own_walls", len(faults))


def verify_masonry(w, expect):
    """Every room the cave shell draws wears its owner's form (bake/cave_shell/masonry.py) or the hand's (data/cave_shell_pilot.json)."""
    from bake.cave_shell import masonry
    from bake.shared import mapxml, paths
    from bake.tiles import pack
    from bake.verification import world_rules
    frames = json.loads(pack.read_header(os.path.join(w.folder, "cave_shell.bin"))[0]).get("frames") or {}
    hand = {room: form for form, rooms in (paths.read_json(os.path.join(PROJECT, "data", "cave_shell_pilot.json")).get("finish") or {}).items() for room in rooms}
    faults = world_rules.masonry_faults(frames, hand, masonry.forms(mapxml.default_map()))
    expect(not faults, told("a cave room is drawn in its owner's form", faults), "masonry", len(faults))


def verify_way_in_words(w, expect):
    from bake.planes import mouth_choice
    from bake.verification import world_rules
    faults = world_rules.way_in_word_faults(w.edges()["edges"], w.mouth_seats().get(mouth_choice.DRAWN_KEY) or {})
    expect(not faults, told("a way into a place has one word of what it draws", faults), "way_in_words", len(faults))


def verify_water_spikes(w, expect):
    """The shipped water sheet has no step inside one water (bake/water/water_spikes.py SPIKE_LEAST)."""
    from bake.shared import land_codecs
    from bake.verification import world_rules
    from bake.water.water_verdict import SheetModel
    spec = w.world()["surface"]["water_sheet"]
    runs, heights = land_codecs.decode_sheet(inflate(os.path.join(w.folder, spec["file"])), int(spec["runs_count"]), int(spec["points"]))
    found = world_rules.sheet_spikes(np.asarray(runs), heights, SheetModel(w.water()), w.world()["height_fine"]["width"])
    expect.count("water_spikes", len(found), told("water points a step over the water they run into", found))


EDGE_FILE, WAY_FILE = "edges.json.gz", way_records.NAME
SHIPPED = (
    ("way_records", (WAY_FILE, EDGE_FILE, "heights.json", "water.json"), verify_way_records), ("way_sides", (WAY_FILE, EDGE_FILE, "cave_shell.bin"), verify_way_sides),
    ("edge_table", (EDGE_FILE,), verify_edge_table), ("side_letters", ("heights.json",), verify_side_letters),
    ("footprint_levels", ("heights.json", "planes_faces.json"), verify_footprint_levels), ("frame_water", ("frame_land.bin", EDGE_FILE), verify_frame_water),
    ("hand_receipts", (hand_receipts.FILE,), verify_hand_receipts), ("secret_faces", ("side_pieces.bin", EDGE_FILE), verify_secret_faces),
    ("side_rows", ("side_pieces.bin", EDGE_FILE), verify_side_rows), ("door_parts", (WAY_FILE,), verify_door_parts),
    ("art_walls", ("side_pieces.bin", EDGE_FILE), verify_art_walls), ("own_walls", ("side_pieces.bin", EDGE_FILE), verify_own_walls),
    ("masonry", ("cave_shell.bin",), verify_masonry), ("way_in_words", ("mouth_seats.json", EDGE_FILE), verify_way_in_words),
    ("water_spikes", ("water_sheet.bin", "water.json"), verify_water_spikes))


def _read_json(path):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def verify_gem_thresholds(folder, expect, w=None):
    """R14 on the release: each drawn gem's door threshold meets its way's floor (socket_fit.threshold_faults(), the stage's one rule)."""
    from bake.sockets import socket_fit
    heights_doc = w.heights() if w is not None else _read_json(os.path.join(folder, "heights.json"))
    floors = {k: float(v["floor"]) for k, v in heights_doc.get("rooms", {}).items() if "floor" in v}
    faults = [(r["id"], f["detail"]) for r in laid_beds(folder, w) if r.get("drawn", True) for f in socket_fit.threshold_faults(r, floors)]
    expect(not faults, "gems' door thresholds meet their ways: %d off %s" % (len(faults), faults[:4]), "gem_thresholds", len(faults))


def verify_house_faults(folder, expect):
    """The houses drawn on the land (bake/planes/house_faults.py, the land stage's own detector): a front's model in its room's walkable core, a
    front drawn with no model, a second drawer of one house. Counting checks (data/count_bands.json): a house in the core and a second drawer
    fail on any (ADR 0163); a house with no model is a warn line naming its fronts."""
    from bake.planes import house_faults
    found = house_faults.world_faults(folder)
    if found is None:
        return
    for kind in house_faults.KINDS:
        rows = found[kind]
        expect.count("house_" + kind, len(rows), "houses on the land, %s: %d %s" % (kind, len(rows), ["%s (%s)" % (n, d) for n, d in rows[:6]]))


def house_pad_faults(doc):
    """[(rooms, why)] of the house pads (surface.json `house_pads` list) of a house the map gives a model that was laid no pad: `laid` false
    without the row's own `terrace` mark (bake/surface/house_pads.py lay(): a model whose file was missing at the bake has no size). A document
    without the report, or a report without its list, is one fault: an omitted report is not an empty one. Pure."""
    report = doc.get("house_pads") if isinstance(doc, dict) else None
    pads = report.get("list") if isinstance(report, dict) else None
    if not isinstance(pads, list):
        return [(None, "surface.json carries no house_pads list")]
    return [(row.get("rooms"), row.get("why") or "not laid") for row in pads if not row.get("laid") and not row.get("terrace")]


def verify_house_pads(folder, expect, w=None):
    """Every house the map gives a model has its pad in the baked surface: a worktree without the store's models baked all of them without one."""
    if w is not None:
        doc = w.surface()
    else:
        path = os.path.join(folder, "surface.json")
        reads.touch(path)
        with open(path, encoding="utf-8") as handle:
            doc = json.load(handle)
    faults = house_pad_faults(doc)
    total = len((doc.get("house_pads") or {}).get("list") or [])
    expect(not faults, "houses with a model have their pad: %d of %d without %s" % (len(faults), total, ["%s (%s)" % (r, w) for r, w in faults[:6]]),
           "house_pads", len(faults))


def dry_plate_sea_faults(plates, sea, box, per):
    """[plate id] of the plates of rooms that keep no water (not of the water class, no bridge, no deck) whose rectangle (`middle` and
    `part`) holds a texel of the sea (`sea`: rows north to south, `per` texels a cell): the coast stands back from every dry room
    (bake/land/land_blend.py stand_back(), FIX.673, ADR 0414). Pure; [] on a correct world."""
    rows, columns = sea.shape
    faults = []
    for key, plate in plates.items():
        if plate.get("class") == "water" or plate.get("kind") in ("bridge", "deck") or "middle" not in plate or "part" not in plate:
            continue
        w, h = plate["part"][0] / CELL_UNITS, plate["part"][1] / CELL_UNITS
        rect = (plate["middle"][0] - w / 2.0, plate["middle"][1] - h / 2.0, w, h)
        if any(sea[j, i] for i, j in rect_texels(rect, box, per) if 0 <= i < columns and 0 <= j < rows):
            faults.append(key)
    return sorted(faults, key=lambda k: (len(k), k))


def verify_dry_plates_sea(folder, expect, w=None):
    """No dry room's plate stands in the sea (sea_mask.bin, bake/land/sea.py): a ratchet at 0 (FIX.673)."""
    from bake.shared import sea_cells
    world = w.world() if w is not None else _read_json(os.path.join(folder, "world.json"))
    with open(os.path.join(folder, sea_cells.MASK_META), encoding="utf-8") as handle:
        meta = json.load(handle)
    plates = w.surface()["plates"] if w is not None else _read_json(os.path.join(folder, "surface.json"))["plates"]
    sea = sea_cells.read_sea_mask(folder, meta, meta["file"])
    faults = dry_plate_sea_faults(plates, sea, world["box"], sea_cells.mask_texels_per_cell(world))
    expect(not faults, "dry rooms' plates hold no sea: %d of %d do %s" % (len(faults), len(plates), faults[:8]), "dry_plates_sea", len(faults))


def gem_rim_faults(rows, plates, floors, rims):
    """FIX.688 R15 on the release: every drawn gem bed's side that drops more than the land between can ease (socket_fit.rim_sides(), the
    stage's one rule) is an owned cliff of a stone family in the census (`rims`: planes_faces.json abrupt_face_sides `rims`). Returns
    [(gem id, side, why)] of the sides that are not; [] on a correct world."""
    from bake.planes import abrupt_face
    from bake.sockets import socket_fit
    beds = socket_fit.rim_beds(rows)
    out = []
    for row in beds:
        for warn in socket_fit.rim_sides(row, beds, plates, floors):
            got = (rims or {}).get("%s:%s" % (row["id"], warn["side"]))
            if got is None:
                out.append((row["id"], warn["side"], "%.2f over %.2f not an owned face" % (warn["drop"], warn["gap"])))
            elif got[4] != abrupt_face.RIM_OWNER or (got[5] if len(got) > 5 else None) not in abrupt_face.STONE:
                out.append((row["id"], warn["side"], "owner %s family %s" % (got[4], got[5] if len(got) > 5 else None)))
    return out


def verify_gem_rims(folder, expect, w=None):
    """R15 on the release (gem_rim_faults()): read from surface.json, heights.json and planes_faces.json; nothing to say without beds."""
    from bake.sockets import socket_fit
    path = os.path.join(folder, "surface.json")
    if not os.path.exists(path):
        return
    doc = w.surface() if w is not None else _read_json(path)
    rows = (doc.get("sockets") or {}).get("list") or []
    if not socket_fit.rim_beds(rows):
        return
    heights_doc = w.heights() if w is not None else _read_json(os.path.join(folder, "heights.json"))
    floors = socket_fit.rim_floors(heights_doc.get("rooms"))
    faces = os.path.join(folder, "planes_faces.json")
    rims = {}
    if os.path.exists(faces):
        faces_doc = w.planes_faces() if w is not None else _read_json(faces)
        rims = (faces_doc.get("abrupt_face_sides") or {}).get("rims") or {}
    faults = gem_rim_faults(rows, doc.get("plates") or {}, floors, rims)
    expect(not faults, "gem beds' rim sides fit their grade or are owned stone cliffs: %d not %s" % (len(faults), faults[:4]), "gem_rims",
           len(faults))


def verify_landmarks(folder, expect, w=None):
    """The landmark registry's verdicts on this bake (FEAT.137, bake/tools/landmarks.py): each draft landmark that is not present is a note, a fault
    of an accepted one fails. Nothing to say, and nothing failing, with an empty or all-draft registry."""
    from bake.tools.landmarks import faults, world_verdicts
    report = world_verdicts(folder, loaded=w)
    rows = report["landmarks"]
    accepted, _draft = faults(rows)
    for row in rows:
        if row["status"] == "draft" and row["verdict"] not in ("present", "n/a"):
            first = next((f for f in row["facts"] if f["verdict"] not in ("present", "n/a")), row["facts"][0])
            say("note: %s draft: %s (%s %s)" % (row["id"], row["verdict"], first["kind"], first["got"]))
    count = report["counts"]
    expect(not accepted, "landmarks: %d accepted hold, %d not %s" % (count["accepted"] - len(accepted), len(accepted), accepted[:6]), "landmarks")


def refused_statements(folder, heights_doc=None):
    """Every hand statement the bake refused (heights.json `statements` with held False: no reason, an exit against it, off the land, a
    canyon body's ...), one line each naming its id, rooms and why: never silent (MAPEDIT.1312, HS.771/772 refused as "not on the land of the
    world frame" with nothing said). statement_faults() measures the floors; this says which statements the bake did not take at all."""
    if heights_doc is None:
        with open(os.path.join(folder, "heights.json")) as handle:
            heights_doc = json.load(handle)
    rows = heights_doc.get("statements") or []
    return ["refused: %s %s %s: %s" % (row.get("id"), row.get("kind"), ",".join(str(r) for r in row.get("rooms") or []), row.get("why") or "no reason given")
            for row in rows if row.get("held") is False]


STATEMENT_SHORT = 0.05


def laid_beds(folder, w=None):
    """FEAT.287: the gems' beds the bake laid (surface.json `sockets`), [] without any."""
    path = os.path.join(folder, "surface.json")
    if not os.path.exists(path):
        return []
    doc = w.surface() if w is not None else _read_json(path)
    rows = (doc.get("sockets") or {}).get("list") or []
    return [r for r in rows if r.get("laid") and r.get("centre") and r.get("half") and r.get("level") is not None]


def under_bed(bed, x, y):
    """Whether cell point (x, y) lies on the bed's footprint: `centre` in cells, `half` [east, north] units in the gem's frame, `turn` degrees
    counter clockwise (bake/sockets/socket_bed.py)."""
    from bake.sockets.socket_bed import CELL
    dx, dy = (x - float(bed["centre"][0])) * CELL, (y - float(bed["centre"][1])) * CELL
    t = math.radians(-float(bed.get("turn") or 0.0))
    ex, ny = dx * math.cos(t) - dy * math.sin(t), dx * math.sin(t) + dy * math.cos(t)
    from bake.sockets import socket_fit
    return bool(socket_fit.held_part(bed, ex, ny, float(bed["half"][0]), float(bed["half"][1])))


def statement_faults(folder, tolerance=STATEMENT_SHORT, loaded=None):
    """The hand's statements read back in a baked world (`folder`: heights.json, world.json, the fine grid): every `above` statement x at least
    `by` over y, every `level`/`share` group within STORY_LEVEL_TOLERANCE, every `at` floor at its height, every lake at its level (no higher
    than its lowest neighbour less its step), every hand summit's land at its height (the user, 2026-10-17: a hand statement outranks every
    automatic rule, so no later pass may undo one). Statements the bake refuses (no reason, an exit against them) are the bake's own report,
    not counted here. Returns (faults, held): lists of short strings."""
    if loaded is not None:
        doc = loaded.heights()
    else:
        with open(os.path.join(folder, "heights.json")) as handle:
            doc = json.load(handle)
    floors = {k: float(v["floor"]) for k, v in doc.get("rooms", {}).items()}
    floors.update({k: float(v["floor"]) for k, v in doc.get("fixed", {}).items()})
    faults, held = [], []
    for row in doc.get("statements") or []:
        if row.get("why") in ("no id", "duplicate id", "malformed", "no reason", "no such room", "statement_vs_exit", "storey", "no anchor") \
                or row.get("kind") == "ledge":
            continue
        ends = [floors.get(r) for r in row["rooms"]]
        if row["kind"] == "above":
            by = float(row["by_at_least"]) if row.get("by_at_least") is not None else STORY_STEP_DEFAULT
            got = ends[0] - ends[1] if None not in ends else row.get("got")
            most = row.get("by_at_most")
            ok = got is not None and got >= by - tolerance and (most is None or got <= float(most) + tolerance)
            text = "%s %s over %s by %.2f, wants %.2f%s" % (row["id"], row["rooms"][0], row["rooms"][1], got if got is not None else float("nan"), by,
                                                     "" if most is None else " to %.2f" % float(most))
        else:
            got = max(ends) - min(ends) if None not in ends else row.get("got")
            ok = got is not None and got <= STORY_LEVEL_TOLERANCE + tolerance
            text = "%s level within %.2f" % (row["id"], got if got is not None else float("nan"))
        (held if ok else faults).append(text)
    for row in doc.get("hand_floors") or []:
        if row.get("kind") == "top" and row.get("held"):
            here, near = floors.get(row["rooms"][0]), [floors[n] for n in row.get("neighbours") or [] if n in floors]
            ok = here is not None and near and here - max(near) >= float(row["by_at_least"]) - tolerance
            (held if ok else faults).append("%s %s a top: %s over its highest neighbour %s, wants %.2f" % (
                row["id"], row["rooms"][0], here, max(near) if near else None, float(row["by_at_least"])))
            continue
        if row.get("kind") == "at" and row.get("held"):
            got = floors.get(row["rooms"][0])
            ok = got is not None and abs(got - float(row["height"])) <= tolerance
            (held if ok else faults).append("%s %s at %s, wants %.2f" % (row["id"], row["rooms"][0], got, float(row["height"])))
        elif row.get("kind") == "lake" and row.get("held"):
            level = [floors.get(r) for r in row["rooms"]]
            near = [floors[r] for r in row.get("neighbours") or [] if r in floors]
            step = next((float(l.get("step", 2.0)) for l in read_land_extras().get("lakes") or [] if l.get("id") == row["id"]), 2.0)
            ok = None not in level and max(level) - min(level) <= tolerance and (not near or max(level) <= min(near) - step + tolerance) \
                and all(floors.get(s, math.inf) >= max(level) - tolerance for s in row.get("shore") or [])
            (held if ok else faults).append("%s lake at %s, neighbours from %s" % (row["id"], level[:1], min(near) if near else None))
        elif row.get("kind") == "kept" and row.get("held") is False:
            faults.append("%s %s: %s" % (row["id"], row.get("rooms"), row.get("why")))
    from bake.land import horns as horns_
    hand_horns = horns_.read_hand_horns()
    summits = read_hand_summits()
    if summits or hand_horns:
        world = loaded.world() if loaded is not None else _read_json(os.path.join(folder, "world.json"))
        fine = (loaded.fine() if loaded is not None else read_fine_grid(folder, world)).astype(np.float32)
        beds = laid_beds(folder, loaded)
        for summit in summits:
            got = ground_at(fine, world["box"], float(summit["at"][0]), float(summit["at"][1]))
            bed = next((b for b in beds if under_bed(b, float(summit["at"][0]), float(summit["at"][1]))), None)
            if bed is not None:
                ok = abs(got - float(bed["level"])) <= tolerance
                (held if ok else faults).append("%s summit under %s at %.2f, its bed %.2f" % (summit["id"], bed["id"], got, float(bed["level"])))
                continue
            ok = got >= float(summit["height"]) - tolerance
            (held if ok else faults).append("%s summit at %.2f, wants %.2f" % (summit["id"], got, float(summit["height"])))
        floors = {k: float(r["floor"]) for k, r in doc["rooms"].items() if "floor" in r}
        plates = (loaded.surface()["plates"] if loaded is not None else _read_json(os.path.join(folder, "surface.json"))["plates"]) if os.path.exists(os.path.join(folder, "surface.json")) else {}
        cells = {(int(round(p["c"][0])), int(round(p["c"][1]))) for p in plates.values() if "c" in p}
        land_ = loaded.landform() if loaded is not None else landform_field.load(folder)
        for row in hand_horns:
            got = horns_.land_census(fine, world["box"], FINE, row, floors, cells)
            if got is None:
                continue
            ok = got["summit"] >= float(row["height"]) - tolerance and not got["extra_tops"]
            (held if ok else faults).append("%s horn: summit %.2f (wants %.2f), %d other tops %s, aretes sharp %d of %d" % (
                row["id"], got["summit"], float(row["height"]), got["extra_tops"], got["extra_at"][:3], got["sharp"], got["samples"]))
            from bake.shared.grid import limits
            places = {k: (float(p["c"][0]), float(p["c"][1])) for k, p in plates.items() if "c" in p}
            for ok, text in horns_.shape_checks(row, fine, world["box"], FINE, floors, places, limits()["climb_max"], land_.saddles):
                (held if ok else faults).append(text)
    return faults, held


def deck_end_faults(heights, step=STEP_MAX, tolerance=STATEMENT_SHORT):
    """bridge.deck_end's read-back (FIX.798 step 5): every (deck, bank) pair settle.bank_steps() held (heights.json `deck_ends.pairs`) read
    against the floors the bake wrote last (`fixed` for the deck, `rooms` for the bank), so a later pass that moves a bank or a deck past a
    walkable step of the other is a line here. A pair the rule listed (`deck_ends.unmet`: a built bank, a deathtrap, two decks too far apart)
    is not counted; a pair whose floors the bake no longer writes is unread. Returns (faults [(deck, bank, gap)], held, unread)."""
    record = heights.get("deck_ends") or {}
    listed = {(str(row["deck"]), str(row["bank"])) for row in record.get("unmet") or ()}
    floors = {k: float(v["floor"]) for k, v in (heights.get("rooms") or {}).items() if "floor" in v}
    decks = {k: float(v["floor"]) for k, v in (heights.get("fixed") or {}).items() if "floor" in v}
    faults, held, unread = [], 0, 0
    for deck, bank in record.get("pairs") or ():
        deck, bank = str(deck), str(bank)
        if (deck, bank) in listed:
            continue
        if deck not in decks or bank not in floors:
            unread += 1
            continue
        gap = deck_end_gap(decks[deck], floors[bank], step, tolerance)
        if gap is not None:
            faults.append((deck, bank, round(gap, 2)))
        else:
            held += 1
    return faults, held, unread


def deck_side_faults(heights, step=STEP_MAX, tolerance=STATEMENT_SHORT):
    """The sides a moved bank left level (heights.json `deck_ends.sides`, settle.moved_bank_sides()) read against the floors the bake wrote
    last: a side more than a walkable step apart now is a cliff the move or a later pass made, unless a hand statement of a kind that asks
    for a height (not `level`, not `share`) names both rooms. A side whose floors the bake no longer writes is unread.
    Returns (faults [(bank, other, gap)], held, unread, excepted)."""
    floors = {k: float(v["floor"]) for k, v in (heights.get("rooms") or {}).items() if "floor" in v}
    floors.update({k: float(v["floor"]) for k, v in (heights.get("fixed") or {}).items() if "floor" in v})
    asked = [set(map(str, row.get("rooms") or ())) for row in heights.get("statements") or () if row.get("kind") not in ("level", "share")]
    faults, held, unread, excepted = [], 0, 0, 0
    for bank, other in (heights.get("deck_ends") or {}).get("sides") or ():
        bank, other = str(bank), str(other)
        if bank not in floors or other not in floors:
            unread += 1
            continue
        gap = floors[other] - floors[bank]
        if abs(gap) <= step + tolerance:
            held += 1
        elif any(bank in rooms and other in rooms for rooms in asked):
            excepted += 1
        else:
            faults.append((bank, other, round(gap, 2)))
    return faults, held, unread, excepted


def deck_passage_faults(heights, water, slack=1e-3):
    """bridge.passage's read-back (FIX.462): every deck over water in the floors the bake wrote last (heights.json `fixed`: a bridge with
    `river`, held or not, its arch added; a deck that is its river's own cell, `over` the rooms of water it leads to) read against the
    water.json levels of its water (a room's reach's level, else its floor): the crown's top stands at passage_floor() of the highest at
    least. A vessel afloat (water.json `vessels`) rides its water. Returns [(deck, underside's clearance over the water)] of the decks short."""
    levels = {r["id"]: float(r["level"]) for r in water.get("reaches") or ()}
    reach_of = water.get("rooms") or {}
    rooms = heights.get("rooms") or {}
    vessels = {str(v) for v in water.get("vessels") or ()}
    faults = []
    for deck, entry in sorted((heights.get("fixed") or {}).items(), key=lambda kv: int(kv[0])):
        if deck in vessels or "floor" not in entry:
            continue
        under = [entry["river"]] if entry.get("river") else list(entry.get("over") or ())
        surfaces = [levels.get(reach_of.get(str(r)), (rooms.get(str(r)) or {}).get("floor")) for r in under]
        surfaces = [float(v) for v in surfaces if v is not None]
        if not surfaces:
            continue
        top = float(entry["floor"]) + float(entry.get("arch") or 0.0)
        if top < passage_floor(max(surfaces)) - slack:
            faults.append((deck, round(top - DECK_UNDERSIDE - max(surfaces), 3)))
    return faults


def verify_deck_passage(heights, water, expect):
    """deck_passage_faults() as a rule check: each deck short of its passage is a defect."""
    faults = deck_passage_faults(heights, water)
    expect(not faults, "deck passage: every deck over water clears it under its crown (passage_floor()): %d short %s" % (len(faults), faults[:8]),
           "deck_passage", len(faults))


def verify_deck_headroom(heights, rooms, expect, hang_of=None):
    """headroom_faults() as a rule check: each fixed bridge drawn as a model whose underside leaves under MODEL_CLEAR over the room
    below it is a defect (FIX.1686)."""
    if hang_of is None:
        hang_of = model_hang(os.path.join(PROJECT, "data", "props", "bridges.json"), keyed_table.path_of(keyed_table.PIECES))
    below = down_of({str(r.id): {"exits": [(e.dir, e.to, e.flags) for e in r.exits]} for r in rooms})
    floor_of = {rid: float(row["floor"]) for rid, row in (heights.get("rooms") or {}).items() if "floor" in row}
    faults = headroom_faults(heights.get("fixed") or {}, below, floor_of, hang_of)
    expect(not faults, "deck headroom: every bridge drawn as a model leaves MODEL_CLEAR under its underside over the room below: %d short %s" % (len(faults), faults[:8]),
           "deck_headroom", len(faults))
    left = sorted(bid for bid in MODEL_KEPT if bid in (heights.get("fixed") or {}))
    expect.note("deck_headroom_kept", "deck headroom: %d bridges kept low by a stated reason %s" % (len(left), left), kept=left)


def verify_aloft_decks(heights, rooms, fine, world, expect):
    """aloft_deck.faults() as a rule check: each deck up a tree under UNDER_CLEAR over the highest land under its rect or under CLIMB_RISE_LEAST
    over a room its ladder comes up from, read from the finished heights.json, the map's exits (`rooms`) and height_fine.bin, is a defect."""
    floors = {room: row["floor"] for room, row in (heights.get("rooms") or {}).items()}
    faults = aloft_deck.faults(heights.get("fixed") or {}, rooms, floors, fine, world["box"])
    expect(not faults, "aloft decks: every deck up a tree stands %.1f over the highest land under its rect and %.1f over its ladder's foot: %d short %s" % (
        aloft_deck.UNDER_CLEAR, aloft_deck.CLIMB_RISE_LEAST, len(faults), faults[:8]), "aloft_decks", len(faults))


def verify_deck_ends(heights, expect):
    """deck_end_faults() as a count (data/count_bands.json `deck_ends`): a pair off the step and a pair whose floors the bake no longer
    writes both count; a heights.json without the record fails (`deck_ends_record`)."""
    expect("deck_ends" in heights, "heights.json records the deck ends settle.bank_steps() held", "deck_ends_record")
    faults, held, unread = deck_end_faults(heights)
    faults.sort(key=lambda row: -abs(row[2]))
    expect.count("deck_ends", len(faults) + unread, "deck ends: every bridge's end within %.1f of its bank's floor: %d held, %d off %s, %d unread" % (
        STEP_MAX, held, len(faults), faults[:6], unread))
    if "sides" not in (heights.get("deck_ends") or {}):
        expect.note("deck_end_sides", "deck ends: not checked, a heights.json without the banks' sides", held=0, cliffs=0, checked=False)
        return
    sides, kept, unread_sides, excepted = deck_side_faults(heights)
    sides.sort(key=lambda row: -abs(row[2]))
    expect.note("deck_end_sides", "deck ends: a moved bank's level sides stay within %.1f: %d held, %d cliffs %s, %d unread, %d excepted by a statement" % (
        STEP_MAX, kept, len(sides), sides, unread_sides, excepted), held=kept, cliffs=len(sides), unread=unread_sides, excepted=excepted, checked=True)


def guarantee_faults(folder, tolerance=STATEMENT_SHORT, heights_doc=None):
    """room.floor's read-back (docs/contracts/facts.json, Fable's review 2026-12-03): every bound the heights' story gave (heights.json
    story.guarantees, bake/land/story.py story_enforce(): [kind, upper, lower, need]) read back from the floors the bake wrote last. A bound is
    held where upper stands at least `need` over lower (a `kept_step`: within `need` of each other), `tolerance` short at most. One check
    for every pass that gives a floor a guarantee, so that a later pass undoing an earlier one is a line here, not a smoke two packages
    later (FIX.533, FIX.607, FIX.618, FIX.366 are kinds of this list). Returns {kind: (held, [broken lines])}; {} for a bake whose story
    recorded none."""
    if heights_doc is None:
        with open(os.path.join(folder, "heights.json")) as handle:
            heights_doc = json.load(handle)
    doc = heights_doc
    floors = {k: float(v["floor"]) for k, v in doc.get("rooms", {}).items() if "floor" in v}
    floors.update({k: float(v["floor"]) for k, v in doc.get("fixed", {}).items() if "floor" in v})
    out = {}
    for kind, upper, lower, need in (doc.get("story") or {}).get("guarantees") or ():
        if upper not in floors or lower not in floors:
            continue
        got = floors[upper] - floors[lower]
        ok = abs(got) <= float(need) + tolerance if kind == "kept_step" else got >= float(need) - tolerance
        held, broken = out.setdefault(kind, [0, []])
        if ok:
            out[kind][0] += 1
        else:
            broken.append("%s %s-%s %.2f, %s %.2f" % (kind, upper, lower, got, "within" if kind == "kept_step" else "wants", float(need)))
    return {kind: (held, broken) for kind, (held, broken) in sorted(out.items())}


def verify_summit_floors(land, heights, expect):
    rows = landform_field.summit_floors(land, heights["rooms"])
    outside = [i for i, row in rows.items() if row.get("why") == "no ground floor"]
    unmet = {i: row for i, row in rows.items() if not row["met"] and row["why"] != "no ground floor"}
    counts = {}
    for row in unmet.values():
        why = row["why"]
        counts[why] = counts.get(why, 0) + 1
    total = len(rows) - len(outside)
    met = total - len(unmet)
    expect.note("summit_floors", f"summit floors: {met} of {total} met, remaining by reason {counts}, {len(outside)} outside ground",
                met=met, reasons=counts, unmet=unmet, outside=outside)


def verify_guarantees(folder, expect, w=None):
    """The bounds of guarantee_faults() as notes, kind by kind (a list, not a red: the hand's statements are the red,
    statement_faults()); its counts go into the verify report."""
    for kind, (held, broken) in guarantee_faults(folder, heights_doc=w.heights() if w is not None else None).items():
        expect.note("guarantees", "%s: %d held, %d broken by a later pass %s" % (kind, held, len(broken), broken[:4]), kind=kind,
                    held=held, broken=len(broken))


def storey_seat_faults(heights):
    from bake.inputs.spaces import drawn_floors
    seats = heights["storey_seats"]
    storeys, floors = stacked_storeys(heights["rooms"]), drawn_floors(heights["rooms"], fixed=heights.get("fixed"))
    held, faults = 0, []
    for room, over in seats["over"].items():
        seat = storey_seat(room, storeys, over, floors) if room in storeys else None
        if seat is None:
            continue
        off = floors[room] - seat
        by_a_way = abs(abs(off) - STORY_CAP) <= STORY_TOLERANCE or any(
            abs(floors[upper] - floors[lower] - need) <= STORY_TOLERANCE for upper, lower, need, _exit in seats["ways"] if room in (upper, lower))
        if abs(off) <= STORY_TOLERANCE or by_a_way:
            held += 1
        else:
            faults.append("%s %.2f off its seat over %s" % (room, off, "/".join(over)))
    return held, faults


def verify_storey_seats(heights, expect):
    if "storey_seats" not in heights:
        return
    held, faults = storey_seat_faults(heights)
    expect(not faults, "stacked rooms a storey off the floor under them, or moved by a way: %d held, %d off %s" % (held, len(faults), faults[:6]),
           "storey_seats", len(faults))


def verify_planes_tiles(folder, expect, w=None):
    """The planes stage's tiles as its run recorded them (planes_faces.json, bake/planes/planes_guard.py): every tile solved, none keeping the land
    it had (FIX.291: the 2026-10-25 trial's 13 failed tiles, which this verify passed over). Nothing where the run kept no record."""
    from bake.planes.planes_guard import tiles_status
    path = os.path.join(folder, "planes_faces.json")
    if not os.path.exists(path):
        return
    status = tiles_status(w.planes_faces() if w is not None else _read_json(path))
    if status is None:
        return
    solved, failed = status
    expect(not failed, "planes tiles: %d solved, %d failed (kept the land they had) %s" % (solved, len(failed), failed[:12]), "planes_tiles")


def verify_far_levels(folder, expect, store_file=None):
    from bake.far import far_levels_file as flf
    from bake.far import far_packed
    from bake.shared import tile_pieces
    from bake.shared.store import store_path
    present = os.path.exists(os.path.join(folder, flf.PART_NAME % 0))
    expect(present, "far levels: no %s: the game draws open sea past the near levels (python3 -m bake.far.far_levels RELEASE)" % (flf.PART_NAME % 0), "far_levels")
    if not present:
        return
    _levels, blobs = flf.read(folder)
    path = store_file or store_path()
    kind = "%s.tile" % far_packed.PACKED
    astray = [flf.tile_name(key) for key in sorted(blobs) if tile_pieces.read_piece(path, kind, flf.tile_name(key)) != blobs[key]]
    expect(not astray, "far levels: %d tiles, %d not the store's %s pieces %s" % (len(blobs), len(astray), kind, astray[:8]), "far_levels")


def verify_land_place(folder, expect, store_file=None):
    from bake.far import land_place_check, land_place_file
    from bake.shared.store import Store, store_path
    present = os.path.exists(os.path.join(folder, land_place_file.NAME))
    expect(present, "place pictures: no %s: the near land has no pictures (python3 -m bake.far.land_place RELEASE)" % land_place_file.NAME, "land_place")
    if not present:
        return
    store = Store(store_file or store_path(), create=False)
    try:
        doc, found = land_place_check.faults(folder, store)
    finally:
        store.close()
    told = {"store": "tiles are not the store's pieces", "ways": "tiles hold other ways than the paint", "pairs": "secret walks' patches are not the paint's",
            "lines": "lines between two tiles differ by more than a step"}
    for name, rows in found.items():
        expect(not rows, "place pictures: %d tiles, %d %s %s" % (len(doc.tiles), len(rows), told[name], rows[:8]), "land_place")


def verify_canyon_exits(folder, expect, w=None):
    """No exit crosses a canyon's wall (FEAT.227 R2, the design's C12): the planes stage's tiles count the held wall and lip points left on
    an exit's walk tube (planes_faces.json `canyons.crossing`, bake/planes/canyon_planes.py settle()); a walk out of a body is a notch. Nothing
    where the run kept no record."""
    path = os.path.join(folder, "planes_faces.json")
    if not os.path.exists(path):
        return
    canyons = (w.planes_faces() if w is not None else _read_json(path)).get("canyons")
    if canyons is None:
        return
    expect(not canyons.get("crossing"), "canyon walls: %d held wall points on exits' tubes, %d notches cut, %d bodies drawn" % (
        canyons.get("crossing", 0), canyons.get("notches", 0), canyons.get("bodies", 0)), "canyon_exits")


def verify_water_verdict(folder, expect, sheets=None, w=None):
    """The water's rules on the shipped final land (bake/water/water_verdict.py R1-R8), as notes only in this stage (water track S1): the counts
    are a report and no threshold; a later stage turns each rule into an `expect`."""
    from bake.water import water_verdict
    if not all(os.path.exists(os.path.join(folder, name)) for name in ("water.json", "water.bin", "surface.json", "heights.json")):
        return
    if w is not None:
        world, surface, doc = w.world(), w.surface(), w.water()
        loaded = {"doors": (world.get("doors") or {}).get("list") or [], "land": w.fine(), "labels": w.labels(), "box": world["box"],
                  "plates": surface["plates"], "open_water": (surface.get("features") or {}).get("open_water") or [],
                  "heights": w.heights(), "doc": doc, "levels": water_verdict.reach_levels(doc)}
        found = water_verdict.faults(loaded, sheets)
    else:
        found = water_verdict.faults(folder, sheets)
    say("note: water rules on the final land: " + ", ".join("%s %d" % kv for kv in water_verdict.counts(found).items()))
    runs, corners = found["R3"]["runs"], found["R3"]["corners"]
    expect(not runs and not corners, "water outlines: %d straight runs on cell lines, %d square corners %s" % (len(runs), len(corners), (runs[:4], corners[:4])), "water_outlines")


def verify_open_sides(folder, fine, world, expect, w=None):
    """The open-water sides of the rooms of water (D3, surface.json features.open_water: sea_sides_hand.json open_sea, land_hand.json
    open_water_sides) hold no land over the room's water along the side (bake/side_plan/open_sides.py): no strip of land between a room of the
    Gulf of Lhun and the sea (the user, 2026-10-24)."""
    from bake.side_plan.open_sides import open_side_faults
    surface = w.surface(world["surface"]["document"]) if w is not None else _read_json(os.path.join(folder, world["surface"]["document"]))
    sides = (surface.get("features") or {}).get("open_water") or []
    vacated = (w.heights() if w is not None else _read_json(os.path.join(folder, "heights.json"))).get("vacated") or []
    bad = open_side_faults(fine, world["box"], surface["plates"], sides, FINE, vacated=vacated)
    expect(not bad, "open-water sides: no land over the room's water along %d sides, %d with some %s" % (len(sides), len(bad), bad[:6]), "open_sides")
    from bake.water.bridges_under import NO_READING, under_decks
    runs = w.runs() if w is not None else read_runs(folder)
    wet = w.wet() if w is not None else (None if runs is None else runs_mask(runs, fine.shape))
    cut_bridges = {str(g["bridge"]) for g in (surface.get("features") or {}).get("gorges") or []}
    found, covered, others = under_decks(fine, wet, world["box"], surface["plates"], cut_bridges, FINE)
    over_nothing = [b for b in covered if found.get(b) is None]
    expect(not over_nothing, "bridges: water or a cut under the deck of %d the rule covers, %d over nothing %s" % (
        len(covered), len(over_nothing), over_nothing), "bridges_under")
    bare = [b for b in others if found.get(b) is None]
    say("note: %d bridges over nothing that no rule covers (no water beside, no word of a cut or of water spanned):" % len(bare))
    for b in bare:
        say("  %s: %s" % (b, NO_READING.get(b, "no reading yet: the hand's")))
    from bake.water.bridges_under import DECK_CLEAR, deck_ground_faults
    near_decks, over_decks = deck_ground_faults(fine, wet, world["box"], surface["plates"], FINE)
    expect(not near_decks, "bridges: the land of every deck's cell at least %.2f under its top, %d not %s" % (
        DECK_CLEAR, len(near_decks), sorted(near_decks.items(), key=lambda kv: int(kv[0]))[:8]), "deck_clear")
    if over_decks:
        say("note: %d decks with land over them (points, the most): %s" % (len(over_decks), sorted(over_decks.items(), key=lambda kv: int(kv[0]))))
    water_spec = world["surface"].get("water") or {}
    water_file = water_spec.get("file", "water.json")
    if os.path.exists(os.path.join(folder, water_file)):
        water_doc = w.water() if w is not None and water_file == "water.json" else _read_json(os.path.join(folder, water_file))
        checks = water_doc.get("checks") or {}
        reach_count = len(water_doc.get("reaches") or [])
        expect.count("water_reaches", reach_count, "water: %d reaches" % reach_count)
        expect(checks.get("water_points_not_under_level", 0) == 0, "water: %s water points not under their level" % checks.get("water_points_not_under_level"),
               "water_level")
        dry = checks.get("dry_points_beside_water_under_its_level", 0)
        expect.count("water_dry_beside", dry, "water: %s dry points beside water under its level" % dry)
        if runs is not None:
            expect(len(runs) == (water_spec.get("runs_count", len(runs))), "water: water.bin holds %d runs, world.json says %s" % (len(runs), water_spec.get("runs_count")), "water_runs")
            expect(bool(((runs[:, 3] >= 1) & (runs[:, 3] <= reach_count)).all()), "water: every run names a reach 1..%d" % reach_count, "water_run_reaches")
        if "sea_rooms_not_at_sea" in checks:
            off = checks["sea_rooms_not_at_sea"]
            expect(not off, "the sea's water: %d reaches at the sea's level, %d rooms of the sea not in one %s" % (
                checks.get("sea_reaches", 0), len(off), off[:6]), "sea_rooms")


def verify_held(folder, fine, expect, sheets=None, w=None):
    """--verify's numbers of the room graph held over the land solved apart (bake/held_over_drops.py; FIX.266, FIX.267): no built floor
    plate a cell's width over the land beside it, no room of water drawn a storey under its level by another water body's sheet. The
    nearer cases are listed for the hand."""
    from bake import held_over_drops as hod
    world = w.world() if w is not None else _read_json(os.path.join(folder, "world.json"))
    plates = w.surface(world["surface"]["document"])["plates"] if w is not None else _read_json(os.path.join(folder, world["surface"]["document"]))["plates"]
    a, b, bad_a, bad_b = hod.faults(folder, fine, world["box"], plates, sheets)
    for r in a[:12]:
        say("      floor plate %s at %.2f over the land beside it (w/e/s/n) %s" % (r["room"], r["f"], r["drops"]))
    for r in b[:12]:
        say("      room of water %s drawn %.2f under its level %.2f%s" % (r["room"], r["under"], r["level"], " (another body's water)" if r["other_body"] else ""))
    expect(not bad_a, "built floor plates: none %.0f or more over the land beside it (%d over %.0f listed): %s" % (
        hod.PLATE_FAIL, len(a), hod.PLATE_DROP, [(r["room"], r["deepest"]) for r in bad_a[:6]]), "held_plates")
    expect(not bad_b, "rooms of water: none drawn %.0f or more under its level by another water body's sheet (%d over %.0f listed): %s" % (
        hod.SHEET_FAIL, len(b), hod.SHEET_UNDER, [(r["room"], r["under"]) for r in bad_b[:6]]), "held_sheets")


def surfaced_rooms(folder, w=None):
    from bake.layout.land_layout import surfaced_record
    from bake.layout_py.world_surface import WorldRows
    from bake.shared import game_file
    if w is not None:
        got = w.layout_grounds()
        return set() if got is None else got[1]
    path = os.path.join(folder, "layout.var")
    if not os.path.exists(path):
        return set()
    doc = game_file.read_file(path)
    rows = WorldRows.from_doc(doc, path, ("grounds",))
    return {room for room in doc["tables"]["grounds"]["index"] if surfaced_record(rows.row("grounds", room))}


def path_climbs(folder, w=None):
    from bake.layout_py.world_surface import WorldRows
    from bake.shared import game_file
    if w is not None:
        got = w.layout_grounds()
        return [] if got is None else got[0]
    path = os.path.join(folder, "layout.var")
    if not os.path.exists(path):
        return []
    doc = game_file.read_file(path)
    rows = WorldRows.from_doc(doc, path, ("grounds",))

    def points(flat):
        return way_records.Packed(tuple(flat[i:i + 3]) for i in range(0, len(flat), 3))

    found = []
    for room in sorted(doc["tables"]["grounds"]["index"]):
        for climb in rows.row("grounds", room).get("pc") or []:
            way = dict(climb["way"], profile=points(climb["way"]["profile"]))
            if "course" in way:
                way["course"] = points(way["course"])
            if "legs" in way:
                way["legs"] = [points(leg) for leg in way["legs"]]
            found.append(("%s|%s at %s" % (climb["from"], climb["to"], room), way))
    return found


def water_ends(way, water):
    """{end of the way: the level it stands at} of a way between two waters of different levels, whose ends leave the water at its surface
    (bake/ways/ground_ends.py over_the_water()); empty of every other way."""
    rooms = water.get("rooms") or {}
    reaches = [rooms.get(str(way.get(end))) for end in ("lo", "hi")]
    if None in reaches or reaches[0] == reaches[1]:
        return {}
    levels = {r["id"]: float(r["level"]) for r in water.get("reaches") or ()}
    return {tuple(way[end]): levels[reach] for end, reach in zip(("a", "b"), reaches, strict=True)}


def verify_ground_ways(folder, fine, world, expect, water=None, w=None):
    from bake.shared import land_samples
    from bake.shared.grid import CELL_UNITS
    from bake.ways import ground_between, ledge_course
    path = way_records.path_in(folder)
    if not os.path.exists(path):
        return
    cuts, box = (w.cuts() if w is not None else land_samples.load_cuts(folder)), world["box"]

    def ground(points):
        arr = np.asarray(points, np.float64)
        return land_samples.sample_drawn_many(fine, cuts, box, arr[:, 0] / CELL_UNITS, -arr[:, 2] / CELL_UNITS)

    def at(x, z):
        return land_samples.sample_drawn(fine, cuts, box, x / CELL_UNITS, -z / CELL_UNITS)

    seen, off, broken, stray, without, drawn = set(), [], [], [], [], 0
    ways_doc = w.ways() if w is not None else way_records.read(path)
    ways = [way_records.ground_way(end) for _room, _direction, end in way_records.ends(ways_doc)]
    keyed = [("|".join(sorted((str(way.get("lo")), str(way.get("hi"))))), way) for way in ways if way]
    climbs = path_climbs(folder, w)
    for key, way in keyed + climbs:
        if not way.get("land") or key in seen:
            continue
        seen.add(key)
        stages = way.get("stages") or []
        points = []
        for i, (a, b) in enumerate(stages):
            if i == 0 or tuple(stages[i - 1][1]) != tuple(a):
                points.append(a)
            if i == len(stages) - 1 or tuple(stages[i + 1][0]) != tuple(b):
                points.append(b)
        if way.get("piece") == "ledge":
            course = way.get("course") or []
            drawn += 1
            legs = way.get("legs") or []
            doors = {tuple(way["profile"][0]), tuple(way["profile"][-1])}
            if not ledge_course.holds(at, course, legs, 0.01) or {tuple(leg[0]) for leg in legs} != doors:
                broken.append(key)
            ends = [tuple(course[0]), tuple(course[-1])] if course else []
            levels = water_ends(way, water or {})
            wet = [p for p in ends if p in levels and abs(p[1] - levels[p]) <= 0.01 and at(p[0], p[2]) <= p[1]]
            points += [p for p in ends if p not in wet]
        elif way.get("course") or way.get("legs"):
            stray.append((key, way.get("piece")))
        elif way.get("chosen_by") == ground_between.NO_COURSE:
            without.append(key)
        if points:
            worst = float(np.max(np.abs(np.asarray([p[1] for p in points], np.float64) - ground(points))))
            if worst > 0.01:
                off.append((round(worst, 3), key, way.get("piece")))
    off.sort(reverse=True)
    expect(not off and not broken and not stray, "ground ways on the shipped land: %d ways, %d climbs of steep paths among them, %d ledges drawn, %d ladders where the face holds no course %s; "
           "%d off the land by more than 0.01 %s; %d ledges not whole, not against their face or not walked to from both ends %s; "
           "%d other pieces that carry a ledge's course or legs %s" % (
               len(seen), sum(key in seen for key, _way in climbs), drawn, len(without), sorted(without), len(off), off[:8], len(broken), broken[:8], len(stray), stray[:8]),
           "ground_ways", len(off) + len(broken) + len(stray))


def verify_ground(folder, expect, w=None):
    """--verify's ground censuses (bake/tools/ground_census.py, B7): peaks on the walk of an exit on the level, land over a floor inside a
    stand area (a canyon's walls apart), and the seams of a floor (a cut of the land or a hollow inside a room's core). Counting rows
    whose ceilings only fall (data/count_bands.json ground_*): the doorways (bake/edges/doorways.py) hold the walks."""
    from bake.tools import ground_census as gc
    if w is not None:
        world, fine, rooms = w.world(), w.fine(), w.heights()["rooms"]
        exits = gc.level_exits(w.edges().get("edges") or []) if os.path.exists(os.path.join(folder, "edges.json.gz")) else []
        portals = {(str(d["room"]), gc.LONG.get(d.get("side"), "")) for d in (world.get("doors") or {}).get("list") or []}
        surface = world.get("surface") or {}
        plates, box = (w.surface().get("plates") or {}, world["box"]) if surface.get("document") and os.path.exists(os.path.join(folder, surface["document"])) else ({}, None)
        water_doc = w.water()
        water = {str(rid): water_doc["reaches"][reach - 1].get("kind") == "river" for rid, reach in (water_doc.get("rooms") or {}).items()} if water_doc else {}
        cuts, wet = w.cuts(), w.water_wet()
    else:
        fine, rooms, exits, portals = gc.read_world(folder)
        plates, box = gc.read_plates(folder)
        water, cuts, wet = gc.read_water(folder), gc.read_cuts(folder), gc.read_wet(folder, fine)
    walks = gc.spikes(fine, rooms, exits, portals)
    stand = [r for r in gc.stand_intrusions(fine, rooms, plates=plates, box=box, water=water) if not r["canyon"]]
    seams = gc.floor_seams(fine, rooms, cuts, plates=plates, box=box, wet=wet)
    for name, rows in (("walk peak", walks), ("stand", stand), ("seam", seams)):
        for r in rows[:6]:
            say("      %s %s" % (name, r))
    expect.count("ground_walk_peaks", len(walks), "ground: exits on the level whose walk holds land over %.0f above both floors: %d" % (gc.RISE, len(walks)))
    expect.count("ground_stand", len(stand), "ground: rooms with land over %.0f above the floor inside their stand area (no canyon): %d" % (gc.RISE, len(stand)))
    expect.count("ground_seams", len(seams), "ground: rooms whose floor holds a cut of the land or a hollow over %.1f: %d" % (gc.UNDER, len(seams)))


def verify_layout_pieces(folder, expect, exported=False, w=None, pieces=None):
    from bake.shared import piece_runner
    from bake.tools import layout_pieces
    if not os.path.exists(os.path.join(folder, "edges.json.gz")):
        return
    if w is not None:
        coords = {room.id: (room.x, room.y, room.z) for room in w.rooms()}
        has_store = pieces is not None and getattr(pieces, "d", None) is not None and getattr(pieces.d, "store", None) is not None
        store = pieces.d.store if has_store and not piece_runner.in_worker() else None
        store_file = pieces.d.store.path if has_store and piece_runner.in_worker() else None
        found = layout_pieces.of_folder(folder, store_file=store_file, edges=w.edges(), coords=coords, store=store)
    else:
        found = layout_pieces.of_folder(folder)
    if found is None and not exported:
        say("      layout_pieces: this folder's layout.var is not the export of the store's pieces (not compared)")
        return
    apart = found is None
    rows = found or []
    for row in rows[:6]:
        say("      %s %s: the room steps %s, the game %s" % row)
    told = "layout.var is not the export of this checkout's store (python3 -m bake.layout.transform_layout export writes it)" if apart else \
        "%d rooms differ %s" % (len(rows), [r[0] for r in rows[:8]])
    expect(not apart and not rows, "the room steps decided on the layout the game lays: %s" % told, "layout_pieces", 1 if apart else len(rows))


def verify_seats(folder, expect, w=None):
    """--verify's seat census (bake/tools/seat_census.py, B3 + B11): every model standing on the land at a way (cave mouth frame, building front)
    measured for its sill, size, footing and door. Counting rows whose ceilings only fall (data/count_bands.json seat_*)."""
    from bake.tools import seat_census as sc
    from bake.shared.world_io import as_folder
    if not as_folder(folder).exists("mouth_seats.json"):
        say("      seats: no mouth_seats.json in this world (not measured)")
        return
    if w is not None:
        loaded = {"seats": w.mouth_seats(), "world": w.world(), "surface": w.surface(), "fine": w.fine(),
                  "wet_all": w.water_wet(), "water": w.water(), "edges": w.edges()}
        rows, _unmeasured = sc.census(folder, loaded=loaded)
    else:
        rows, _unmeasured = sc.census(folder)
    got = sc.counts(rows)
    for name in sc.CLASSES:
        for r in [r for r in rows if r["class"] == name and r["flag"]][:4]:
            say("      seat %s %s %s: %s" % (name, r["key"], r["model"], r["note"]))
    expect.count("seat_sill", got["sill"], "seats: way-in openings whose border is off the floor or the land at their front: %d" % got["sill"])
    expect.count("seat_size", got["size"], "seats: openings taller than the face behind or wider than their side: %d" % got["size"])
    expect.count("seat_reuse", got["reuse"], "seats: model ids on more than %d unrelated ways: %d" % (sc.REUSE, got["reuse"]))
    expect.count("seat_under", got["under"], "seats: models over water, a drop or burying their door: %d" % got["under"])
    expect.count("seat_door", got["door"], "seats: building fronts whose door is over %.1f from the room side: %d" % (sc.DOOR, got["door"]))
    expect.count("seat_unseated", got["unseated"], "seats: ways in with a mouth value and no seat, frame or reason: %d" % got["unseated"])
    unrecorded = wayin_unrecorded(folder, w)
    for key in unrecorded[:4]:
        say("      way in with no drawn row: %s" % key)
    expect.count("wayin_unrecorded", len(unrecorded), "seats: two-way Portal's ways in with no row in mouth_seats.json drawn: %d" % len(unrecorded))


def wayin_unrecorded(folder, w=None):
    """The keys of every DRAWN edge (edges.json.gz) with an exit both ways that mouth_seats.json `drawn` has no row for on either face, sorted.
    A one-way DRAWN edge has no way-in face."""
    import gzip
    edges_path, seats_path = os.path.join(folder, "edges.json.gz"), os.path.join(folder, "mouth_seats.json")
    if not (os.path.exists(edges_path) and os.path.exists(seats_path)):
        return []
    if w is not None:
        rows = w.edges().get("edges", [])
        drawn = w.mouth_seats().get("drawn", {})
    else:
        with gzip.open(edges_path, "rt", encoding="utf-8") as handle:
            rows = json.load(handle).get("edges", [])
        with open(seats_path, encoding="utf-8") as handle:
            drawn = json.load(handle).get("drawn", {})
    missing = []
    for row in rows:
        if row.get("kind") != "drawn" or not (row.get("exit_a") and row.get("exit_b")):
            continue
        faces = ("%s:%s" % (row.get("a"), row.get("dir_a")), "%s:%s" % (row.get("b"), row.get("dir_b")))
        if not any(face in drawn for face in faces):
            missing.append(row.get("key", "|".join(faces)))
    return sorted(missing)


def verify_land_faces(folder, world, expect, w=None):
    """--verify's land faces census (bake/rooms/drawn_sides.py census(), route A 2026-11-29): closed sides with "nothing across" that a drawn
    room touches, room_land neighbours not beside their side where the rooms are drawn, crest members read off their drawn cell. The
    drawn layout is found.json's `bake` (a world baked from a --spaces file is not read: noted; a found.json that does not read, or was
    made for another map, stops the verify, ADR 0354). Report only until a bake on route A
    confirms them at 0 (data/count_bands.json land_*)."""
    import gzip
    from bake.rooms import drawn_sides
    if world.get("spaces_from", "found") != "found":
        expect.note("land_faces", "land faces: not read (the world was baked from a --spaces file, not found.json)")
        return
    rooms = {r.id: {"x": r.x, "y": r.y, "z": r.z} for r in w.rooms()} if w is not None else None
    layout, _rooms = drawn_sides.read_drawn(rooms=rooms)

    def read(name):
        path = os.path.join(folder, name)
        if not os.path.exists(path):
            return {}
        with (gzip.open if name.endswith(".gz") else open)(path, "rt", encoding="utf-8") as handle:
            return json.load(handle)
    edges = (w.edges() if w is not None and os.path.exists(os.path.join(folder, "edges.json.gz")) else read("edges.json.gz")).get("edges") or ()
    crests = (w.landform_doc() if w is not None else read("landform_groups.json")).get("crest") or ()
    found = drawn_sides.census(layout, edges, read("room_land.json.gz").get("rooms") or {}, crests)
    for name, rows in found.items():
        for r in rows[:4]:
            say("      %s %s" % (name, r))
    expect.count("land_touched_alone", len(found["touched_alone"]), "land faces: closed sides with nothing across that a drawn room touches: %d" % len(found["touched_alone"]))
    expect.count("land_nb_off", len(found["nb_off"]), "land faces: room_land neighbours not beside their side in the drawn layout: %d" % len(found["nb_off"]))
    expect.count("land_crest_at", len(found["crest_at"]), "land faces: crest members read off their drawn cell: %d" % len(found["crest_at"]))


def verify_straight_faces(folder, fine, expect, w=None):
    """--verify's natural faces on a cell line (bake/straight_faces.py; the user: nothing natural on a cell line): none runs a cell's whole
    side on its line (the makers stand their faces on bake/land/face_line.py's wandering line); the half-cell runs and the off-line runs, for
    scale, are listed."""
    from bake import straight_faces as sf
    world = w.world() if w is not None else _read_json(os.path.join(folder, "world.json"))
    plates = w.surface(world["surface"]["document"])["plates"] if w is not None else _read_json(os.path.join(folder, world["surface"]["document"]))["plates"]
    found = sf.faces(fine, world["box"], plates, sf.owned_mask(folder, world))
    if w is not None:
        facts = w.side_probes().get("facts", [])
        bodies = w.landform()
    else:
        facts = []
        if os.path.exists(os.path.join(folder, "side_probes.json")):
            with open(os.path.join(folder, "side_probes.json")) as handle:
                facts = json.load(handle).get("facts", [])
        bodies = landform_field.load(folder)
    sf.said(found, plates, facts, landform_field.canyon_rooms(bodies))
    for r in [r for r in found["cell"] if r.get("said") and r["points"] >= sf.RUN_FAIL]:
        say("      a face on a cell line between rooms, said: %s, %d points: %s" % (r["cells"], r["points"], r["said"]))
    sm = sf.summary(found)
    say("      natural faces on a cell line: %d runs of %d points or more; of %d or more %s; off the cell lines %.1f runs of %d or more a line" % (
        sm["half"], sf.HALF, sf.RUN_FAIL, sm["whole"], sm["off_line"], sf.RUN_FAIL))
    expect.count("faces_half", sm["half"], "natural faces on a cell line: %d runs of %d points or more" % (sm["half"], sf.HALF))
    whole_open = sm["whole"]["water"] + sm["whole"]["open land"]
    expect.count("faces_whole_open", whole_open, "natural faces on a cell line toward water or open land: %d runs of %d points or more" % (
        whole_open, sf.RUN_FAIL))
    for r in [r for r in found["cell"] if r["points"] >= sf.RUN_FAIL and r["between"] != "rooms"][:12]:
        say("      a face on a cell line toward %s: %s, %d points, drop %.1f" % (r["between"], r["cells"], r["points"], r["drop"]))
    bad = sm["failing"]
    expect(not bad, "natural faces between rooms: none on a cell line for a cell's whole side (%d points) or more: %d %s" % (
        sf.RUN_FAIL, len(bad), [(r["cells"], r["points"]) for r in bad[:6]]), "faces_between_rooms")


def verify_pits(folder, fine, expect, w=None):
    """--verify's pits (bake/land/pits.py, 2026-10-22, the user: "rooms are pressed in"): no closed hollow among the rooms deeper than
    PIT_DEPTH and no stand ringed by land rising round it, unless the words of a room beside it state a wall or a drop there (each such
    one is listed with its reason)."""
    from bake.land.pits import PIT_DEPTH, PIT_REACH, VERIFY_REACH, straight_banks, world_rows
    if w is not None:
        world = w.world()
        if not world.get("surface"):
            return
        surface_doc = w.surface()
        loaded = {"world": world, "surface": surface_doc, "wet": w.wet(),
                  "heights": w.heights() if os.path.exists(os.path.join(folder, "heights.json")) else None,
                  "facts": w.side_probes().get("facts", []), "bodies": w.landform()}
        rows = world_rows(folder, fine, VERIFY_REACH, loaded=loaded)
        under, total = straight_banks(fine, world["box"], surface_doc["plates"])
    else:
        rows = world_rows(folder, fine, VERIFY_REACH)
        if rows is None:
            return
        with open(os.path.join(folder, "world.json")) as handle:
            world = json.load(handle)
        with open(os.path.join(folder, world["surface"]["document"])) as handle:
            plates = json.load(handle)["plates"]
        under, total = straight_banks(fine, world["box"], plates)
    share = 100.0 * under / max(total, 1)
    expect.note("banks", "the water rooms' sheets ending on a cell line: %d of %d points along their open sides (%.1f%%)" % (under, total, share),
                count=under, share=round(share, 1))
    bad = [r for r in rows if not r["justified"]]
    for r in rows:
        if r["justified"]:
            say("      %s (%.2f, %.2f) %.1f: %s" % (r["kind"], r["x"], r["y"], r["depth"], r["why"]))
    expect(not bad, "pits: no closed hollow among the rooms deeper than %.1f within %.1f cells, no ringed stand, unless the words say so: "
           "%d unsaid %s, %d said" % (PIT_DEPTH, PIT_REACH, len(bad), [(r["kind"], r["x"], r["y"], r["depth"], r["rooms"]) for r in bad[:6]],
                                      len(rows) - len(bad)), "pits", len(bad))
    expect.count("pits_said", len(rows) - len(bad), "pits the words say: %d" % (len(rows) - len(bad)))


MOUTHS_HAND = "data/world/mouths_hand.json"
MOUTHS_HAND_MOST = int(count_bands.row_of("mouths_hand")["base"])


def mouths_excepted(project):
    """The hand's exceptions to the mouth rule ({"room:side": why}; MOUTHS_HAND), {} without the file."""
    path = os.path.join(project, MOUTHS_HAND)
    if not os.path.exists(path):
        return {}
    with open(path) as handle:
        return dict(json.load(handle).get("mouths", {}))


def mouth_rims(mouths, doc, fine, plates=None):
    """The laid mouths whose footprint (mouth_seats.json `laid` in `doc`) steps more than the face's height at its rim on the land `fine`
    (mouth_land.mouth_rim(), rim_most(): E21 rule 1; a canyon's held points beside it, `canyon`, are its own cliff, and the land that
    stood as the face, `stood`, its own), as ["room:side up/down"]. Pure."""
    from bake.planes import mouth_land as ml
    from bake.shared import vocab
    names = vocab.names(4)
    values = {"%s:%s" % (m["room"], names[m["side"]]): m["value"] for m in mouths}
    by_name = {"%s:%s" % (m["room"], names[m["side"]]): m for m in mouths}
    band, crawl = set(doc.get("band") or ()), set(doc.get("crawl") or ())
    torn = []
    for named, runs in sorted((doc.get("laid") or {}).items()):
        points = [(int(j), int(a), int(b)) for j, span in (r.split(":") for r in runs.split()) for a, b in [span.split("-")]]
        if not points:
            continue
        j0, j1 = min(p[0] for p in points) - 1, max(p[0] for p in points) + 2
        i0, i1 = min(p[1] for p in points) - 1, max(p[2] for p in points) + 1
        j0, i0 = max(j0, 0), max(i0, 0)
        mask = np.zeros((j1 - j0, i1 - i0), bool)
        for j, a, b in points:
            mask[j - j0, a - i0:b - i0] = True
        part = np.zeros(mask.shape, np.int8)
        for k, runs_k in ((doc.get("canyon") or {}).get(named) or {}).items():
            for run in runs_k.split():
                j, span = run.split(":")
                a, b = (int(v) for v in span.split("-"))
                if j0 <= int(j) < j1:
                    part[int(j) - j0, max(a - i0, 0):max(b - i0, 0)] = int(k)
        stood = np.zeros(mask.shape, bool)
        for run in ((doc.get("stood") or {}).get(named) or "").split():
            j, span = run.split(":")
            a, b = (int(v) for v in span.split("-"))
            if j0 <= int(j) < j1:
                stood[int(j) - j0, max(a - i0, 0):max(b - i0, 0)] = True
        plate = (plates or {}).get(named.rsplit(":", 1)[0])
        bank = values.get(named) == ml.BANK and plate is not None and "f" in plate
        cut = np.s_[:fine.shape[0] - j0, :fine.shape[1] - i0]
        canyon = ml.canyon_rim(part[cut], ml.mouth_floor(by_name.get(named, {}), plate)) if part.any() and plate is not None and "f" in plate else {}
        up, down = ml.mouth_rim(fine[j0:j1, i0:i1], mask[cut], stood[cut], ml.mouth_floor(by_name.get(named, {}), plate) if bank else None, **canyon)
        up_most, down_most = ml.rim_most(values.get(named, "outcrop"), named in band, named in crawl)
        if named in (doc.get("buildings") or {}):
            up_most, down_most = ml.building_fronts.rim_of(doc["buildings"][named].get("set_into"), doc["buildings"][named].get("face", 0.0))
        if up > up_most or down > down_most:
            torn.append("%s %.1f/%.1f" % (named, up, down))
    return torn


def verify_mouth_land(folder, fine, world, expect, w=None):
    """--verify's cave mouths (FEAT.224): every seated mouth of edges.json.gz has its pocket at its seat (mouth_seats.json; mouth_faults()),
    but the hand's exceptions (MOUTHS_HAND) and the bake's census of mouths with nothing laid or tilted (ratchets); each failing mouth is
    listed by edge key and why."""
    import gzip
    from bake.planes import mouth_land as ml
    path = os.path.join(folder, "edges.json.gz")
    if not os.path.exists(path):
        return
    if w is not None:
        edges = w.edges().get("edges", [])
        plates = w.surface()["plates"]
        doc = w.mouth_seats() if os.path.exists(os.path.join(folder, ml.SEATS)) else {}
    else:
        with gzip.open(path, "rb") as handle:
            edges = json.loads(handle.read()).get("edges", [])
        with open(os.path.join(folder, world["surface"]["document"])) as handle:
            plates = json.load(handle)["plates"]
        doc = {}
        if os.path.exists(os.path.join(folder, ml.SEATS)):
            with open(os.path.join(folder, ml.SEATS)) as handle:
                doc = json.load(handle)
    seats, moved = doc.get("seats", {}), doc.get("moved_others")
    unlaid, tilt = dict(doc.get("unlaid", {})), list(doc.get("tilted", []))
    excepted = mouths_excepted(PROJECT)
    sites = None
    if os.path.exists(os.path.join(folder, "sites.json")):
        with open(os.path.join(folder, "sites.json")) as handle:
            sites = json.load(handle)
    mouths = ml.seated_mouths(edges, sites, doc)
    from bake.planes.mouth_relief import as_laid
    mouths = as_laid(mouths, doc)
    checked, faults = mouth_faults(mouths, plates, fine, world["box"], seats, excepted, set(unlaid), ml.crawl_ways(sites), doc.get("frames"))
    expect(not moved, "cave mouths: no point of another room's stand area or of a walk moved by the mouths' land (E12): %s moved"
           % moved, "mouth_moved_others", moved or 0)
    for word, reason in ml.UNLAID.items():
        if word == "land":
            continue
        named = sorted(k for k, why in unlaid.items() if why == reason)
        expect.count("mouth_unlaid_" + word, len(named), "cave mouths: the mouths with nothing laid for %s (no pocket: the inset at the side "
                     "line; E14, E20) %d: %s" % (reason, len(named), named[:8]))
    strange = sorted(k for k, why in unlaid.items() if why not in ml.UNLAID.values())
    expect(not strange, "cave mouths: every mouth with nothing laid says one of the reasons (%s): %s" % (sorted(ml.UNLAID.values()), strange[:8]),
           "mouth_unlaid_unnamed", len(strange))
    expect.count("mouth_tilted", len(tilt), "cave mouths: the mouths whose plate tilts more than LIP under the door's floor (laid at it; E15) "
                 "%d: %s" % (len(tilt), tilt[:8]))
    for key, why in faults[:20]:
        say("      mouth %s: %s" % (key, why))
    if "faults_laid" in doc:
        laid = dict(doc["faults_laid"])
        final = dict(faults)
        changed = sorted(k for k in set(laid) | set(final) if laid.get(k) != final.get(k))
        expect(not changed, "cave mouths: the mouths' check on the final land equals the check as laid (mouth_seats.json `faults_laid`; no "
               "later pass breaks or mends a mouth): %d differ %s" % (len(changed), ["%s: laid %s, final %s" % (k, laid.get(k, "ok"),
               final.get(k, "ok")) for k in changed[:4]]), "mouth_land_after", len(changed))
    torn = mouth_rims(mouths, doc, fine, plates)
    expect(not torn, "cave mouths: no mouth makes a cliff of its own: every laid footprint's rim steps at most the face's height (E21; "
           "mouth_land.rim_most()): %d over %s" % (len(torn), torn[:6]), "mouth_rim", len(torn))
    expect.count("mouths_hand", len(excepted), "cave mouths: the hand's exceptions (%s) hold %d rows" % (MOUTHS_HAND, len(excepted)))
    expect(not faults, "cave mouths: every seated mouth's pocket holds at its seat (threshold clear, floor at the door's, walls %.1f; %d by "
           "the hand's exceptions): %d of %d fail %s" % (ml.BAND_HEIGHT, len(excepted), len(faults), checked, [k for k, _ in faults[:6]]),
           "mouth_land", len(faults))


def pieces_on_support(folder):
    """The pack check of FIX.792 (release step 7sy): nothing in DIR/side_pieces.bin
    hangs, every piece of the world's storey 0 stands on the support surface (bake/side_pieces/support.py: the drawn land) or on a piece of its side that does
    (tools/pieces_hang.py, the one rule read from the files alone). A rule, zero failures, no band: on 2026-12-02 45,000 pieces hung while every
    land.log said "T1 failures: 0". A folder with no side pieces (a lean land stage) is noted, not failed. Returns verify_fine()'s record."""
    if not os.path.exists(os.path.join(folder, "side_pieces.bin")):
        line = "      pieces on support: no side_pieces.bin here (a land stage without the side pass): not checked"
        say(line)
        return {"check": "support", "ok": True, "count": None, "line": line}
    from tools import pieces_hang
    counted, left, c, air = pieces_hang.hanging(folder)
    worst = left[np.argsort(-air[left])][:6] if len(left) else []
    line = "pieces on support: %d of %d side pieces (world, storey 0, no canopy) hang on %d sides%s" % (
        len(left), counted, len(set(c["edge"][left].tolist())),
        (", e.g. " + ", ".join("edge %d at (%.0f, %.0f) %.2f over" % (c["edge"][i], c["x"][i], c["y"][i], air[i]) for i in worst)) if len(left) else "")
    say(("ok:   " if not len(left) else "FAIL: ") + line)
    return {"check": "support", "ok": not len(left), "count": int(len(left)), "line": line}
