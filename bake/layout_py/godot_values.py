from __future__ import annotations

import base64
import json
import math
from collections import namedtuple

Vector2 = namedtuple("Vector2", "x y")
Vector2i = namedtuple("Vector2i", "x y")
Vector3 = namedtuple("Vector3", "x y z")
Vector3i = namedtuple("Vector3i", "x y z")
Vector4 = namedtuple("Vector4", "x y z w")
Vector4i = namedtuple("Vector4i", "x y z w")
Rect2 = namedtuple("Rect2", "x y w h")
Rect2i = namedtuple("Rect2i", "x y w h")
Color = namedtuple("Color", "r g b a")
Quaternion = namedtuple("Quaternion", "x y z w")
Plane = namedtuple("Plane", "nx ny nz d")
AABB = namedtuple("AABB", "x y z w h d")
Transform2D = namedtuple("Transform2D", "xx xy yx yy ox oy")
Basis = namedtuple("Basis", "xx xy xz yx yy yz zx zy zz")
Transform3D = namedtuple("Transform3D", "xx xy xz yx yy yz zx zy zz ox oy oz")
Opaque = namedtuple("Opaque", "kind text")

TUPLES = {"v2": Vector2, "v2i": Vector2i, "v3": Vector3, "v3i": Vector3i, "v4": Vector4, "v4i": Vector4i, "r2": Rect2, "r2i": Rect2i,
          "c": Color, "q": Quaternion, "pl": Plane, "aabb": AABB, "t2": Transform2D, "b3": Basis, "t3": Transform3D}
INTEGRAL = {"v2i", "v3i", "v4i", "r2i"}
TAG_OF = {kind: tag for tag, kind in TUPLES.items()}
OPAQUE = ("np", "native", "callable", "signal", "rid", "freed", "unknown")


class PackedInt32Array(list):
    tag = "pi32"


class PackedInt64Array(list):
    tag = "pi64"


class PackedFloat32Array(list):
    tag = "pf32"


class PackedFloat64Array(list):
    tag = "pf64"


class PackedStringArray(list):
    tag = "ps"


class PackedVector2Array(list):
    tag = "pv2"


class PackedVector3Array(list):
    tag = "pv3"


class PackedColorArray(list):
    tag = "pc"


PACKED = {kind.tag: kind for kind in (PackedInt32Array, PackedInt64Array, PackedFloat32Array, PackedFloat64Array, PackedStringArray,
                                      PackedVector2Array, PackedVector3Array, PackedColorArray)}
PACKED_ITEM = {"pv2": (Vector2, 2), "pv3": (Vector3, 3), "pc": (Color, 4)}


class GodotObject:
    __slots__ = ("cls", "props", "meta")

    def __init__(self, cls, props=None, meta=None):
        self.cls = cls
        self.props = {} if props is None else props
        self.meta = {} if meta is None else meta

    def __getattr__(self, name):
        try:
            return object.__getattribute__(self, "props")[name]
        except KeyError:
            raise AttributeError(name) from None

    def __repr__(self):
        return "GodotObject(%s, %d props)" % (self.cls or "?", len(self.props))


class DuplicateKey(ValueError):
    pass


def number(value):
    if isinstance(value, dict):
        return {"nan": math.nan, "inf": math.inf, "-inf": -math.inf, "-0": -0.0}[value["f"]]
    return value


def _float(value):
    return float(number(value))


class Decoder:
    def __init__(self):
        self.table = {}
        self.unchecked = set()

    def _unchecked(self, made):
        if made:
            self.unchecked.add(id(made))
        return made

    def decode(self, tree):
        if isinstance(tree, list):
            return self._unchecked([self.decode(item) for item in tree])
        if not isinstance(tree, dict):
            return tree
        if "ref" in tree:
            return self.table[tree["ref"]]
        if "d" in tree:
            made = {}
            if "id" in tree:
                self.table[tree["id"]] = made
            for key, value in tree["d"]:
                key = self.decode(key)
                if key in made:
                    raise DuplicateKey("a Godot dictionary holds two keys Python takes for one: %r" % (key,))
                made[key] = self.decode(value)
            return made if "id" in tree else self._unchecked(made)
        if "a" in tree:
            made = []
            if "id" in tree:
                self.table[tree["id"]] = made
            made.extend(self.decode(item) for item in tree["a"])
            return made if "id" in tree else self._unchecked(made)
        if "o" in tree:
            made = GodotObject(tree["o"])
            self.table[tree["id"]] = made
            for name, value in tree["p"]:
                made.props[name] = self.decode(value)
            for name, value in tree.get("m", []):
                made.meta[name] = self.decode(value)
            return made
        if "f" in tree:
            return number(tree)
        (tag, value), = tree.items()
        if tag in TUPLES:
            return TUPLES[tag](*(int(v) if tag in INTEGRAL else _float(v) for v in value))
        if tag in PACKED_ITEM:
            kind, width = PACKED_ITEM[tag]
            flat = [_float(v) for v in value]
            return PACKED[tag](kind(*flat[i:i + width]) for i in range(0, len(flat), width))
        if tag in ("pf32", "pf64"):
            return PACKED[tag](_float(v) for v in value)
        if tag in PACKED:
            return PACKED[tag](value)
        if tag == "pb":
            return base64.b64decode(value)
        if tag in OPAQUE:
            return Opaque(tag, value)
        raise ValueError("not a Godot value tag: %r" % tag)


def decode(tree):
    return Decoder().decode(tree)


class Encoder:
    def __init__(self):
        self.ids = {}
        self.next = 0

    def _take(self, value):
        self.ids[id(value)] = (self.next, value)
        self.next += 1
        return self.next - 1

    def _seen(self, value):
        known = self.ids.get(id(value))
        return known[0] if known is not None and known[1] is value else None

    def encode(self, value):
        if value is None or isinstance(value, (bool, str)):
            return value
        if isinstance(value, int):
            return value
        if isinstance(value, float):
            return self.real(value)
        if isinstance(value, Opaque):
            return {value.kind: value.text}
        if isinstance(value, tuple) and type(value) in TAG_OF:
            tag = TAG_OF[type(value)]
            return {tag: [int(v) if tag in INTEGRAL else self.real(float(v)) for v in value]}
        if isinstance(value, bytes):
            return {"pb": base64.b64encode(value).decode("ascii")}
        if type(value) in PACKED.values():
            if value.tag in PACKED_ITEM:
                return {value.tag: [self.real(float(v)) for item in value for v in item]}
            if value.tag in ("pf32", "pf64"):
                return {value.tag: [self.real(float(v)) for v in value]}
            return {value.tag: list(value)}
        if isinstance(value, (GodotObject, dict, list)):
            seen = self._seen(value)
            if seen is not None:
                return {"ref": seen}
        if isinstance(value, GodotObject):
            made = {"id": self._take(value), "o": value.cls}
            made["p"] = [[name, self.encode(item)] for name, item in value.props.items()]
            made["m"] = [[name, self.encode(item)] for name, item in value.meta.items()]
            return made
        if isinstance(value, dict):
            if not value:
                return {"d": []}
            made = {"id": self._take(value)}
            made["d"] = [[self.encode(k), self.encode(v)] for k, v in value.items()]
            return made
        if isinstance(value, list):
            if not value:
                return []
            made = {"id": self._take(value)}
            made["a"] = [self.encode(item) for item in value]
            return made
        raise TypeError("no Godot value for %r" % type(value))

    @staticmethod
    def real(value):
        if math.isnan(value):
            return {"f": "nan"}
        if math.isinf(value):
            return {"f": "inf" if value > 0 else "-inf"}
        if value == 0.0 and math.copysign(1.0, value) < 0:
            return {"f": "-0"}
        return value


def encode(value):
    return Encoder().encode(value)


def parse_json(text):
    return json.loads(text, parse_int=float)


def load_json(path):
    with open(path, encoding="utf-8") as handle:
        return parse_json(handle.read())


def native(kind):
    return Opaque("native", kind)


NULL_CALLABLE = Opaque("callable", "null::null")


class Bound(Opaque):
    def __new__(cls, target, method, text):
        made = super().__new__(cls, "callable", text)
        made.target, made.method = target, method
        return made

    def __call__(self, *arguments):
        return getattr(self.target, self.method)(*arguments)

    def get_object(self):
        return self.target


def dumped(value):
    view = getattr(value, "dumped", None)
    return view() if callable(view) and not isinstance(value, type) else value


def float_text(value):
    if math.isnan(value):
        return "nan"
    if math.isinf(value):
        return "inf" if value > 0 else "inf_neg"
    if value == 0.0:
        return "0.0"
    text = repr(float(value))
    return text if any(c in text for c in ".eE") else text + ".0"


def var_to_str(value, typed=None):
    """GDScript's var_to_str() of a value of the JSON kinds (int, float, String, Array, Dictionary with its keys sorted): `typed` names a typed
    array's element type."""
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, int):
        return str(value)
    if isinstance(value, float):
        return float_text(value)
    if isinstance(value, str):
        return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'
    if isinstance(value, list):
        body = "[" + ", ".join(var_to_str(item) for item in value) + "]"
        return "%s(%s)" % (typed, body) if typed else body
    if isinstance(value, dict):
        if not value:
            return "{}"
        return "{\n" + ",\n".join("%s: %s" % (var_to_str(key), var_to_str(value[key])) for key in sorted(value, key=str)) + "\n}"
    raise TypeError("no var_to_str for %r" % type(value))


def godot_str(value):
    """GDScript's str() of a String, int or float."""
    if isinstance(value, float):
        return float_text(value) if not value.is_integer() else "%d.0" % value
    return str(value)


JSON_DIGITS = 14
JSON_FULL_DIGITS = 17
MAX_DECIMALS = 32
JSON_ESCAPES = (("\\", "\\\\"), ("\b", "\\b"), ("\f", "\\f"), ("\n", "\\n"), ("\r", "\\r"), ("\t", "\\t"), ("\v", "\\v"), ("\"", "\\\""))


def num_text(value, decimals):
    if math.isnan(value):
        return "nan"
    if math.isinf(value):
        return "-inf" if value < 0 else "inf"
    text = "%.*f" % (min(decimals, MAX_DECIMALS), value)
    if "." in text:
        text = text.rstrip("0").rstrip(".")
    return text


def json_float(value, full_precision=False):
    if value == 0.0:
        return "0.0"
    digits = JSON_FULL_DIGITS if full_precision else JSON_DIGITS
    text = num_text(value, max(1, digits - math.floor(math.log10(abs(value)))))
    return text if "." in text or not math.isfinite(value) else text + ".0"


def json_escape(text):
    for plain, escaped in JSON_ESCAPES:
        text = text.replace(plain, escaped)
    return text


def stringify(value, indent="", sort_keys=True, full_precision=False, numbers_as_float=False):
    """Godot's JSON.stringify(value, indent, sort_keys, full_precision) of a value of the JSON kinds."""
    out = []
    _stringify(value, indent, 0, sort_keys, full_precision, numbers_as_float, out)
    return "".join(out)


def _stringify(value, indent, depth, sort_keys, full_precision, numbers_as_float, out):
    colon, end = (": ", "\n") if indent else (":", "")
    if value is None:
        out.append("null")
    elif isinstance(value, bool):
        out.append("true" if value else "false")
    elif isinstance(value, int):
        out.append(json_float(float(value), full_precision) if numbers_as_float else str(value))
    elif isinstance(value, float):
        out.append(json_float(value, full_precision))
    elif isinstance(value, str):
        out.append("\"" + json_escape(value) + "\"")
    elif isinstance(value, (list, tuple)):
        if not value:
            out.append("[]")
            return
        out.append("[" + end)
        for index, item in enumerate(value):
            if index:
                out.append("," + end)
            out.append(indent * (depth + 1))
            _stringify(item, indent, depth + 1, sort_keys, full_precision, numbers_as_float, out)
        out.append(end + indent * depth + "]")
    elif isinstance(value, dict):
        if not value:
            out.append("{}")
            return
        out.append("{" + end)
        keys = sorted(value, key=str) if sort_keys else list(value)
        for index, key in enumerate(keys):
            if index:
                out.append("," + end)
            out.append(indent * (depth + 1) + "\"" + json_escape(str(key)) + "\"" + colon)
            _stringify(value[key], indent, depth + 1, sort_keys, full_precision, numbers_as_float, out)
        out.append(end + indent * depth + "}")
    else:
        raise TypeError("no JSON text for %r" % type(value))


def whole_numbers(value):
    """JsonFile.whole_numbers(): a copy with every exactly whole finite float below 9e15 an int."""
    if isinstance(value, float):
        return int(value) if math.isfinite(value) and value == round(value) and abs(value) < 9.0e15 else value
    if isinstance(value, dict):
        return {key: whole_numbers(item) for key, item in value.items()}
    if isinstance(value, list):
        return [whole_numbers(item) for item in value]
    return value


def as_godot_json(value):
    """Match Godot's JSON.parse_string / parse_json(parse_int=float): every int (not bool) as float."""
    if isinstance(value, bool):
        return value
    if isinstance(value, int):
        return float(value)
    if isinstance(value, dict):
        return {key: as_godot_json(item) for key, item in value.items()}
    if isinstance(value, list):
        return [as_godot_json(item) for item in value]
    return value
