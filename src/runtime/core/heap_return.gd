class_name HeapReturn
extends RefCounted

const KEY: String = "heap_return"
const LIBRARY: String = "res://native/mumecore_godot.gdextension"

var opener: Callable = HeapReturn.open_native
var memory_reader: Callable = ProcessMemory.read
var waiting: bool = false
var _ran: bool = false

static func open_native() -> Variant:
	var missing: String = NativeLoader.load_library(LIBRARY, &"HeapTrim")
	if not missing.is_empty():
		return missing
	return ClassDB.instantiate(&"HeapTrim")

func give_back(in_fight: bool) -> Dictionary:
	if _ran or (waiting and in_fight):
		return {}
	waiting = in_fight
	if in_fight:
		return {KEY: {"state": "waits for the fight"}}
	_ran = true
	var opened: Variant = opener.call()
	if opened is String:
		var why: String = opened
		print("Heap: freed memory is not given back: %s" % why)
		return {KEY: {"state": "missing", "why": why}}
	var native: RefCounted = opened
	var supported: bool = native.call(&"is_supported")
	if not supported:
		return {KEY: {"state": "not supported"}}
	var before: Dictionary = memory_reader.call()
	var began: int = Time.get_ticks_usec()
	var given: bool = native.call(&"trim")
	var took: float = snappedf((Time.get_ticks_usec() - began) / 1000.0, 0.1)
	var after: Dictionary = memory_reader.call()
	var record: Dictionary = {"state": "done", "given_back": given, "ms": took}
	for key: String in ["rss_mb", "swap_mb"]:
		record[key.trim_suffix("_mb") + "_before_mb"] = TypedRead.int_of(before, key, -1)
		record[key.trim_suffix("_mb") + "_after_mb"] = TypedRead.int_of(after, key, -1)
	print("Heap: freed memory given back in %.1f ms, rss %d to %d MB" % [took, TypedRead.int_of(record, "rss_before_mb", -1),
		TypedRead.int_of(record, "rss_after_mb", -1)])
	return {KEY: record}
