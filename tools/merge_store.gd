extends SceneTree
# Merges another machine's play file of the zones' models (ZoneModels, user://zone_models.json) into this machine's
# (the default --into; the tools keep the game's user://): a model's counts add and its last-seen day is the newer
# (ZoneModels.merged()). Merge each copy once: a file merged twice is counted twice.
#
#   ./run.sh --headless --script tools/merge_store.gd -- --kind=zones --other=/path/other.json [--into=FILE] [--dry]
#
# The mobs, items and exits kinds are gone (FEAT.417, ADR 0175): what a client learns of those reaches main only as
# reviewed updates (tools/finds.py updates / apply-updates, skill indemma-apply-finds), never as a copied file.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	var kind: String = HeadlessWorld.argument("kind")
	var other: String = HeadlessWorld.argument("other")
	if other.is_empty() or not FileAccess.file_exists(other):
		printerr("merge_store: --other=FILE is needed")
		quit(1)
		return
	var counts: Dictionary = {}
	if kind == "zones":
		counts = _zones(HeadlessWorld.argument("into", ZoneModels.DEFAULT_PATH), other, HeadlessWorld.flag("dry"))
	else:
		printerr("merge_store: --kind=zones (mobs, items and exits arrive as reviewed updates: tools/finds.py)")
		quit(1)
		return
	print("merge_store %s: %s" % [kind, JSON.stringify(counts)])
	quit(0 if not counts.has("error") else 1)

## The zones' models: counts add, the newer day wins (ZoneModels.merged()).
func _zones(into: String, other: String, dry: bool) -> Dictionary:
	var ours := ZoneModels.new()
	ours.persist = false
	ours.path = ""
	ours.local_path = into
	var counts: Dictionary = {}
	if not ours.load_file():
		counts = {"error": "cannot read " + into}
	else:
		counts = {"zones_before": ours.entries.size(), "sightings_before": _sightings(ours)}
		if ours.merge_file(other) < 0:
			counts["error"] = "cannot read " + other
		else:
			counts["zones_after"] = ours.entries.size()
			counts["sightings_after"] = _sightings(ours)
			if not dry and ours.save_file(into) != OK:
				counts["error"] = ours.error
	ours.free()
	return counts

func _sightings(store: ZoneModels) -> int:
	var total: int = 0
	for zone: String in store.entries:
		for model: Variant in (store.entries[zone].get("models", {}) as Dictionary).values():
			total += int((model as Dictionary).get("count", 0)) if model is Dictionary else 0
	return total
