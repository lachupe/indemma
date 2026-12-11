class_name LandmarkRegistry
extends RefCounted

# FEAT.137 P1: the client's reader of the landmark registry (data/overlays/landmarks_hand.json; the Python reader bake/inputs/hand_layers.py
# is the gate and the only judge). Entries as written; no verdicts are read here. P5 draws the labels from labels().
#
#   LandmarkRegistry.read(path)    the registry; a missing or broken file is an empty one and one push_warning, never a crash
#   entries()                      every entry (Dictionary), in file order
#   entry(id)                      one entry, {} without it
#   labels()                       {id, name, tier, kind, at, rooms} of each entry with a `label` fact (the first one)
#
# A fact kind this reader does not know is skipped, not refused (the bake refuses it).

const PATH: String = "res://data/overlays/landmarks_hand.json"

var _entries: Array[Dictionary] = []

func _init(entries_in: Array[Dictionary] = []) -> void:
	_entries = entries_in

static func read(path: String = PATH) -> LandmarkRegistry:
	if not FileAccess.file_exists(path):
		push_warning("LandmarkRegistry: no file %s" % path)
		return LandmarkRegistry.new()
	var data: Variant = JsonFile.read_quiet(path)
	if not data is Dictionary:
		push_warning("LandmarkRegistry: %s is not a landmark registry" % path)
		return LandmarkRegistry.new()
	var doc: Dictionary = data
	if not doc.get("landmarks") is Array:
		push_warning("LandmarkRegistry: %s is not a landmark registry" % path)
		return LandmarkRegistry.new()
	var found: Array[Dictionary] = []
	for raw: Variant in TypedRead.arr(doc, "landmarks"):
		if raw is Dictionary:
			var item: Dictionary = raw
			if str(item.get("id", "")) != "":
				found.append(item)
	return LandmarkRegistry.new(found)

func entries() -> Array[Dictionary]:
	return _entries

func entry(id: String) -> Dictionary:
	for e: Dictionary in _entries:
		if str(e.get("id", "")) == id:
			return e
	return {}

func labels() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in _entries:
		var facts: Variant = e.get("facts")
		if not facts is Array:
			continue
		for fact: Variant in TypedRead.arr_of(facts):
			if fact is Dictionary:
				var each: Dictionary = fact
				if each.get("kind") != "label":
					continue
				out.append({"id": str(e["id"]), "name": str(e.get("name", "")), "tier": TypedRead.int_of(e, "tier", 3), "kind": str(e.get("kind", "")),
					"at": each.get("at", {}), "rooms": e.get("rooms", [])})
				break
	return out
