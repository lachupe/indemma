# tier: fast
extends "res://tests/test_support.gd"

# TypedRead (src/shared/core/typed_read.gd, FEAT.379 step 1): a read gives what float(), int() and bool() of the value
# gave, and its default where they failed (null, a missing key, a type they do not take); typed arrays filled from
# JSON's untyped ones.
#
#   ./run.sh --headless --script tests/typed_read_smoke.gd

var failed: bool = false

func run() -> void:
	var d: Dictionary = {"f": 2.7, "i": 3, "t": true, "no": false, "s": "1.5", "word": "abc", "empty": "", "nil": null,
		"sn": &"7", "list": [1, 2.5, "x"], "nums": [1, 2.5], "words": ["a", 2], "sub": {"k": 1}, "packed": PackedInt32Array([4, 5]),
		"vec": Vector2(1, 2)}
	# num: as float() of it; default where float() failed.
	check_eq(TypedRead.num(d, "f"), 2.7, "num of a float")
	check_eq(TypedRead.num(d, "i"), 3.0, "num of an int")
	check_eq(TypedRead.num(d, "t"), 1.0, "num of true")
	check_eq(TypedRead.num(d, "s"), 1.5, "num of a numeric string, as float(\"1.5\")")
	check_eq(TypedRead.num(d, "word"), 0.0, "num of a word, as float(\"abc\")")
	check_eq(TypedRead.num(d, "sn"), 7.0, "num of a StringName")
	check_eq(TypedRead.num(d, "nil", 4.0), 4.0, "num of null is the default")
	check_eq(TypedRead.num(d, "missing", 4.0), 4.0, "num of a missing key is the default")
	check_eq(TypedRead.num(d, "missing"), 0.0, "num's default is 0.0")
	check_eq(TypedRead.num(d, "list", 4.0), 4.0, "num of an Array is the default")
	check_eq(TypedRead.num(d, "vec", 4.0), 4.0, "num of a Vector2 is the default")
	# int_of: as int(): truncation, int("1.5") is 1.
	check_eq(TypedRead.int_of(d, "f"), 2, "int_of 2.7 truncates")
	check_eq(TypedRead.int_of({"n": -2.7}, "n"), -2, "int_of -2.7 truncates towards zero")
	check_eq(TypedRead.int_of(d, "i"), 3, "int_of an int")
	check_eq(TypedRead.int_of(d, "s"), 1, "int_of \"1.5\" is 1, as int(\"1.5\")")
	check_eq(TypedRead.int_of(d, "word"), 0, "int_of a word is 0")
	check_eq(TypedRead.int_of(d, "t"), 1, "int_of true")
	check_eq(TypedRead.int_of(d, "nil", -1), -1, "int_of null is the default")
	check_eq(TypedRead.int_of(d, "missing", -1), -1, "int_of a missing key is the default")
	check(typeof(TypedRead.int_of(d, "f")) == TYPE_INT, "int_of gives an int")
	# Risk 3 of the plan: a JSON number is a float, its int_of an int, so a division by an int truncates.
	check_eq(TypedRead.num({"n": 5.0}, "n") / 2, 2.5, "a num divided by 2 keeps its fraction")
	# flag: as bool() of a number; a String (bool() failed on it) and null are the default.
	check_eq(TypedRead.flag(d, "t"), true, "flag of true")
	check_eq(TypedRead.flag(d, "no", true), false, "flag of false is false whatever the default")
	check_eq(TypedRead.flag(d, "i"), true, "flag of 3")
	check_eq(TypedRead.flag({"z": 0.0}, "z", true), false, "flag of 0.0 is false")
	check_eq(TypedRead.flag(d, "f"), true, "flag of 2.7")
	check_eq(TypedRead.flag(d, "s", true), true, "flag of a String is the default")
	check_eq(TypedRead.flag(d, "s"), false, "flag's default is false")
	check_eq(TypedRead.flag(d, "nil", true), true, "flag of null is the default")
	check_eq(TypedRead.flag(d, "missing", true), true, "flag of a missing key is the default")
	# text: the String as it is, str() of other values, the default for null and a missing key.
	check_eq(TypedRead.text(d, "word"), "abc", "text of a String")
	check_eq(TypedRead.text(d, "empty", "x"), "", "text of an empty String is empty, not the default")
	check_eq(TypedRead.text(d, "i"), "3", "text of an int is str() of it")
	check_eq(TypedRead.text(d, "f"), "2.7", "text of a float is str() of it")
	check_eq(TypedRead.text(d, "sn"), "7", "text of a StringName")
	check_eq(TypedRead.text(d, "nil", "x"), "x", "text of null is the default")
	check_eq(TypedRead.text(d, "missing", "x"), "x", "text of a missing key is the default")
	# dict and arr: the same container, or a new empty one.
	var sub: Dictionary = TypedRead.dict(d, "sub")
	sub["w"] = 2
	check_eq(TypedRead.dict(d, "sub").get("w"), 2, "dict gives the Dictionary itself, writes go through")
	check(TypedRead.dict(d, "list").is_empty() and TypedRead.dict(d, "missing").is_empty(), "dict of a non-Dictionary is empty")
	check_eq(TypedRead.arr(d, "list").size(), 3, "arr of an Array")
	check(TypedRead.arr(d, "list") == d["list"], "arr gives the Array itself")
	check_eq(TypedRead.arr(d, "packed"), [4, 5], "arr of a packed array is its elements")
	check(TypedRead.arr(d, "sub").is_empty() and TypedRead.arr(d, "nil").is_empty(), "arr of a non-Array is empty")
	check_eq(TypedRead.strings(d, "words"), PackedStringArray(["a", "2"]), "strings converts each element as PackedStringArray()")
	check(TypedRead.strings(d, "missing").is_empty(), "strings of a missing key is empty")
	# fill: assign() into a typed Array, numbers converted.
	var ints: Array[int] = []
	TypedRead.fill(ints, d, "nums")
	var want_ints: Array[int] = [1, 2]
	check_eq(ints, want_ints, "fill converts [1, 2.5] into Array[int] [1, 2]")
	var floats: Array[float] = []
	TypedRead.fill(floats, d, "nums")
	var want_floats: Array[float] = [1.0, 2.5]
	check_eq(floats, want_floats, "fill into Array[float]")
	var none: Array[String] = ["kept?"]
	TypedRead.fill(none, d, "missing")
	check(none.is_empty(), "fill from a missing key empties the target")
	# The one-value forms.
	check_eq(TypedRead.num_of("2.5"), 2.5, "num_of a numeric string")
	check_eq(TypedRead.int_val(null, 9), 9, "int_val of null is the default")
	check_eq(TypedRead.flag_of(1), true, "flag_of 1")
	check_eq(TypedRead.text_of(null), "", "text_of null")
	check(TypedRead.dict_of([1]).is_empty() and TypedRead.arr_of({}).is_empty(), "dict_of / arr_of of the wrong type")
	if failed:
		print("typed read smoke FAILED")
		end_test(1)
	else:
		print("typed read smoke OK")
		end_test(0)
