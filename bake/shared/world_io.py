"""One reader-writer of a baked world folder (BAKE.3): every file world.json names decoded in one place, and the planes stage's passes
writing the folder once (step 2), so that no tool keeps its own decoder or writer of height_fine.bin, height.bin, water.bin or the
deflated rasters.

    world = WorldFolder(folder)               on the disk: reads, and writes at once
    world = WorldFolder(folder, held=True)    the files a pass writes held in memory, read back as written, until world.flush()
    world.meta / world.box                    world.json, its box (parsed once; world.load(name) parses a fresh copy to change)
    world.fine / world.coarse                 height_fine.bin, height.bin as float16 (rows, columns), north to south
    world.runs                                water.bin: int32 (n, 4) runs [row, first column, length, reach id]; None without it
    world.wet / world.labels                  the runs as a bool mask / reach ids over the fine grid (runs_mask(), runs_labels())
    world.raster(spec, dtype, depth)          a deflated raster world.json describes ({"file", "width", "height"})
    world.read_bytes / exists / size          a file as stored
    world.write_bytes / dump / put_raster / put_fine / remove     a file written (held, or at once)

The functions under it (read_raster, read_runs, read_coarse, read_fine_grid, ...) take a folder's path or a WorldFolder (as_folder()).
Arrays are read-only views of the decoded bytes, as np.frombuffer gives them: a caller that changes one copies it. A held folder keeps
each file's bytes exactly as the disk would (the same codec and level, the same JSON text), so a pass reads what the pass before it
wrote and the folder ends byte for byte as if every pass had written the disk. Formats: bake/surface/surface_io.py and world_bake.py
write them (deflate: bake/common.write_deflated, zlib level 9; height_fine.bin: bake/fineio, zstd or deflate as world.json's
height_fine.codec says)."""
from __future__ import annotations

import collections
import gzip
import hashlib
import json
import os
import zlib

import numpy as np

from bake.shared.fineio import decode_fine, encode_fine
from bake.shared.grid import FINE

WATER_RUNS = "water.bin"
META = "world.json"
META_KIND = "world_meta"
META_BY = "land.world_meta"


def meta_kind(stage):
    return "%s.%s" % (META_KIND, stage)


def put_meta(store, data, stage):
    """world.json's bytes as the world bake of stage `stage` leaves them before its release tail, one piece: what steps 7p, 7c and 7s read
    (WorldFolder(meta=...)) in place of a world.json in step 7's folder."""
    with store.tx() as tx:
        tx.put_bytes(meta_kind(stage), META, bytes(data), META_BY)
        return dict(tx.puts)


def meta_of(reader, stage):
    """The world.json bytes put_meta() put for `stage`; raises LookupError where the world bake has not put them."""
    data = reader.get_bytes(meta_kind(stage), META)
    if data is None:
        raise LookupError("no %s piece in the store: the world bake of stage %s has not put its world.json" % (meta_kind(stage), stage))
    return bytes(data)


def stored_meta(stage):
    """meta_of() read from the bake's piece store."""
    from bake.shared.store import Store, store_path
    store = Store(store_path(), create=False)
    try:
        return meta_of(store.reader(), stage)
    finally:
        store.close()


EDGES = "edges.json.gz"
EDGES_KIND = "world_edges"
EDGES_BY = "land.world_edges"


EdgesPiece = collections.namedtuple("EdgesPiece", "stage")
EdgesPiece.__doc__ = "The edge table step 7 put for its stage (put_edges()), named where a reader takes a table's path: read with edge_table()."


def edges_kind(stage):
    return "%s.%s" % (EDGES_KIND, stage)


def put_edges(store, data, stage):
    """edges.json.gz's bytes as the world bake of stage `stage` leaves them, one piece: what release steps 7s, 7k and 8o read in place of
    the edge table in step 7's folder."""
    with store.tx() as tx:
        tx.put_bytes(edges_kind(stage), EDGES, bytes(data), EDGES_BY)
        return dict(tx.puts)


def edges_of(reader, stage):
    """The edges.json.gz bytes put_edges() put for `stage`; raises LookupError where the world bake has not put them."""
    data = reader.get_bytes(edges_kind(stage), EDGES)
    if data is None:
        raise LookupError("no %s piece in the store: the world bake of stage %s has not put its edge table" % (edges_kind(stage), stage))
    return bytes(data)


def parse_edges(data):
    """The edge table of edges.json.gz's bytes."""
    return json.loads(gzip.decompress(data).decode("utf-8"))


def edge_table(source):
    """The edge table of `source`: an EdgesPiece (the bake's piece store) or a finished folder's edges.json.gz path."""
    if isinstance(source, EdgesPiece):
        from bake.shared.store import Store, store_path
        store = Store(store_path(), create=False)
        try:
            return parse_edges(edges_of(store.reader(), source.stage))
        finally:
            store.close()
    with gzip.open(source, "rt", encoding="utf-8") as handle:
        return json.load(handle)


def inflate(path):
    """A deflated (zlib) file's bytes."""
    with open(path, "rb") as handle:
        return zlib.decompress(handle.read())


def as_folder(folder):
    """`folder` as a WorldFolder: itself, or the folder at that path (on the disk)."""
    return folder if isinstance(folder, WorldFolder) else WorldFolder(folder)


def read_raster(folder, spec, dtype=np.uint8, depth=None):
    """The raster `spec` ({"file", "width", "height"}, as world.json names it) of `folder`: (height, width[, depth]) of `dtype`."""
    shape = (int(spec["height"]), int(spec["width"])) + ((int(depth),) if depth else ())
    return np.frombuffer(zlib.decompress(as_folder(folder).read_bytes(spec["file"])), dtype).reshape(shape)


def read_mask(folder, spec):
    """A one-bit-a-cell mask ({"file", "width", "height"}, world.json `surface.mask`: least significant bit first, deflated): bool (height, width)."""
    height, width = int(spec["height"]), int(spec["width"])
    raw = np.frombuffer(zlib.decompress(as_folder(folder).read_bytes(spec["file"])), np.uint8)
    return np.unpackbits(raw, bitorder="little")[:height * width].reshape(height, width).astype(bool)


def read_coarse(folder, meta):
    """height.bin (world.json `height`): float16 (rows, width)."""
    return read_raster(folder, meta["height"], "<f2")


def cell_heights(folder):
    """The baked land of `folder` (height.bin beside world.json) as a function (x, y) -> the map cell's mean height, None off the box
    (tools/side_kinds.py measures the drop across an edge on it)."""
    with open(os.path.join(folder, "world.json"), encoding="utf-8") as handle:
        world = json.load(handle)
    meta, box = world["height"], world["box"]
    grid = read_coarse(folder, world).astype(np.float64)
    per = int(meta["texels_per_room"])

    def height(x, y):
        i0, j0 = (x - box["west"]) * per, (box["north"] - y) * per
        if not (0 <= i0 and i0 + per <= grid.shape[1] and 0 <= j0 and j0 + per <= grid.shape[0]):
            return None
        return float(grid[j0:j0 + per, i0:i0 + per].mean())
    return height


def read_fine_grid(folder, meta):
    """height_fine.bin (world.json `height_fine`): float16 (rows, columns)."""
    spec = meta["height_fine"]
    return decode_fine(as_folder(folder).read_bytes(spec["file"]), spec["codec"]).reshape(int(spec["height"]), int(spec["width"]))


def read_runs(folder):
    """water.bin's runs, int32 (n, 4) [row, first column, length, reach id]; None where the folder has no water.bin."""
    folder = as_folder(folder)
    if not folder.exists(WATER_RUNS):
        return None
    return np.frombuffer(zlib.decompress(folder.read_bytes(WATER_RUNS)), "<i4").reshape(-1, 4)


def _run_points(runs, shape):
    """(rows, columns, run index) of every point the runs cover inside `shape`, in run order: a run is cut at the grid's east edge
    (as a slice `[first:first + length]` is) and a run on a row outside the grid is left out."""
    runs = np.asarray(runs, np.int64).reshape(-1, 4)
    rows, columns = shape[0], shape[1]
    row, first, length = runs[:, 0], runs[:, 1], runs[:, 2]
    end = np.minimum(first + length, columns)
    count = np.where((row >= 0) & (row < rows), np.maximum(end - first, 0), 0)
    index = np.repeat(np.arange(len(runs)), count)
    starts = np.cumsum(count) - count
    column = first[index] + (np.arange(int(count.sum())) - starts[index])
    return row[index], column, index


def runs_mask(runs, shape):
    """A bool mask of `shape`: the points the runs cover."""
    wet = np.zeros(shape, bool)
    if runs is not None and len(runs):
        j, i, _k = _run_points(runs, shape)
        wet[j, i] = True
    return wet


def runs_labels(runs, shape, dtype=np.int32, code=None):
    """The runs' reach ids over a grid of `shape` (0 elsewhere), or `code[reach]` where `code` (an array by reach id) is given; a run
    whose reach is outside `code` is left out. Where two runs cover a point the later wins."""
    out = np.zeros(shape, dtype)
    if runs is None or not len(runs):
        return out
    j, i, k = _run_points(runs, shape)
    reach = np.asarray(runs, np.int64)[:, 3][k]
    if code is not None:
        keep = (reach >= 0) & (reach < len(code))
        j, i, reach = j[keep], i[keep], np.asarray(code)[reach[keep]]
    out[j, i] = reach
    return out


RIM_DECIMALS = 2


def rim_rounded(doc):
    """surface.json's `doc` with every plate's `rim` at RIM_DECIMALS (a copy of the plates that carry one; `doc` itself is left as it is). Every
    writer of surface.json (surface_outputs, planes_faces_stage, dock_wet) goes through World.dump(), so the rim is rounded here and nowhere else."""
    plates = doc.get("plates") if isinstance(doc, dict) else None
    if not plates:
        return doc
    out = {}
    for k, p in plates.items():
        if isinstance(p, dict) and p.get("rim"):
            p = dict(p, rim=[round(v, RIM_DECIMALS) for v in p["rim"]])
        out[k] = p
    return dict(doc, plates=out)


class WorldFolder:
    """A baked world folder: each file decoded once, on first use; with `held`, what is written kept in memory until flush(). With `out`,
    a release step's pair: read from `folder` (its in/), written into `out` (its out/), a file written read back from what was written.
    With `meta`, world.json's bytes (meta_of()): the world.json read until one is written into `out`."""

    def __init__(self, folder, held=False, out=None, meta=None, surface=None):
        self.folder = os.fspath(folder)
        self.out = os.fspath(out) if out else self.folder
        self._cache = {}
        self._parsed = {}
        self._held = {} if held else None
        self._meta = None if meta is None else bytes(meta)
        self._surface = surface

    def __fspath__(self):
        return self.folder

    def _given(self, name):
        return name == META and self._meta is not None and not (self.out != self.folder and os.path.exists(os.path.join(self.out, name)))

    def path(self, name):
        written = os.path.join(self.out, name)
        if self.out != self.folder and os.path.exists(written):
            return written
        return os.path.join(self.folder, name)

    def exists(self, name):
        if self._held is not None and name in self._held:
            return self._held[name] is not None
        if self._given(name):
            return True
        if self._surface is not None:
            return self._surface.exists(name) or self._surface.has_pack(name)
        return os.path.exists(self.path(name))

    has = exists

    def read_bytes(self, name):
        if self._held is not None and name in self._held:
            if self._held[name] is None:
                raise FileNotFoundError(self.path(name))
            return self._held[name]
        if self._given(name):
            return self._meta
        if self._surface is not None:
            return self._surface.read_bytes(name)
        with open(self.path(name), "rb") as handle:
            return handle.read()

    def read_text(self, name):
        return self.read_bytes(name).decode("utf-8")

    def size(self, name):
        held = self._held is not None and name in self._held
        return len(self.read_bytes(name)) if held or self._given(name) else os.path.getsize(self.path(name))

    def write_bytes(self, name, data):
        self._cache.clear()
        self._parsed.pop(name, None)
        if self._held is not None:
            self._held[name] = bytes(data)
            return
        with open(os.path.join(self.out, name), "wb") as handle:
            handle.write(data)

    def write_text(self, name, text):
        self.write_bytes(name, text.encode("utf-8"))

    def dump(self, name, doc, end="", **options):
        """`doc` as json.dump(doc, handle, **options) writes it (then `end`). surface.json goes through rim_rounded(): the one place the rim is cut."""
        if name == "surface.json":
            doc = rim_rounded(doc)
        self.write_text(name, json.dumps(doc, **options) + end)

    def remove(self, name):
        self._cache.clear()
        self._parsed.pop(name, None)
        if self._held is not None:
            self._held[name] = None
        elif os.path.exists(os.path.join(self.out, name)):
            os.remove(os.path.join(self.out, name))

    def put_raster(self, name, array, level):
        """A raster deflated (zlib at `level`)."""
        self.write_bytes(name, zlib.compress(np.ascontiguousarray(array).tobytes(), level))

    def put_fine(self, fine, meta):
        """The land's grid written, as one: height_fine.bin (fineio.encode_fine(), the one encoder after the write stage), height.bin
        derived from it (derived_coarse(), deflated at write_deflated()'s level 9), and `meta` (world.json, a document the
        caller writes) naming both: the grid's sha256 and bytes as stored, both ranges. So world.json names the files it stands beside
        after any pass that writes the grid (a stage stopped there included)."""
        fine16 = np.ascontiguousarray(np.asarray(fine).astype("<f2"))
        data = encode_fine(fine16)
        self.write_bytes(meta["height_fine"]["file"], data)
        coarse = derived_coarse(fine16, meta["height"]["texels_per_room"])
        self.put_raster(meta["height"]["file"], coarse.astype("<f2"), 9)
        meta["height"]["min"], meta["height"]["max"] = round(float(coarse.min()), 3), round(float(coarse.max()), 3)
        meta["height_fine"]["min"], meta["height_fine"]["max"] = round(float(fine16.min()), 3), round(float(fine16.max()), 3)
        meta["height_fine"]["sha256"] = hashlib.sha256(data).hexdigest()
        meta["height_fine"]["bytes"] = len(data)
        return data

    def flush(self):
        """The held files written to the disk, each once (a removed one removed); the folder reads the disk again. Returns the names."""
        if self._held is None:
            return []
        names = sorted(self._held)
        for name in names:
            data = self._held[name]
            target = os.path.join(self.out, name)
            if data is None:
                if os.path.exists(target):
                    os.remove(target)
                continue
            with open(target, "wb") as handle:
                handle.write(data)
        self._held = {}
        return names

    def _once(self, key, make):
        if key not in self._cache:
            self._cache[key] = make()
        return self._cache[key]

    def load(self, name):
        """A JSON file parsed afresh (a copy to change and write back)."""
        if self._surface is not None:
            import copy
            return copy.deepcopy(self._surface.read_var(name))
        return json.loads(self.read_bytes(name))

    def parsed(self, name):
        """A JSON file (gzip-deflated when its name ends in .gz) parsed once until it is written or removed: shared, read only (the edge
        table is 290 MB of JSON, and five passes of the planes stage read it)."""
        if name not in self._parsed:
            data = self.read_bytes(name)
            self._parsed[name] = json.loads(gzip.decompress(data) if name.endswith(".gz") else data)
        return self._parsed[name]

    def json(self, name):
        """A JSON file parsed once (read only: load() for a copy to change)."""
        return self._once(("json", name), lambda: self.load(name))

    @property
    def meta(self):
        return self.json("world.json")

    @property
    def box(self):
        return self.meta["box"]

    @property
    def fine(self):
        return self._once("fine", lambda: read_fine_grid(self, self.meta))

    @property
    def coarse(self):
        return self._once("coarse", lambda: read_coarse(self, self.meta))

    @property
    def runs(self):
        return self._once("runs", lambda: read_runs(self))

    def fine_shape(self):
        spec = self.meta["height_fine"]
        return int(spec["height"]), int(spec["width"])

    @property
    def wet(self):
        """The fine points under water.bin's runs; None without water.bin."""
        return self._once("wet", lambda: None if self.runs is None else runs_mask(self.runs, self.fine_shape()))

    @property
    def labels(self):
        """water.bin's reach ids over the fine grid (int32, 0 dry); None without water.bin."""
        return self._once("labels", lambda: None if self.runs is None else runs_labels(self.runs, self.fine_shape()))

    def raster(self, spec, dtype=np.uint8, depth=None):
        """The raster world.json describes by `spec` (a dict, or a key of world.json or of its `surface`)."""
        if isinstance(spec, str):
            spec = self.meta.get(spec) or (self.meta.get("surface") or {}).get(spec)
        return read_raster(self, spec, dtype, depth)


def derived_coarse(fine, texels):
    """height.bin from the fine grid: each texel the mean of the (8 / texels) squared points it covers, as float16."""
    k = FINE // texels
    rows, columns = fine.shape
    out = np.empty((rows // k, columns // k), np.float16)
    for r0 in range(0, rows // k, 128):
        r1 = min(rows // k, r0 + 128)
        part = fine[r0 * k:r1 * k].astype(np.float32).reshape(r1 - r0, k, columns // k, k)
        out[r0:r1] = part.mean(axis=(1, 3)).astype(np.float16)
    return out


def fine_box_plates(folder):
    """(fine grid float16 rows x columns, box, surface.json plates) of a baked world."""
    world_folder = WorldFolder(folder)
    world = world_folder.meta
    box = world["box"]
    columns, rows = (box["east"] - box["west"] + 1) * FINE, (box["north"] - box["south"] + 1) * FINE
    fine = world_folder.fine.reshape(rows, columns)
    with open(os.path.join(folder, world["surface"]["document"])) as handle:
        plates = json.load(handle)["plates"]
    return fine, box, plates
