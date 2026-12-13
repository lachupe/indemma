"""WorldSurface (src/shared/map/world_surface.gd) as the land layout reads it: load_file() over a land step's in/ folder (MUME_WORLD_FINE
of 6e, 6w, 8s, 8), with LandCellFacts and WorldRows (the side banks) and GroundLand.of_surface. The one reader of a step's land for the
layout port: every value as Godot's load leaves it (the .var twins as FileAccess.get_var() decodes them, floats where Godot keeps float32
as float32), so a port reading it compares exactly with the boundary dumps' L.json (tools/layout_dump.gd --mode=...).

Images are not decoded into Godot images: `fine`, `cuts`, `heights` are numpy arrays (rows north to south) and the Image fields hold
image_text(), the name the dumps give an Image (size, format, mipmaps, sha256 of its data). Not read: the classes image (mipmapped, drawn
only), cover_cells (drawn only), the textures."""
from __future__ import annotations

import copy
import hashlib
import math
import os
import zlib
from types import SimpleNamespace

import numpy as np

from bake.layout_py import godot_values as gv
from bake.shared import code_ran, game_file, godot_variant, vec32, world_io
from bake.shared.fineio import decode_fine

SCHEMA = 1
FINE_PER_CELL = 8
WATER_CHUNK = 64
WATER_NEAREST = 4
WORLD = "world.json"
HEIGHTS = "heights.json"
MASSIFS = "massifs.json"
LEDGES = "ledges.json"
SEA_MASK = "sea_mask.json"
SIDE_BANKS = "side_banks.json"
LAND_CELLS = "land_cells.bin"
SHEET_RUN_BYTES = 16
SHEET_POINT_BYTES = 2
FORMAT = {"R8": 2, "RG8": 3, "RGB8": 4, "RGBA8": 5, "RH": 12}
TEXEL_BYTES = {2: 1, 3: 2, 4: 3, 5: 4, 12: 2}
ROWS_FORMAT = "rows"
ROWS_VERSION = 1
KEPT = 1024
DEFLATE = "deflate"
NO_LAND, SAMPLER, FINE = 0, 1, 2
NOT_READ = ("classes", "cover_cells", "shown_classes", "height_texture", "ground_texture", "classes_texture", "sea_mask_texture",
            "faces_texture", "load_ms")


class NoLand(ValueError):
    pass


def image_text(data, width, height, fmt, mipmaps=False):
    if width <= 0 or height <= 0:
        return "Image empty"
    return "Image %dx%d format %d mipmaps %s sha256 %s" % (width, height, fmt, "true" if mipmaps else "false", hashlib.sha256(data).hexdigest())


def pack_of(path):
    twin = godot_variant.twin_path(path)
    return game_file.read_file(twin) if os.path.exists(twin) else None


@code_ran.memo(key=lambda path: godot_variant.twin_path(path))
def pack_cached(path):
    return pack_of(path)


def pack_exists(path):
    return bool(path) and (os.path.exists(godot_variant.twin_path(path)) or os.path.exists(path))


def baked_file(folder, spec, fmt, default_file="", fallback_codec="deflate"):
    wide, deep = int(spec.get("width", 0)), int(spec.get("height", 0))
    path = os.path.join(folder, str(spec.get("file", default_file)))
    per = TEXEL_BYTES.get(fmt, 0)
    if per == 0 or wide <= 0 or deep <= 0:
        return None, "%s: world.json gives it no usable size or format (%d x %d)" % (path, wide, deep)
    named = str(spec.get("format", "")).split(",")[0].split(" ")[0]
    if named in ("R8", "RG8", "RGB8", "RGBA8") and FORMAT[named] != fmt:
        return None, "%s: world.json says %s, the reader decodes format %d" % (path, named, fmt)
    if not os.path.exists(path):
        return None, "Cannot read %s" % path
    with open(path, "rb") as handle:
        packed = handle.read()
    codec = str(spec.get("codec", fallback_codec))
    data = decode_fine(packed, codec).tobytes() if codec == "zstd" else zlib.decompress(packed)
    if len(data) != wide * deep * per:
        return None, "%s inflates to %d bytes, not the %d world.json says (%d x %d)" % (path, len(data), wide * deep * per, wide, deep)
    return Image(data, wide, deep, fmt), ""


class Image:
    def __init__(self, data, width, height, fmt, mipmaps=False):
        self.data, self.width, self.height, self.format, self.mipmaps = data, width, height, fmt, mipmaps
        self.text = image_text(data, width, height, fmt, mipmaps)

    def dumped(self):
        return gv.native(self.text)

    def halves(self):
        return np.frombuffer(self.data, "<f2").reshape(self.height, self.width)

    def bytes2d(self):
        return np.frombuffer(self.data, np.uint8).reshape(self.height, self.width, -1)


class LandCellFacts:
    SEA = 1
    LAND = 2

    def __init__(self, west, north, width, height, bits):
        self.west, self.north, self.width, self.height, self.bits = west, north, width, height, bits

    @classmethod
    def read(cls, folder, spec, box):
        if not isinstance(spec, dict):
            return None, "%s: world.json names no land_cells (land_cells.bin, FEAT.586): rebake it" % folder
        west, north = int(box.get("west", 0)), int(box.get("north", -1))
        wide, deep = int(box.get("east", -1)) - west + 1, north - int(box.get("south", 0)) + 1
        if int(spec.get("width", 0)) != wide or int(spec.get("height", 0)) != deep:
            return None, "%s: land_cells is %d x %d, not the box's %d x %d" % (folder, int(spec.get("width", 0)), int(spec.get("height", 0)), wide, deep)
        image, reason = baked_file(folder, spec, FORMAT["R8"], LAND_CELLS)
        if image is None:
            return None, reason
        return cls(west, north, wide, deep, image.data), ""

    def dumped(self):
        return gv.native("held land_cell_facts.gd")

    def at(self, x, y):
        i, j = x - self.west, self.north - y
        if i < 0 or j < 0 or i >= self.width or j >= self.height:
            return 0
        return self.bits[j * self.width + i]

    def sea(self, x, y):
        return (self.at(x, y) & self.SEA) != 0

    def land(self, x, y):
        return (self.at(x, y) & self.LAND) != 0


class WorldRows:
    def __init__(self, path):
        self.path, self.error, self._head, self._defaults, self._tables, self._told = path, "", {}, {}, {}, {}

    @classmethod
    def open(cls, path):
        made = cls(path)
        if not os.path.exists(path):
            made.error = "WorldRows: no row file %s" % path
            return None
        doc = game_file.read_file(path)
        if not (isinstance(doc, dict) and str(doc.get("format", "")) == ROWS_FORMAT and type(doc.get("version")) is int
                and doc["version"] == ROWS_VERSION and made.fill(doc)):
            return None
        return made

    def dumped(self):
        return gv.native("held world_rows.gd")

    def has(self, table, key):
        held = self._tables.get(table)
        return held is not None and key in held.index

    def row(self, table, key):
        held = self._tables.get(table)
        if held is None or key not in held.index:
            return {}
        return self._row(held, int(held.index[key]))

    def value(self, table, key, field):
        held = self._tables.get(table)
        if held is None:
            raise NoLand("WorldRows %s: the file holds no table %s" % (self.path, table))
        if key in held.index:
            found = self._row(held, int(held.index[key]))
            if field in found:
                return found[field]
        if field not in held.defaults:
            raise NoLand("WorldRows %s: table %s: a row asked for %s, which neither the row nor its defaults hold" % (self.path, table, field))
        return held.defaults[field]

    def _row(self, held, at):
        kept = held.kept.get(at)
        if kept is not None:
            return kept
        start, end = held.starts[at], held.starts[at + 1]
        if held.deflated:
            data = zlib.decompress(held.bytes[start + 4:end])
        else:
            data = held.bytes[start:end]
        decoded = game_file.decode(data)
        found = decoded if isinstance(decoded, dict) else {}
        while len(held.kept) >= held.bound:
            del held.kept[next(iter(held.kept))]
        held.kept[at] = found
        return found

    def fill(self, doc):
        self._head = doc.get("head", {})
        self._defaults = doc.get("defaults", {})
        for name, source in doc.get("tables", {}).items():
            packed = str(source.get("packed", ""))
            if packed not in ("", DEFLATE):
                return False
            starts = source.get("starts", [])
            self._tables[name] = SimpleNamespace(
                index=source.get("index", {}), starts=gv.PackedInt64Array(starts), bytes=bytes(source.get("bytes", b"")),
                defaults=self._defaults.get(str(source.get("defaults", "")), {}), nested=source.get("nested", {}),
                deflated=packed == DEFLATE, sealed=False, kept={}, bound=KEPT)
        return True


class GroundLand:
    def __init__(self):
        self.source, self.surface, self.sampler, self.image, self.cuts = NO_LAND, None, gv.NULL_CALLABLE, None, None
        self.per, self.west, self.north, self.wide, self.deep = 1, 0, 0, 0, 0
        self.holder, self.cells, self.banks = None, None, None

    @classmethod
    def of_surface(cls, loaded):
        made = cls()
        made.surface = loaded
        made.facts_of(loaded)
        if loaded is None or not loaded.loaded or loaded.fine is None:
            return made
        made.source, made.image, made.cuts, made.per = FINE, loaded.fine, loaded.cuts, FINE_PER_CELL
        made.west, made.north, made.wide, made.deep = loaded.west, loaded.north, loaded.width, loaded.height
        return made

    @classmethod
    def of_sampler(cls, reads):
        made = cls()
        if reads != gv.NULL_CALLABLE:
            made.source, made.sampler = SAMPLER, reads
            made.facts_of(reads.get_object())
        return made

    def facts_of(self, land):
        self.holder = land
        self.cells = getattr(land, "land_cells", None)
        self.banks = getattr(land, "side_banks", None)


class WorldSurface:
    def __init__(self):
        self.loaded, self.error, self.bake_dir, self.heights_path, self.info = False, "", "", "", {}
        self.west = self.east = self.south = self.north = 0
        self.width = self.height = 0
        self.texels = 1
        self.heights = self.baked = self.ground = self.fine = self.cuts = self.sea_mask = self._faces = None
        self.shown_version, self.preview_ground = 0, False
        self.fine_info, self.room_heights, self.space_heights, self.room_fixed, self.fine_error = {}, {}, {}, {}, ""
        self.owned, self.owned_source, self.owned_cells, self.surface_info, self.plates = b"", "off", 0, {}, {}
        self.sockets, self._socket_rooms, self._failed_rooms, self._floor_rooms = [], {}, {}, {}
        self.side_banks, self.massif_rooms, self.sea_mask_current, self.land_cells, self.notes = None, {}, False, None, []
        self.water_levels, self.water_flows = gv.PackedFloat32Array(), gv.PackedVector2Array()
        self.water_marsh, self.water_sea = b"", b""
        self.water_rooms, self.water_waded, self.water_decks, self.water_steps, self.water_chunks = {}, {}, {}, [], {}
        self.water_falls, self._sheet_group, self._sheet_parted = [], gv.PackedInt32Array(), {}
        self._reach_dense, self._sheet_dense = {}, {}
        self.ledges, self.ledges_shipped = {}, False

    def dumped(self):
        return gv.native("held world_surface.gd")

    def sampler(self):
        return gv.Bound(self, "height_at", "RefCounted(world_surface.gd)::height_at")

    @classmethod
    def of_folder(cls, folder, require_heights=False):
        made = cls()
        if not made.load_file(os.path.join(folder, WORLD), require_heights=require_heights):
            raise NoLand(made.error)
        return made

    def load_file(self, path, require_heights=False):
        self.loaded, self.notes = False, []
        if not pack_exists(path):
            self.error = "No world surface at %s (tools/world_bake.py makes it)" % path
            return False
        parsed = copy.deepcopy(pack_cached(path))
        if not isinstance(parsed, dict) or int(parsed.get("schema", 0)) != SCHEMA:
            self.error = "%s is not a world surface of schema %d" % (path, SCHEMA)
            return False
        self.info = parsed
        box = self.info.get("box", {})
        self.west, self.east = int(box.get("west", 0)), int(box.get("east", -1))
        self.south, self.north = int(box.get("south", 0)), int(box.get("north", -1))
        self.width, self.height = self.east - self.west + 1, self.north - self.south + 1
        folder = os.path.dirname(path)
        self.bake_dir = folder
        spec = self.info.get("height", {})
        self.texels = max(int(spec.get("texels_per_room", 1)), 1)
        if self.width <= 0 or self.height <= 0 or int(spec.get("width", 0)) != self.width * self.texels \
                or int(spec.get("height", 0)) != self.height * self.texels:
            self.error = "%s: the height image does not cover the box" % path
            return False
        with open(os.path.join(folder, str(spec.get("file", ""))), "rb") as handle:
            raw = zlib.decompress(handle.read())
        self.baked = Image(raw, self.width * self.texels, self.height * self.texels, FORMAT["RH"])
        self.heights = self.baked
        class_spec = self.info.get("classes", {})
        if class_spec:
            self.load_sea_mask(folder, os.path.join(folder, str(class_spec.get("file", ""))), int(class_spec.get("width", 0)),
                               int(class_spec.get("height", 0)))
        if not self.detail_baked():
            self.error = "%s: height.detail_baked is not set" % path
            return False
        if not self.load_fine(folder, require_heights=require_heights):
            self.error = "%s: no fine grid (%s)" % (path, self.fine_error or "world.json names no height_fine")
            return False
        if not self.load_ownership(folder):
            return False
        if not self.load_cuts(folder):
            return False
        if not self.load_land_cells(folder) or not self.load_side_banks(folder):
            return False
        if not self.load_water(folder):
            return False
        self.loaded = True
        return True

    def detail_baked(self):
        spec = self.info.get("height")
        return isinstance(spec, dict) and bool(spec.get("detail_baked", False))

    def load_ownership(self, folder):
        self.owned, self.owned_source, self.owned_cells, self.plates = b"", "off", 0, {}
        self.sockets, self._socket_rooms, self._failed_rooms = [], {}, {}
        self.cuts, self.massif_rooms = None, {}
        self.surface_info = self.info.get("surface", {}) if isinstance(self.info.get("surface"), dict) else {}
        if self.width <= 0 or self.height <= 0:
            return True
        cells = self.width * self.height
        mask = self.surface_info.get("mask")
        if isinstance(mask, dict) and int(mask.get("width", 0)) == self.width and int(mask.get("height", 0)) == self.height:
            raw = np.frombuffer(world_io.inflate(os.path.join(folder, str(mask.get("file", "surface_mask.bin")))), np.uint8)
            self.owned = np.unpackbits(raw, bitorder="little")[:cells].astype(np.uint8).tobytes()
            self.owned_source = "data"
        if self.owned_source != "data":
            self.owned = b""
            return True
        self.owned_cells = int(np.frombuffer(self.owned, np.uint8).sum())
        if self.owned_cells == 0:
            self.owned, self.owned_source = b"", "off"
            return True
        self.load_massifs(folder)
        self.load_faces(folder)
        document = str(self.surface_info.get("document", ""))
        if document and pack_exists(os.path.join(folder, document)):
            parsed = pack_of(os.path.join(folder, document))
            if isinstance(parsed, dict) and isinstance(parsed.get("plates"), dict):
                self.plates = parsed["plates"]
            if isinstance(parsed, dict):
                self.read_sockets(parsed.get("sockets"))
        return True

    def read_sockets(self, document):
        self.sockets, self._socket_rooms, self._failed_rooms, self._floor_rooms = [], {}, {}, {}
        if not isinstance(document, dict) or not isinstance(document.get("list"), list):
            return
        for row in document["list"]:
            if not isinstance(row, dict):
                continue
            if not bool(row.get("laid", False)) or not bool(row.get("drawn", False)):
                if str(row.get("fallback", "")) == "old":
                    for rid in row.get("rooms", {}):
                        self._failed_rooms[str(rid)] = row
                continue
            self.sockets.append(row)
            for rid in row.get("rooms", {}):
                self._socket_rooms[str(rid)] = row
        for row in document.get("floor", []):
            if isinstance(row, dict) and bool(row.get("drawn", False)):
                for rid in row.get("rooms", {}):
                    self._floor_rooms.setdefault(str(rid), []).append(row)

    def floor_gem_is_way(self, rid, direction):
        return any(str(row.get("is_way", "")) == direction for row in self.floor_gems_of(rid))

    def floor_gems_of(self, rid):
        return self._floor_rooms.get(rid, [])

    def socket_of(self, rid):
        return self._socket_rooms.get(rid, {})

    def failed_socket_of(self, rid):
        return self._failed_rooms.get(rid, {})

    def socket_of_space(self, space):
        for row in self.sockets:
            if str(row.get("space", "")) == space or space in row.get("also", []):
                return row
        return {}

    def atop_floor(self, rid):
        row = self.socket_of(rid)
        if not row or str(row.get("rooms", {}).get(rid, "")) != "atop" or rid not in row.get("floors", {}):
            return math.nan
        return float(row["floors"][rid])

    def load_water(self, folder):
        self.water_levels, self.water_flows = gv.PackedFloat32Array(), gv.PackedVector2Array()
        self.water_marsh = self.water_sea = b""
        self.water_rooms, self.water_waded, self.water_decks, self.water_steps, self.water_chunks = {}, {}, {}, [], {}
        self.water_falls, self._reach_dense, self._sheet_dense = [], {}, {}
        self._sheet_group, self._sheet_parted = gv.PackedInt32Array(), {}
        if "water" not in self.surface_info:
            return True
        spec = self.surface_info["water"]
        if not isinstance(spec, dict):
            self.error = "%s: bad water metadata" % folder
            return False
        doc_path = os.path.join(folder, str(spec.get("file", "water.json")))
        if not pack_exists(doc_path):
            self.error = "%s: missing water file %s" % (folder, os.path.basename(doc_path))
            return False
        doc = pack_of(doc_path)
        if (not isinstance(doc, dict)
                or any(not isinstance(doc.get(k), list) for k in ("reaches", "steps", "waded", "falls"))
                or any(not isinstance(doc.get(k), dict) for k in ("rooms", "decks"))):
            self.error = "%s: incomplete water file %s" % (folder, os.path.basename(doc_path))
            return False
        reaches = doc["reaches"]
        size = len(reaches) + 1
        levels, flows, marsh, sea = [0.0] * size, [gv.Vector2(0.0, 0.0)] * size, bytearray(size), bytearray(size)
        for reach in reaches:
            rid = int(reach.get("id", 0))
            if rid <= 0 or rid > len(reaches):
                continue
            levels[rid] = vec32.r(float(reach.get("level", 0.0)))
            flow = reach.get("flow", [0.0, 0.0])
            flows[rid] = gv.Vector2(vec32.r(float(flow[0])), vec32.r(float(flow[1])))
            marsh[rid] = 1 if bool(reach.get("marsh", False)) else 0
            sea[rid] = 1 if bool(reach.get("sea", False)) else 0
        self.water_levels, self.water_flows = gv.PackedFloat32Array(levels), gv.PackedVector2Array(flows)
        self.water_marsh, self.water_sea = bytes(marsh), bytes(sea)
        self.water_rooms = {str(room): int(reach) for room, reach in doc["rooms"].items()}
        self.water_waded = {str(room): True for room in doc["waded"]}
        self.water_decks = {str(room): float(level) for room, level in doc["decks"].items()}
        self.water_steps = doc["steps"]
        self.water_falls = doc["falls"]
        self._sheet_group = sheet_groups(len(reaches), self.water_steps)
        self._sheet_parted = sheet_apart(self.water_steps)
        count = int(spec.get("runs_count", 0))
        if count <= 0:
            if "water_sheet" in self.surface_info:
                sheet = self.surface_info["water_sheet"]
                if not isinstance(sheet, dict) or not self.load_water_sheet(folder, sheet):
                    self.error = self.error or ("%s: bad water_sheet metadata" % folder)
                    return False
            return True
        runs_path = os.path.join(folder, str(spec.get("runs", "water.bin")))
        if not os.path.exists(runs_path):
            self.error = "%s: missing water runs %s" % (folder, os.path.basename(runs_path))
            return False
        with open(runs_path, "rb") as handle:
            raw = zlib.decompress(handle.read())
        if len(raw) != count * 16:
            self.error = "%s: truncated water runs %s" % (folder, os.path.basename(runs_path))
            return False
        runs = np.frombuffer(raw, "<i4")
        chunks = {}
        for k in range(0, len(runs), 4):
            row, first, last, reach = int(runs[k]), int(runs[k + 1]), int(runs[k + 1]) + int(runs[k + 2]), int(runs[k + 3])
            while first < last:
                end = min(last, (first // WATER_CHUNK + 1) * WATER_CHUNK)
                chunks.setdefault(gv.Vector2i(first // WATER_CHUNK, row // WATER_CHUNK), []).extend((row, first, end - first, reach))
                first = end
        self.water_chunks = {key: gv.PackedInt32Array(values) for key, values in chunks.items()}
        self._fill_reach_dense()
        sheet = self.surface_info.get("water_sheet")
        if not isinstance(sheet, dict):
            self.error = "%s: world.json names no water_sheet" % folder
            return False
        if not self.load_water_sheet(folder, sheet):
            return False
        return True

    def _fill_reach_dense(self):
        for key, runs in self.water_chunks.items():
            dense = [0] * (WATER_CHUNK * WATER_CHUNK)
            for k in range(0, len(runs), 4):
                for i in range(runs[k + 1], runs[k + 1] + runs[k + 2]):
                    dense[(runs[k] % WATER_CHUNK) * WATER_CHUNK + i % WATER_CHUNK] = runs[k + 3]
            self._reach_dense[key] = gv.PackedInt32Array(dense)

    def load_water_sheet(self, folder, spec):
        run_count, points = int(spec.get("runs_count", 0)), int(spec.get("points", 0))
        if run_count <= 0:
            if self.water_chunks:
                self.error = "%s: empty water_sheet for wet land" % folder
                return False
            return True
        path = os.path.join(folder, str(spec.get("file", "water_sheet.bin")))
        if not os.path.exists(path):
            self.error = "%s: missing water sheet %s" % (folder, os.path.basename(path))
            return False
        size = run_count * SHEET_RUN_BYTES + points * SHEET_POINT_BYTES
        with open(path, "rb") as handle:
            raw = zlib.decompress(handle.read())
        if len(raw) != size:
            self.error = "%s: water sheet %s inflates to %d bytes, not %d" % (folder, os.path.basename(path), len(raw), size)
            return False
        heads = np.frombuffer(raw, "<i4", run_count * 4).reshape(run_count, 4)
        values = np.frombuffer(raw, "<f2", points, run_count * SHEET_RUN_BYTES).astype(np.float32)
        dense = {}
        at = 0
        for row, first, length, _reach in heads.tolist():
            while length > 0:
                key = gv.Vector2i(first // WATER_CHUNK, row // WATER_CHUNK)
                take = min(length, (first // WATER_CHUNK + 1) * WATER_CHUNK - first)
                chunk = dense.get(key)
                if chunk is None:
                    chunk = dense[key] = [math.nan] * (WATER_CHUNK * WATER_CHUNK)
                base = (row % WATER_CHUNK) * WATER_CHUNK + first % WATER_CHUNK
                chunk[base:base + take] = [float(v) for v in values[at:at + take]]
                at += take
                first += take
                length -= take
        self._sheet_dense = {key: gv.PackedFloat32Array(chunk) for key, chunk in dense.items()}
        return True

    def water_level_in(self, i0, i1, j0, j1):
        best = math.nan
        for cy in range(math.floor(j0 / WATER_CHUNK), math.floor(j1 / WATER_CHUNK) + 1):
            for cx in range(math.floor(i0 / WATER_CHUNK), math.floor(i1 / WATER_CHUNK) + 1):
                runs = self.water_chunks.get(gv.Vector2i(cx, cy), ())
                for k in range(0, len(runs), 4):
                    if runs[k] < j0 or runs[k] > j1 or runs[k + 1] > i1 or runs[k + 1] + runs[k + 2] - 1 < i0:
                        continue
                    reach = runs[k + 3]
                    if 0 < reach < len(self.water_levels) and (math.isnan(best) or self.water_levels[reach] > best):
                        best = self.water_levels[reach]
        return best

    def water_level_of(self, rid):
        reach = int(self.water_rooms.get(rid, 0))
        return self.water_levels[reach] if 0 < reach < len(self.water_levels) else math.nan

    def has_water_sheet(self):
        return bool(self._sheet_dense)

    def reach_at(self, i, j):
        dense = self._reach_dense.get(gv.Vector2i(math.floor(i / WATER_CHUNK), math.floor(j / WATER_CHUNK)))
        return 0 if not dense else dense[(j % WATER_CHUNK) * WATER_CHUNK + i % WATER_CHUNK]

    def sheet_height_at(self, i, j):
        dense = self._sheet_dense.get(gv.Vector2i(math.floor(i / WATER_CHUNK), math.floor(j / WATER_CHUNK)))
        return math.nan if not dense else dense[(j % WATER_CHUNK) * WATER_CHUNK + i % WATER_CHUNK]

    def load_faces(self, folder):
        self._faces = None
        spec = self.surface_info.get("faces")
        if not isinstance(spec, dict):
            return
        image, reason = baked_file(folder, spec, FORMAT["RG8"], "faces.bin")
        if image is None:
            self.notes.append(reason)
            return
        self._faces = image

    def load_massifs(self, folder):
        path = os.path.join(folder, MASSIFS)
        if not pack_exists(path):
            return
        parsed = pack_of(path)
        if not isinstance(parsed, dict) or not isinstance(parsed.get("rooms"), dict):
            return
        for rid, row in parsed["rooms"].items():
            self.massif_rooms[str(rid)] = str(row.get("style", "sheer")) if isinstance(row, dict) else "sheer"

    def load_cuts(self, folder):
        self.cuts = None
        spec = self.surface_info.get("cuts")
        if spec is None or os.environ.get("MUME_CUTS", "").lower() == "off":
            return True
        if not isinstance(spec, dict):
            self.error = "%s: bad cuts metadata" % folder
            return False
        if self.fine is None or int(spec.get("width", 0)) != self.fine.width or int(spec.get("height", 0)) != self.fine.height:
            self.error = "%s: cuts.bin is not the fine grid's size" % folder
            return False
        image, reason = baked_file(folder, spec, FORMAT["R8"], "cuts.bin")
        if image is None:
            self.error = "%s: bad cuts raster (%s)" % (folder, reason)
            return False
        self.cuts = image
        return True

    def owns(self, x, y):
        if not self.owned or x < self.west or x > self.east or y < self.south or y > self.north:
            return False
        return self.owned[(self.north - y) * self.width + (x - self.west)] == 1

    def load_ledges(self, folder):
        self.ledges, self.ledges_shipped = {}, False
        path = os.path.join(folder, LEDGES)
        if not pack_exists(path):
            return
        parsed = pack_of(path)
        if not isinstance(parsed, dict) or not isinstance(parsed.get("ledges"), list):
            return
        for entry in parsed["ledges"]:
            if not isinstance(entry, dict):
                continue
            rooms = sorted(entry.get("rooms", []))
            course = gv.PackedVector3Array(gv.Vector3(*(vec32.r(float(n)) for n in p[:3])) for p in entry.get("course", []))
            self.ledges["|".join(rooms)] = course
        self.ledges_shipped = True

    def load_fine(self, folder, require_heights=False):
        self.load_ledges(folder)
        self.fine, self.fine_info, self.room_heights, self.space_heights, self.room_fixed = None, {}, {}, {}, {}
        self.fine_error, self.heights_path = "", ""
        spec = self.info.get("height_fine")
        if not isinstance(spec, dict):
            return False
        points, wide, deep = int(spec.get("points_per_cell", FINE_PER_CELL)), int(spec.get("width", 0)), int(spec.get("height", 0))
        if points != FINE_PER_CELL or wide != self.width * points or deep != self.height * points:
            self.fine_error = "height_fine does not cover the box at %d points a cell" % FINE_PER_CELL
            return False
        image, reason = baked_file(folder, spec, FORMAT["RH"], "height_fine.bin", "zstd")
        if image is None:
            self.fine_error = reason
            return False
        self.fine, self.fine_info = image, spec
        self.heights_path = os.path.join(folder, HEIGHTS)
        if pack_exists(self.heights_path):
            parsed = pack_cached(self.heights_path)
            if not isinstance(parsed, dict) or not isinstance(parsed.get("rooms"), dict):
                self.fine_error = "%s: bad heights record" % self.heights_path
                return False
            if require_heights and not parsed["rooms"]:
                self.fine_error = "no heights rooms at %s" % self.heights_path
                return False
            self.room_heights = parsed["rooms"]
            self.room_fixed = parsed["fixed"] if isinstance(parsed.get("fixed"), dict) else {}
            self.space_heights = parsed["spaces"] if isinstance(parsed.get("spaces"), dict) else {}
        elif require_heights:
            self.fine_error = "no heights record at %s" % self.heights_path
            return False
        return True

    def load_sea_mask(self, folder, classes_path, class_width, class_height):
        self.sea_mask, self.sea_mask_current = None, False
        spec_path = os.path.join(folder, SEA_MASK)
        if not pack_exists(spec_path):
            return
        spec = pack_of(spec_path)
        if not isinstance(spec, dict) or int(spec.get("width", 0)) != class_width or int(spec.get("height", 0)) != class_height:
            return
        image, reason = baked_file(folder, spec, FORMAT["R8"])
        if image is None:
            self.notes.append(reason)
            return
        self.sea_mask = image
        with open(classes_path, "rb") as handle:
            self.sea_mask_current = hashlib.sha256(handle.read()).hexdigest() == str(spec.get("classes_sha256", ""))

    def load_land_cells(self, folder):
        self.land_cells, reason = LandCellFacts.read(folder, self.info.get("land_cells"), self.info.get("box", {}))
        if self.land_cells is None:
            self.error = "%s: no land cells (%s)" % (folder, reason)
            return False
        return True

    def load_side_banks(self, folder):
        path = godot_variant.twin_path(os.path.join(folder, SIDE_BANKS))
        self.side_banks = WorldRows.open(path)
        if self.side_banks is None:
            self.error = "%s: no side banks (%s)" % (folder, os.path.basename(path))
            return False
        return True

    def fits(self, catalogue, layout):
        from bake.layout_py import map_layout
        if not self.loaded or catalogue is None:
            return False
        anchors = self.info.get("anchors", [])
        if not anchors:
            return True
        rooms = catalogue.rooms
        by_id = {rid: (str(r["name"]), tuple(int(n) for n in r["map_position_enu"][:3])) for rid, r in rooms.items()}
        return anchors_fit(anchors, by_id, lambda cell: [str(rooms[other]["name"]) for other in map_layout.rooms_at(layout, map_layout.WORLD, gv.Vector3i(*cell))])

    def contains(self, x, y):
        return self.west <= x <= self.east and self.south <= y <= self.north

    def height_at(self, x, y):
        if not self.loaded or not self.contains(x, y):
            return 0.0
        per = self.texels
        block = self.baked.halves()[(self.north - y) * per:(self.north - y + 1) * per, (x - self.west) * per:(x - self.west + 1) * per]
        total = 0.0
        for value in block.astype(np.float32).ravel().tolist():
            total += value
        return total / (per * per)


def anchors_fit(anchors, rooms_by_id, names_at):
    if not anchors:
        return True
    found = 0
    for anchor in anchors:
        if not isinstance(anchor, dict):
            continue
        rid, name = str(anchor.get("room", "")), str(anchor.get("name", ""))
        cell = (int(anchor.get("x", 0)), int(anchor.get("y", 0)), 0)
        entry = rooms_by_id.get(rid)
        if entry is not None and entry[0] == name and entry[1] == cell:
            found += 1
            continue
        if name in names_at(cell):
            found += 1
    return found * 10 >= len(anchors) * 7


def fits_rooms(meta, mm):
    anchors = meta.get("anchors", []) if isinstance(meta, dict) else []
    if not anchors:
        return True
    by_id, by_cell = {}, {}
    for rid, room in mm.items():
        pos = tuple(int(n) for n in room["at"][:3])
        name = str(room.get("name", ""))
        by_id[str(rid)] = (name, pos)
        by_cell.setdefault(pos, set()).add(name)
    return anchors_fit(anchors, by_id, lambda cell: by_cell.get(cell, ()))


def sheet_groups(reaches, steps):
    parent = list(range(reaches + 1))

    def root(r):
        while parent[r] != r:
            parent[r] = parent[parent[r]]
            r = parent[r]
        return r
    for step in steps:
        a, b = int(step.get("upper", 0)), int(step.get("lower", 0))
        if a <= 0 or b <= 0 or a > reaches or b > reaches or bool(step.get("fall", False)):
            continue
        ra, rb = root(a), root(b)
        if ra != rb:
            parent[max(ra, rb)] = min(ra, rb)
    for r in range(reaches + 1):
        parent[r] = root(r)
    return gv.PackedInt32Array(parent)


def sheet_apart(steps):
    pairs = {}
    for step in steps:
        if bool(step.get("fall", False)):
            a, b = int(step.get("upper", 0)), int(step.get("lower", 0))
            pairs[gv.Vector2i(min(a, b), max(a, b))] = True
    return pairs


def sheet_joined(r, q, group, parted):
    return r == q or (group[r] == group[q] and gv.Vector2i(min(r, q), max(r, q)) not in parted)
