class_name DoorLookCensus
extends RefCounted
## The door-look mode of tools/edge_ways_census.gd (FEAT.217 step 7): for every door face of the map, what the client decides today
## ("before": DoorLook.made_of() of the edge's door and the side's closure kind, its family as material, the closure kind as the frame
## the bake's side_frame lays from) beside what the bake's record says ("after": the door's `leaf`, `material`, `frame`, `leaf_size`).
## A face whose record has no `leaf` of the new vocabulary (DoorLook.LEAVES) is "unbaked": the client hangs the plank placeholder (DoorLeafDispatch). Counts the leaf x material x
## frame combinations and a leaf_size histogram for each, writes <dir>/door_look_changes.jsonl (each baked face whose leaf is not the
## one it hung before) and <dir>/door_look.json, and returns the summary lines.

## What today's made_on() answers, in the record's leaf names, for comparing (anything else compares as itself).
const BEFORE_TO_AFTER: Dictionary = {"": "plank", "rock": "boulder", "growth": "thicket", "ground": "burrow", "fence": "field_gate",
	"barred": "iron_gate", "wall": "slab"}
const STEP: float = 0.5

var before: Dictionary = {}
var after: Dictionary = {}
var sizes_before: Dictionary = {}
var sizes_after: Dictionary = {}
var changes: PackedStringArray = []
var faces: int = 0
var unbaked: int = 0

static func bucket(door: Dictionary) -> String:
	var size: Variant = door.get("leaf_size", null)
	if not size is Array or (size as Array).size() < 2:
		return "none"
	return "w%.1f h%.1f" % [floorf(float((size as Array)[0]) / STEP) * STEP, floorf(float((size as Array)[1]) / STEP) * STEP]

static func bump(table: Dictionary, key: String) -> void:
	table[key] = int(table.get(key, 0)) + 1

static func sorted(table: Dictionary) -> Dictionary:
	var keys: Array = table.keys()
	keys.sort_custom(func(x: Variant, y: Variant) -> bool: return int(table[x]) > int(table[y]))
	var result: Dictionary = {}
	for key: Variant in keys:
		result[key] = table[key]
	return result

## One door face: `door` the edge's door record, `kind` its side's closure kind.
func face(edge: EdgeWay, id: String, side: int, kind: String, look: Dictionary = {}) -> void:
	var door: Dictionary = edge.door.duplicate()
	door.merge(look, true)
	faces += 1
	var made: String = DoorLook.made_of({"door": door, "side_kind": kind})
	var old_leaf: String = BEFORE_TO_AFTER.get(made, made)
	var material_before: String = str(door.get("family", ""))
	bump(before, "%s | %s | %s" % [old_leaf, material_before if not material_before.is_empty() else "-", kind])
	bump(sizes_before, "none")
	var leaf: String = str(door.get("leaf", ""))
	# today's `leaf` is EdgeTable's stated_leaf(), a word of the door's name ("irongate"): only the new vocabulary is a baked look
	if not leaf in DoorLook.LEAVES:
		unbaked += 1
		bump(after, "unbaked")
		bump(sizes_after, "none")
		return
	bump(after, "%s | %s | %s" % [leaf, str(door.get("material", "-")), str(door.get("frame", "-"))])
	bump(sizes_after, bucket(door))
	if leaf != old_leaf:
		changes.append(JSON.stringify({"room": id, "side": MapPresentation.SIDES[side], "key": edge.key, "leaf": [old_leaf, leaf],
			"material": [material_before, str(door.get("material", ""))], "frame": [kind, str(door.get("frame", ""))],
			"leaf_size": door.get("leaf_size", null), "named": str(door.get("named", "")), "secret": bool(door.get("secret", false))}))

## Writes the files into `out` and returns the summary.
func finish(out: String) -> PackedStringArray:
	var file := FileAccess.open(out.path_join("door_look_changes.jsonl"), FileAccess.WRITE)
	file.store_string("\n".join(changes) + ("\n" if not changes.is_empty() else ""))
	file.close()
	var report: Dictionary = {"faces": faces, "unbaked": unbaked, "changed": changes.size(), "before": sorted(before), "after": sorted(after),
		"leaf_size_before": sorted(sizes_before), "leaf_size_after": sorted(sizes_after)}
	var json := FileAccess.open(out.path_join("door_look.json"), FileAccess.WRITE)
	json.store_string(JSON.stringify(report, " "))
	json.close()
	var lines: PackedStringArray = []
	lines.append("door look (FEAT.217): %d door faces, %d unbaked (no record leaf: the plank placeholder), %d baked faces whose leaf changed" % [faces, unbaked, changes.size()])
	for name: String in ["before", "after"]:
		var table: Dictionary = sorted(before if name == "before" else after)
		var top: PackedStringArray = []
		for key: Variant in table.keys().slice(0, 25):
			top.append("%s %d" % [key, table[key]])
		lines.append("  %s (leaf | material | frame; before: today's made_on, family, side kind): %s" % [name, "; ".join(top)])
	lines.append("  leaf_size after: %s" % JSON.stringify(sorted(sizes_after)))
	return lines
