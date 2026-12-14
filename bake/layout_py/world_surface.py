"""WorldSurface (src/shared/map/world_surface.gd) as the land layout reads it: load_file() over a land step's in/ folder (MUME_WORLD_FINE
of 8s, 8) or of_store() over a StoreSurface (land_surface.land pieces for 6e, 6w), with LandCellFacts and WorldRows (the side banks) and
GroundLand.of_surface. The one reader of a step's land for the layout port: every value as Godot's load leaves it (the .var twins as
FileAccess.get_var() decodes them, floats where Godot keeps float32 as float32), so a port reading it compares exactly with the boundary
dumps' L.json (tools/layout_dump.gd --mode=...).

Every section a stage declares is read through req() (raises NoLand on missing key, wrong type, or wrong byte/point count). Only sections
explicitly listed in OPTIONAL_BEFORE_STAGE (ledges, absent on stage 1 before step 6w plans them) may be absent before their producer runs.

Images are not decoded into Godot images: `fine`, `cuts`, `heights` are numpy arrays (rows north to south) and the Image fields hold
image_text(), the name the dumps give an Image (size, format, mipmaps, sha256 of its data). Not read: the classes image (mipmapped, drawn
only), cover_cells (drawn only), the textures."""
from __future__ import annotations

import array
import copy
import hashlib
import math
import os
import zlib
from types import SimpleNamespace

import numpy as np

from bake.layout_py import godot_values as gv
from bake.shared import code_ran, game_file, godot_variant, vec32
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
BANKS_TABLE = "banks"
KEPT = 1024
DEFLATE = "deflate"
NO_LAND, SAMPLER, FINE = 0, 1, 2
REQUIRED_SECTIONS = frozenset(("mask", "document", "sockets", "water", "cuts", "faces", "classes", "sea_mask", "massifs", "heights"))
OPTIONAL_BEFORE_STAGE = frozenset(("ledges",))
NOT_READ = ("classes", "cover_cells", "shown_classes", "height_texture", "ground_texture", "classes_texture", "sea_mask_texture",
            "faces_texture", "load_ms")


def section_optional(name, stage_has):
    return name in OPTIONAL_BEFORE_STAGE and not stage_has


class NoLand(ValueError):
    pass


def req(mapping, key, kind, where):
    if not isinstance(mapping, dict) or key not in mapping:
        raise NoLand("%s: missing required %s" % (where, key))
    value = mapping[key]
    if kind is int:
        if isinstance(value, bool) or not isinstance(value, (int, float)) or int(value) != value:
            raise NoLand("%s: %s must be an int" % (where, key))
        return int(value)
    if kind is float:
        if isinstance(value, bool) or not isinstance(value, (int, float)):
            raise NoLand("%s: %s must be a number" % (where, key))
        return float(value)
    if kind is bool:
        if not isinstance(value, bool):
            raise NoLand("%s: %s must be a bool" % (where, key))
        return value
    if not isinstance(value, kind):
        name = kind.__name__ if isinstance(kind, type) else str(kind)
        raise NoLand("%s: %s must be %s" % (where, key, name))
    return value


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


class _FolderSource:
    def __init__(self, folder):
        self.folder = folder
        self.label = folder

    def path_of(self, name):
        return os.path.join(self.folder, name)

    def exists(self, name):
        return os.path.exists(self.path_of(name))

    def read_bytes(self, name):
        with open(self.path_of(name), "rb") as handle:
            return handle.read()

    def pack_exists(self, name):
        return pack_exists(self.path_of(name))

    def pack_of(self, name):
        return pack_of(self.path_of(name))

    def pack_cached(self, name):
        return pack_cached(self.path_of(name))

    def rows_doc(self, name):
        path = godot_variant.twin_path(self.path_of(name))
        if not os.path.exists(path):
            raise NoLand("WorldRows: no row file %s" % path)
        return game_file.read_file(path), path


class _StoreSource:
    def __init__(self, surface):
        self.surface = surface
        self.folder = ""
        self.label = "store:land_surface." + surface.stage

    def path_of(self, name):
        return "%s/%s" % (self.label, name)

    def exists(self, name):
        return self.surface.exists(name)

    def read_bytes(self, name):
        return self.surface.read_bytes(name)

    def pack_exists(self, name):
        return self.surface.has_pack(name)

    def pack_of(self, name):
        return copy.deepcopy(self.surface.read_var(name))

    def pack_cached(self, name):
        return self.surface.read_var(name)

    def rows_doc(self, name):
        if not self.surface.has_pack(name):
            raise NoLand("WorldRows: no row file %s" % self.path_of(name))
        return self.surface.read_var(name), self.path_of(name)


def _as_source(source):
    return source if isinstance(source, (_FolderSource, _StoreSource)) else _FolderSource(source)


def baked_file(source, spec, fmt, default_file="", fallback_codec="deflate"):
    src = _as_source(source)
    if not isinstance(spec, dict):
        raise NoLand("%s: raster metadata must be a dict" % src.label)
    wide, deep = req(spec, "width", int, src.label), req(spec, "height", int, src.label)
    filename = req(spec, "file", str, src.label) if "file" in spec else default_file
    if not filename:
        raise NoLand("%s: raster metadata names no file" % src.label)
    path = src.path_of(filename)
    per = TEXEL_BYTES[fmt] if fmt in TEXEL_BYTES else 0
    if per == 0 or wide <= 0 or deep <= 0:
        raise NoLand("%s: world.json gives it no usable size or format (%d x %d)" % (path, wide, deep))
    if "format" in spec:
        named = req(spec, "format", str, path).split(",")[0].split(" ")[0]
        if named in ("R8", "RG8", "RGB8", "RGBA8") and FORMAT[named] != fmt:
            raise NoLand("%s: world.json says %s, the reader decodes format %d" % (path, named, fmt))
    if not src.exists(filename):
        raise NoLand("Cannot read %s" % path)
    packed = src.read_bytes(filename)
    codec = req(spec, "codec", str, path) if "codec" in spec else fallback_codec
    data = decode_fine(packed, codec).tobytes() if codec == "zstd" else zlib.decompress(packed)
    if len(data) != wide * deep * per:
        raise NoLand("%s inflates to %d bytes, not the %d world.json says (%d x %d)" % (path, len(data), wide * deep * per, wide, deep))
    return Image(data, wide, deep, fmt)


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
    def read(cls, source, spec, box):
        src = _as_source(source)
        if not isinstance(spec, dict):
            raise NoLand("%s: world.json names no land_cells (land_cells.bin, FEAT.586): rebake it" % src.label)
        west, east = req(box, "west", int, src.label), req(box, "east", int, src.label)
        south, north = req(box, "south", int, src.label), req(box, "north", int, src.label)
        wide, deep = east - west + 1, north - south + 1
        sw, sh = req(spec, "width", int, src.label), req(spec, "height", int, src.label)
        if sw != wide or sh != deep:
            raise NoLand("%s: land_cells is %d x %d, not the box's %d x %d" % (src.label, sw, sh, wide, deep))
        image = baked_file(src, spec, FORMAT["R8"], LAND_CELLS)
        return cls(west, north, wide, deep, image.data)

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
    def from_doc(cls, doc, path, required_tables=()):
        made = cls(path)
        if not isinstance(doc, dict):
            raise NoLand("WorldRows: %s is not a dict" % path)
        if req(doc, "format", str, path) != ROWS_FORMAT or req(doc, "version", int, path) != ROWS_VERSION:
            raise NoLand("WorldRows: %s is not %s v%d" % (path, ROWS_FORMAT, ROWS_VERSION))
        made.fill(doc, required_tables)
        return made

    @classmethod
    def open(cls, path, required_tables=()):
        if not os.path.exists(path):
            raise NoLand("WorldRows: no row file %s" % path)
        return cls.from_doc(game_file.read_file(path), path, required_tables)

    def dumped(self):
        return gv.native("held world_rows.gd")

    def has(self, table, key):
        held = self._tables[table] if table in self._tables else None
        return held is not None and key in held.index

    def row(self, table, key):
        held = self._tables[table] if table in self._tables else None
        if held is None or key not in held.index:
            return {}
        return dict(self._row(held, int(held.index[key])))

    def value(self, table, key, field):
        if table not in self._tables:
            raise NoLand("WorldRows %s: the file holds no table %s" % (self.path, table))
        held = self._tables[table]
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

    def fill(self, doc, required_tables=()):
        self._head = req(doc, "head", dict, self.path)
        self._defaults = req(doc, "defaults", dict, self.path)
        tables = req(doc, "tables", dict, self.path)
        for name, source in tables.items():
            where = "%s[%s]" % (self.path, name)
            packed = req(source, "packed", str, where)
            if packed not in ("", DEFLATE):
                raise NoLand("%s: unsupported packing %r" % (where, packed))
            starts = req(source, "starts", (list, tuple, array.array), where)
            index = req(source, "index", dict, where)
            raw = req(source, "bytes", (bytes, bytearray), where)
            defaults_name = req(source, "defaults", str, where)
            if defaults_name and defaults_name not in self._defaults:
                raise NoLand("%s: missing defaults table %r" % (where, defaults_name))
            nested = req(source, "nested", dict, where)
            self._tables[name] = SimpleNamespace(
                index=index, starts=gv.PackedInt64Array(starts), bytes=bytes(raw),
                defaults=self._defaults[defaults_name] if defaults_name else {}, nested=nested,
                deflated=packed == DEFLATE, sealed=False, kept={}, bound=KEPT)
        for needed in required_tables:
            if needed not in self._tables:
                raise NoLand("WorldRows %s: missing required table %s" % (self.path, needed))


class SampledFacts:
    def __init__(self, land_cells=None, side_banks=None):
        self.land_cells = land_cells
        self.side_banks = side_banks


class GroundLand:
    def __init__(self):
        self.source, self.surface, self.sampler, self.image, self.cuts = NO_LAND, None, gv.NULL_CALLABLE, None, None
        self.per, self.west, self.north, self.wide, self.deep = 1, 0, 0, 0, 0
        self.holder, self.land_cells, self.side_banks = None, None, None

    @classmethod
    def of_surface(cls, loaded):
        made = cls()
        made.surface = loaded
        if loaded is None or not loaded.loaded or loaded.fine is None:
            return made
        made._take_surface_facts(loaded)
        made.source, made.image, made.cuts, made.per = FINE, loaded.fine, loaded.cuts, FINE_PER_CELL
        made.west, made.north, made.wide, made.deep = loaded.west, loaded.north, loaded.width, loaded.height
        return made

    @classmethod
    def of_sampler(cls, reads):
        made = cls()
        if reads != gv.NULL_CALLABLE:
            made.source, made.sampler = SAMPLER, reads
            holder = reads.get_object()
            made.holder = holder
            if isinstance(holder, WorldSurface):
                made._take_surface_facts(holder)
            elif isinstance(holder, SampledFacts):
                made.land_cells = holder.land_cells
                made.side_banks = holder.side_banks
        return made

    def _take_surface_facts(self, surface):
        self.holder = surface
        if surface.land_cells is None:
            raise NoLand("%s: missing required land_cells" % (surface.bake_dir or "WorldSurface"))
        if surface.side_banks is None:
            raise NoLand("%s: missing required side_banks" % (surface.bake_dir or "WorldSurface"))
        self.land_cells = surface.land_cells
        self.side_banks = surface.side_banks


class WorldSurface:
    def __init__(self):
        self.loaded, self.error, self.bake_dir, self.heights_path, self.info = False, "", "", "", {}
        self.west = self.east = self.south = self.north = 0
        self.width = self.height = 0
        self.texels = 1
        self.heights = self.baked = self.ground = self.fine = self.cuts = self.sea_mask = self._faces = None
        self.shown_version, self.preview_ground = 0, False
        self.fine_info, self.room_heights, self.space_heights, self.room_fixed, self.fine_error = {}, {}, {}, {}, ""
        self.heights_doc = None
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
    def of_folder(cls, folder, require_heights=False, require_ledges=False):
        made = cls()
        if not made.load_file(os.path.join(folder, WORLD), require_heights=require_heights, require_ledges=require_ledges):
            raise NoLand(made.error)
        return made

    @classmethod
    def of_store(cls, surface, require_heights=False, require_ledges=False):
        made = cls()
        if not made._load_checked(_StoreSource(surface), WORLD, require_heights=require_heights, require_ledges=require_ledges):
            raise NoLand(made.error)
        return made

    def load_file(self, path, require_heights=False, require_ledges=False):
        return self._load_checked(_FolderSource(os.path.dirname(path)), os.path.basename(path),
                                  require_heights=require_heights, require_ledges=require_ledges)

    def _load_checked(self, src, world_name, require_heights=False, require_ledges=False):
        self.loaded, self.error, self.notes = False, "", []
        try:
            self._load(src, world_name, require_heights=require_heights, require_ledges=require_ledges)
        except NoLand as err:
            self.error = str(err)
            return False
        self.loaded = True
        return True

    def _load(self, src, world_name, require_heights=False, require_ledges=False):
        path = src.path_of(world_name)
        if not src.pack_exists(world_name):
            raise NoLand("No world surface at %s (tools/world_bake.py makes it)" % path)
        parsed = copy.deepcopy(src.pack_cached(world_name))
        if not isinstance(parsed, dict) or req(parsed, "schema", int, path) != SCHEMA:
            raise NoLand("%s is not a world surface of schema %d" % (path, SCHEMA))
        self.info = parsed
        box = req(self.info, "box", dict, path)
        self.west, self.east = req(box, "west", int, path), req(box, "east", int, path)
        self.south, self.north = req(box, "south", int, path), req(box, "north", int, path)
        self.width, self.height = self.east - self.west + 1, self.north - self.south + 1
        self.bake_dir = src.folder
        spec = req(self.info, "height", dict, path)
        self.texels = req(spec, "texels_per_room", int, path)
        if self.texels < 1 or self.width <= 0 or self.height <= 0 or req(spec, "width", int, path) != self.width * self.texels \
                or req(spec, "height", int, path) != self.height * self.texels:
            raise NoLand("%s: the height image does not cover the box" % path)
        if not req(spec, "detail_baked", bool, path):
            raise NoLand("%s: height.detail_baked is not set" % path)
        self.baked = baked_file(src, spec, FORMAT["RH"])
        self.heights = self.baked
        class_spec = req(self.info, "classes", dict, path)
        self.load_sea_mask(src, req(class_spec, "file", str, path),
                           req(class_spec, "width", int, path), req(class_spec, "height", int, path))
        self.surface_info = req(self.info, "surface", dict, path)
        self.load_fine(src, require_heights=require_heights, require_ledges=require_ledges)
        self.load_ownership(src)
        self.load_cuts(src)
        self.load_massifs(src)
        self.load_land_cells(src)
        self.load_side_banks(src)
        self.load_water(src)

    def detail_baked(self):
        return isinstance(self.info, dict) and "height" in self.info and isinstance(self.info["height"], dict) and "detail_baked" in self.info["height"] and bool(self.info["height"]["detail_baked"])

    def load_ownership(self, source):
        src = _as_source(source)
        self.owned, self.owned_source, self.owned_cells, self.plates = b"", "off", 0, {}
        self.sockets, self._socket_rooms, self._failed_rooms, self._floor_rooms = [], {}, {}, {}
        self._faces = None
        cells = self.width * self.height
        mask = req(self.surface_info, "mask", dict, src.label)
        mw, mh = req(mask, "width", int, src.label), req(mask, "height", int, src.label)
        if mw != self.width or mh != self.height:
            raise NoLand("%s: ownership mask is %dx%d, not box %dx%d" % (src.label, mw, mh, self.width, self.height))
        mask_file = req(mask, "file", str, src.label)
        if not src.exists(mask_file):
            raise NoLand("%s: missing ownership mask %s" % (src.label, os.path.basename(mask_file)))
        mask_bytes = zlib.decompress(src.read_bytes(mask_file))
        raw = np.frombuffer(mask_bytes, np.uint8)
        need_bytes = (cells + 7) // 8
        if len(raw) != need_bytes:
            raise NoLand("%s: ownership mask inflates to %d bytes, not %d" % (src.label, len(raw), need_bytes))
        self.owned = np.unpackbits(raw, bitorder="little")[:cells].astype(np.uint8).tobytes()
        self.owned_source = "data"
        self.owned_cells = int(np.frombuffer(self.owned, np.uint8).sum())
        if self.owned_cells == 0:
            self.owned, self.owned_source = b"", "off"
        self.load_faces(src)
        document = req(self.surface_info, "document", str, src.label)
        if not src.pack_exists(document):
            raise NoLand("%s: missing surface document %s" % (src.label, document))
        doc_path = src.path_of(document)
        parsed = src.pack_of(document)
        if not isinstance(parsed, dict):
            raise NoLand("%s: bad surface document %s" % (src.label, document))
        self.plates = req(parsed, "plates", dict, doc_path)
        self.read_sockets(req(parsed, "sockets", dict, doc_path), doc_path)

    def read_sockets(self, document, where="surface.json"):
        self.sockets, self._socket_rooms, self._failed_rooms, self._floor_rooms = [], {}, {}, {}
        rows = req(document, "list", list, where)
        for row in rows:
            if not isinstance(row, dict):
                raise NoLand("%s: socket entry must be a dict" % where)
            if not bool(row["laid"] if "laid" in row else False) or not bool(row["drawn"] if "drawn" in row else False):
                if ("fallback" in row and str(row["fallback"]) == "old") and "rooms" in row:
                    for rid in req(row, "rooms", dict, where):
                        self._failed_rooms[str(rid)] = row
                continue
            self.sockets.append(row)
            for rid in req(row, "rooms", dict, where):
                self._socket_rooms[str(rid)] = row
        if "floor" in document:
            for row in req(document, "floor", list, where):
                if not isinstance(row, dict):
                    raise NoLand("%s: floor socket entry must be a dict" % where)
                if "drawn" in row and bool(row["drawn"]):
                    for rid in req(row, "rooms", dict, where):
                        self._floor_rooms.setdefault(str(rid), []).append(row)

    def floor_gem_is_way(self, rid, direction):
        return any("is_way" in row and str(row["is_way"]) == direction for row in self.floor_gems_of(rid))

    def floor_gems_of(self, rid):
        return self._floor_rooms[rid] if rid in self._floor_rooms else []

    def socket_of(self, rid):
        return self._socket_rooms[rid] if rid in self._socket_rooms else {}

    def failed_socket_of(self, rid):
        return self._failed_rooms[rid] if rid in self._failed_rooms else {}

    def socket_of_space(self, space):
        for row in self.sockets:
            if ("space" in row and str(row["space"]) == space) or ("also" in row and space in row["also"]):
                return row
        return {}

    def atop_floor(self, rid):
        row = self.socket_of(rid)
        if not row or "rooms" not in row or rid not in row["rooms"] or str(row["rooms"][rid]) != "atop" or "floors" not in row or rid not in row["floors"]:
            return math.nan
        return float(row["floors"][rid])

    def load_water(self, source):
        src = _as_source(source)
        self.water_levels, self.water_flows = gv.PackedFloat32Array(), gv.PackedVector2Array()
        self.water_marsh = self.water_sea = b""
        self.water_rooms, self.water_waded, self.water_decks, self.water_steps, self.water_chunks = {}, {}, {}, [], {}
        self.water_falls, self._reach_dense, self._sheet_dense = [], {}, {}
        self._sheet_group, self._sheet_parted = gv.PackedInt32Array(), {}
        spec = req(self.surface_info, "water", dict, src.label)
        doc_name = req(spec, "file", str, src.label)
        if not src.pack_exists(doc_name):
            raise NoLand("%s: missing water file %s" % (src.label, os.path.basename(doc_name)))
        doc_path = src.path_of(doc_name)
        doc = src.pack_of(doc_name)
        reaches = req(doc, "reaches", list, doc_path)
        rooms = req(doc, "rooms", dict, doc_path)
        waded = req(doc, "waded", list, doc_path)
        decks = req(doc, "decks", dict, doc_path)
        steps = req(doc, "steps", list, doc_path)
        falls = req(doc, "falls", list, doc_path)
        size = len(reaches) + 1
        levels, flows, marsh, sea = [0.0] * size, [gv.Vector2(0.0, 0.0)] * size, bytearray(size), bytearray(size)
        for reach in reaches:
            rid = req(reach, "id", int, doc_path)
            if rid <= 0 or rid > len(reaches):
                continue
            levels[rid] = vec32.r(req(reach, "level", float, doc_path))
            flow = req(reach, "flow", list, doc_path) if "flow" in reach else [0.0, 0.0]
            flows[rid] = gv.Vector2(vec32.r(float(flow[0])), vec32.r(float(flow[1])))
            marsh[rid] = 1 if ("marsh" in reach and bool(reach["marsh"])) else 0
            sea[rid] = 1 if ("sea" in reach and bool(reach["sea"])) else 0
        self.water_levels, self.water_flows = gv.PackedFloat32Array(levels), gv.PackedVector2Array(flows)
        self.water_marsh, self.water_sea = bytes(marsh), bytes(sea)
        self.water_rooms = {str(room): int(reach) for room, reach in rooms.items()}
        self.water_waded = {str(room): True for room in waded}
        self.water_decks = {str(room): float(level) for room, level in decks.items()}
        self.water_steps = steps
        self.water_falls = falls
        self._sheet_group = sheet_groups(len(reaches), self.water_steps)
        self._sheet_parted = sheet_apart(self.water_steps)
        count = req(spec, "runs_count", int, src.label)
        if count < 0:
            raise NoLand("%s: negative water runs_count %d" % (src.label, count))
        if count == 0:
            if "water_sheet" in self.surface_info:
                self.load_water_sheet(src, req(self.surface_info, "water_sheet", dict, src.label))
            return
        runs_name = req(spec, "runs", str, src.label)
        if not src.exists(runs_name):
            raise NoLand("%s: missing water runs %s" % (src.label, os.path.basename(runs_name)))
        raw = zlib.decompress(src.read_bytes(runs_name))
        if len(raw) != count * 16:
            raise NoLand("%s: truncated water runs %s" % (src.label, os.path.basename(runs_name)))
        runs = np.frombuffer(raw, "<i4")
        chunks = {}
        for k in range(0, len(runs), 4):
            row, first, length, reach = int(runs[k]), int(runs[k + 1]), int(runs[k + 2]), int(runs[k + 3])
            if length <= 0:
                raise NoLand("%s: water run has non-positive length %d" % (src.label, length))
            last = first + length
            while first < last:
                end = min(last, (first // WATER_CHUNK + 1) * WATER_CHUNK)
                chunks.setdefault(gv.Vector2i(first // WATER_CHUNK, row // WATER_CHUNK), []).extend((row, first, end - first, reach))
                first = end
        self.water_chunks = {key: gv.PackedInt32Array(values) for key, values in chunks.items()}
        self._fill_reach_dense()
        sheet = req(self.surface_info, "water_sheet", dict, src.label)
        self.load_water_sheet(src, sheet)

    def _fill_reach_dense(self):
        for key, runs in self.water_chunks.items():
            dense = [0] * (WATER_CHUNK * WATER_CHUNK)
            for k in range(0, len(runs), 4):
                for i in range(runs[k + 1], runs[k + 1] + runs[k + 2]):
                    dense[(runs[k] % WATER_CHUNK) * WATER_CHUNK + i % WATER_CHUNK] = runs[k + 3]
            self._reach_dense[key] = gv.PackedInt32Array(dense)

    def load_water_sheet(self, source, spec):
        src = _as_source(source)
        run_count = req(spec, "runs_count", int, src.label)
        points = req(spec, "points", int, src.label)
        if run_count < 0 or points < 0:
            raise NoLand("%s: invalid water_sheet counts (%d runs, %d points)" % (src.label, run_count, points))
        if run_count == 0:
            if self.water_chunks or points != 0:
                raise NoLand("%s: empty water_sheet for wet land (%d points)" % (src.label, points))
            return
        if points <= 0:
            raise NoLand("%s: water_sheet has %d runs but %d points" % (src.label, run_count, points))
        sheet_name = req(spec, "file", str, src.label)
        if not src.exists(sheet_name):
            raise NoLand("%s: missing water sheet %s" % (src.label, os.path.basename(sheet_name)))
        size = run_count * SHEET_RUN_BYTES + points * SHEET_POINT_BYTES
        raw = zlib.decompress(src.read_bytes(sheet_name))
        if len(raw) != size:
            raise NoLand("%s: water sheet %s inflates to %d bytes, not %d" % (src.label, os.path.basename(sheet_name), len(raw), size))
        heads = np.frombuffer(raw, "<i4", run_count * 4).reshape(run_count, 4)
        lengths = heads[:, 2]
        if np.any(lengths <= 0) or int(lengths.sum()) != points:
            raise NoLand("%s: water sheet run lengths (%d) do not match declared points (%d)" % (src.label, int(lengths.sum()), points))
        values = np.frombuffer(raw, "<f2", points, run_count * SHEET_RUN_BYTES).astype(np.float32)
        dense = {}
        at = 0
        for row, first, length, _reach in heads.tolist():
            while length > 0:
                key = gv.Vector2i(first // WATER_CHUNK, row // WATER_CHUNK)
                take = min(length, (first // WATER_CHUNK + 1) * WATER_CHUNK - first)
                chunk = dense[key] if key in dense else None
                if chunk is None:
                    chunk = dense[key] = [math.nan] * (WATER_CHUNK * WATER_CHUNK)
                base = (row % WATER_CHUNK) * WATER_CHUNK + first % WATER_CHUNK
                chunk[base:base + take] = [float(v) for v in values[at:at + take]]
                at += take
                first += take
                length -= take
        self._sheet_dense = {key: gv.PackedFloat32Array(chunk) for key, chunk in dense.items()}

    def water_level_in(self, i0, i1, j0, j1):
        best = math.nan
        for cy in range(math.floor(j0 / WATER_CHUNK), math.floor(j1 / WATER_CHUNK) + 1):
            for cx in range(math.floor(i0 / WATER_CHUNK), math.floor(i1 / WATER_CHUNK) + 1):
                key = gv.Vector2i(cx, cy)
                runs = self.water_chunks[key] if key in self.water_chunks else ()
                for k in range(0, len(runs), 4):
                    if runs[k] < j0 or runs[k] > j1 or runs[k + 1] > i1 or runs[k + 1] + runs[k + 2] - 1 < i0:
                        continue
                    reach = runs[k + 3]
                    if 0 < reach < len(self.water_levels) and (math.isnan(best) or self.water_levels[reach] > best):
                        best = self.water_levels[reach]
        return best

    def water_level_of(self, rid):
        reach = int(self.water_rooms[rid]) if rid in self.water_rooms else 0
        return self.water_levels[reach] if 0 < reach < len(self.water_levels) else math.nan

    def has_water_sheet(self):
        return bool(self._sheet_dense)

    def reach_at(self, i, j):
        key = gv.Vector2i(math.floor(i / WATER_CHUNK), math.floor(j / WATER_CHUNK))
        dense = self._reach_dense[key] if key in self._reach_dense else None
        return 0 if not dense else dense[(j % WATER_CHUNK) * WATER_CHUNK + i % WATER_CHUNK]

    def sheet_height_at(self, i, j):
        key = gv.Vector2i(math.floor(i / WATER_CHUNK), math.floor(j / WATER_CHUNK))
        dense = self._sheet_dense[key] if key in self._sheet_dense else None
        return math.nan if not dense else dense[(j % WATER_CHUNK) * WATER_CHUNK + i % WATER_CHUNK]

    def load_faces(self, source):
        src = _as_source(source)
        self._faces = baked_file(src, req(self.surface_info, "faces", dict, src.label), FORMAT["RG8"], "faces.bin")

    def load_massifs(self, source):
        src = _as_source(source)
        self.massif_rooms = {}
        if not src.pack_exists(MASSIFS):
            raise NoLand("%s: missing required %s" % (src.label, MASSIFS))
        path = src.path_of(MASSIFS)
        parsed = src.pack_of(MASSIFS)
        rooms = req(parsed, "rooms", dict, path)
        for rid, row in rooms.items():
            if not isinstance(row, dict):
                raise NoLand("%s: massif room %s must be a dict" % (path, rid))
            self.massif_rooms[str(rid)] = req(row, "style", str, path) if "style" in row else "sheer"

    def load_cuts(self, source):
        src = _as_source(source)
        self.cuts = None
        if os.environ.get("MUME_CUTS", "").lower() == "off":
            return
        spec = req(self.surface_info, "cuts", dict, src.label)
        if self.fine is None or req(spec, "width", int, src.label) != self.fine.width or req(spec, "height", int, src.label) != self.fine.height:
            raise NoLand("%s: cuts.bin is not the fine grid's size" % src.label)
        self.cuts = baked_file(src, spec, FORMAT["R8"], "cuts.bin")

    def owns(self, x, y):
        if not self.owned or x < self.west or x > self.east or y < self.south or y > self.north:
            return False
        return self.owned[(self.north - y) * self.width + (x - self.west)] == 1

    def load_ledges(self, source, stage_has=False):
        src = _as_source(source)
        self.ledges, self.ledges_shipped = {}, False
        if not src.pack_exists(LEDGES):
            if section_optional("ledges", stage_has):
                return
            raise NoLand("%s: missing required %s" % (src.label, LEDGES))
        path = src.path_of(LEDGES)
        parsed = src.pack_of(LEDGES)
        entries = req(parsed, "ledges", list, path)
        for entry in entries:
            if not isinstance(entry, dict):
                raise NoLand("%s: ledge entry must be a dict" % path)
            rooms = sorted(req(entry, "rooms", list, path))
            course = gv.PackedVector3Array(gv.Vector3(*(vec32.r(float(n)) for n in p[:3])) for p in req(entry, "course", list, path))
            self.ledges["|".join(rooms)] = course
        self.ledges_shipped = True

    def load_fine(self, source, require_heights=False, require_ledges=False):
        src = _as_source(source)
        self.load_ledges(src, stage_has=require_ledges or "ledges" in self.info)
        self.fine, self.fine_info, self.room_heights, self.space_heights, self.room_fixed = None, {}, {}, {}, {}
        self.fine_error, self.heights_path, self.heights_doc = "", "", None
        spec = req(self.info, "height_fine", dict, src.label)
        points = req(spec, "points_per_cell", int, src.label) if "points_per_cell" in spec else FINE_PER_CELL
        wide, deep = req(spec, "width", int, src.label), req(spec, "height", int, src.label)
        if points != FINE_PER_CELL or wide != self.width * points or deep != self.height * points:
            self.fine_error = "height_fine does not cover the box at %d points a cell" % FINE_PER_CELL
            raise NoLand("%s: no fine grid (%s)" % (src.label, self.fine_error))
        self.fine = baked_file(src, spec, FORMAT["RH"], "height_fine.bin", "zstd")
        self.fine_info = spec
        self.heights_path = src.path_of(HEIGHTS)
        if not src.pack_exists(HEIGHTS):
            self.fine_error = "no heights record at %s" % self.heights_path
            raise NoLand(self.fine_error)
        parsed = src.pack_cached(HEIGHTS)
        self.heights_doc = parsed
        rooms = req(parsed, "rooms", dict, self.heights_path)
        if require_heights and not rooms:
            self.fine_error = "no heights rooms at %s" % self.heights_path
            raise NoLand(self.fine_error)
        self.room_heights = rooms
        self.room_fixed = req(parsed, "fixed", dict, self.heights_path)
        self.space_heights = req(parsed, "spaces", dict, self.heights_path)

    def load_sea_mask(self, source, classes_name, class_width, class_height):
        src = _as_source(source)
        self.sea_mask, self.sea_mask_current = None, False
        if not src.pack_exists(SEA_MASK):
            raise NoLand("%s: missing required %s" % (src.label, SEA_MASK))
        spec_path = src.path_of(SEA_MASK)
        spec = src.pack_of(SEA_MASK)
        if req(spec, "width", int, spec_path) != class_width or req(spec, "height", int, spec_path) != class_height:
            raise NoLand("%s: sea_mask size does not match classes (%dx%d)" % (spec_path, class_width, class_height))
        self.sea_mask = baked_file(src, spec, FORMAT["R8"])
        if not src.exists(classes_name):
            raise NoLand("%s: missing classes file %s" % (src.label, os.path.basename(classes_name)))
        self.sea_mask_current = hashlib.sha256(src.read_bytes(classes_name)).hexdigest() == req(spec, "classes_sha256", str, spec_path)

    def load_land_cells(self, source):
        src = _as_source(source)
        self.land_cells = LandCellFacts.read(src, req(self.info, "land_cells", dict, src.label), req(self.info, "box", dict, src.label))

    def load_side_banks(self, source):
        src = _as_source(source)
        doc, path = src.rows_doc(SIDE_BANKS)
        self.side_banks = WorldRows.from_doc(doc, path, required_tables=(BANKS_TABLE,))

    def fits(self, catalogue, layout):
        from bake.layout_py import map_layout
        if not self.loaded or catalogue is None:
            return False
        if "anchors" not in self.info:
            return True
        anchors = req(self.info, "anchors", list, self.bake_dir)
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
        rid = str(req(anchor, "room", (str, int), "anchor"))
        name = req(anchor, "name", str, "anchor")
        cell = (req(anchor, "x", int, "anchor"), req(anchor, "y", int, "anchor"), 0)
        entry = rooms_by_id[rid] if rid in rooms_by_id else None
        if entry is not None and entry[0] == name and entry[1] == cell:
            found += 1
            continue
        if name in names_at(cell):
            found += 1
    return found * 10 >= len(anchors) * 7


def fits_rooms(meta, mm):
    if not isinstance(meta, dict) or "anchors" not in meta:
        return True
    anchors = req(meta, "anchors", list, "world.json")
    if not anchors:
        return True
    by_id, by_cell = {}, {}
    for rid, room in mm.items():
        pos = tuple(int(n) for n in room["at"][:3])
        name = str(room["name"]) if "name" in room else ""
        by_id[str(rid)] = (name, pos)
        by_cell.setdefault(pos, set()).add(name)
    return anchors_fit(anchors, by_id, lambda cell: by_cell[cell] if cell in by_cell else ())


def sheet_groups(reaches, steps):
    parent = list(range(reaches + 1))

    def root(r):
        while parent[r] != r:
            parent[r] = parent[parent[r]]
            r = parent[r]
        return r
    for step in steps:
        a, b = req(step, "upper", int, "water.steps"), req(step, "lower", int, "water.steps")
        if a <= 0 or b <= 0 or a > reaches or b > reaches or ("fall" in step and bool(step["fall"])):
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
        if "fall" in step and bool(step["fall"]):
            a, b = req(step, "upper", int, "water.steps"), req(step, "lower", int, "water.steps")
            pairs[gv.Vector2i(min(a, b), max(a, b))] = True
    return pairs


def sheet_joined(r, q, group, parted):
    return r == q or (group[r] == group[q] and gv.Vector2i(min(r, q), max(r, q)) not in parted)
