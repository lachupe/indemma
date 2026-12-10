class_name TypedRead
extends RefCounted

# The typed reader of Variant data (FEAT.379 step 1, docs/current/plan-strict-typing-2026-11.md): parsed JSON and other
# Dictionaries read into typed values, so that the strict warnings (unsafe_call_argument, unsafe_cast) have nothing to
# say at the read. A read keeps what float(), int() and bool() of the value did before, and only adds a default where
# they failed:
#
#   num(d, key, default)     float. A float, int or bool is float() of it; a String or StringName is float() of it as
#                            before ("1.5" is 1.5, "abc" is 0.0). A missing key, null or any other type is `default`
#                            (float(null) was a script error that stopped the caller).
#   int_of(d, key, default)  int, the same way: int(2.7) is 2, int("1.5") is 1, int("abc") is 0, null is `default`.
#   flag(d, key, default)    bool: a bool, int or float is bool() of it (0 and 0.0 are false); anything else, a
#                            String too, is `default` (bool() of a String or of null was a script error).
#   text(d, key, default)    String: a String or StringName as it is, null or a missing key `default`, any other value
#                            str() of it (str(null) was "<null>").
#   dict(d, key)             the Dictionary there, or a new empty one (the same Dictionary: writes go through to `d`).
#   arr(d, key)              the Array there, or a new empty one; a Packed*Array is converted to a new Array.
#   strings(d, key)          a PackedStringArray of what arr() gives, each element through str() (as
#                            PackedStringArray(array) did).
#   fill(out, d, key)        out.assign(arr(d, key)): a typed Array filled from JSON's untyped one (a typed local fed
#                            straight from JSON fails at run time). assign() converts numbers: [1, 2.5] into Array[int]
#                            is [1, 2]; an element of another type is an engine error, as before.
#
# The same on one value: num_of(v, default), int_val(v, default), flag_of(v, default), text_of(v, default),
# dict_of(v), arr_of(v). Use a typed local where the value's type is certain (`var n: int = row["n"]`); use the reader
# where the data may hold a string, null or a missing key.

static func meta(object: Object, name: StringName) -> Variant:
	return object.get_meta(name) if object.has_meta(name) else null

static func num(d: Dictionary, key: Variant, default: float = 0.0) -> float:
	return num_of(d.get(key), default)


static func int_of(d: Dictionary, key: Variant, default: int = 0) -> int:
	return int_val(d.get(key), default)


static func flag(d: Dictionary, key: Variant, default: bool = false) -> bool:
	return flag_of(d.get(key), default)


static func text(d: Dictionary, key: Variant, default: String = "") -> String:
	return text_of(d.get(key), default)


static func dict(d: Dictionary, key: Variant) -> Dictionary:
	return dict_of(d.get(key))


static func arr(d: Dictionary, key: Variant) -> Array:
	return arr_of(d.get(key))


static func strings(d: Dictionary, key: Variant) -> PackedStringArray:
	return PackedStringArray(arr_of(d.get(key)))


static func fill(out: Array, d: Dictionary, key: Variant) -> void:
	out.assign(arr_of(d.get(key)))


static func num_of(v: Variant, default: float = 0.0) -> float:
	match typeof(v):
		TYPE_FLOAT:
			var f: float = v
			return f
		TYPE_INT:
			var i: int = v
			return float(i)
		TYPE_BOOL:
			var b: bool = v
			return float(b)
		TYPE_STRING, TYPE_STRING_NAME:
			var s: String = str(v)
			return float(s)
	return default


static func int_val(v: Variant, default: int = 0) -> int:
	match typeof(v):
		TYPE_INT:
			var i: int = v
			return i
		TYPE_FLOAT:
			var f: float = v
			return int(f)
		TYPE_BOOL:
			var b: bool = v
			return int(b)
		TYPE_STRING, TYPE_STRING_NAME:
			var s: String = str(v)
			return int(s)
	return default


static func flag_of(v: Variant, default: bool = false) -> bool:
	match typeof(v):
		TYPE_BOOL:
			var b: bool = v
			return b
		TYPE_INT:
			var i: int = v
			return bool(i)
		TYPE_FLOAT:
			var f: float = v
			return bool(f)
	return default


static func text_of(v: Variant, default: String = "") -> String:
	match typeof(v):
		TYPE_NIL:
			return default
		TYPE_STRING:
			var s: String = v
			return s
	return str(v)


static func dict_of(v: Variant) -> Dictionary:
	if v is Dictionary:
		var d: Dictionary = v
		return d
	return {}


static func arr_of(v: Variant) -> Array:
	if v is Array:
		var a: Array = v
		return a
	if typeof(v) >= TYPE_PACKED_BYTE_ARRAY and typeof(v) <= TYPE_PACKED_VECTOR4_ARRAY:
		var out: Array = []
		for item: Variant in v:
			out.append(item)
		return out
	return []
