# tier: fast
extends "res://tests/test_support.gd"

# Made for (FEAT.507, ADR 0254; src/runtime/data/made_for.gd, data/mobs/made_for.json): every mob and notable the table
# binds is drawn with exactly its model through the game's own path (RoomOccupantsBodies.appearance_for(): the mob
# database's hand entry, the notables' hook, the catalogue), and a bound model that does not load gives the generic body.
#
#   ./run.sh --headless --script tests/made_for_smoke.gd

const NotableMobs = preload("res://src/runtime/features/notable_mobs.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	var database := MobDatabase.new()
	check(database.load_file(), "the mob database loads")
	occupants.database = database
	var notables := NotableMobs.new()
	check(notables.load_table(), "the notable table loads: " + notables.error)
	occupants.appearance_hooks.append(notables.appearance)
	var table: MadeFor = MadeFor.shared()
	check(not table.by_mob.is_empty() and not table.by_notable.is_empty(), "the made-for table binds mobs and notables")
	var drawn: int = 0
	for key: String in table.by_mob:
		var model: String = table.by_mob[key]
		var mob: Dictionary = {"name": key, "type": "npc", "position": "standing"}
		if key.begins_with("line:"):
			mob = {"name": "xqzv", "type": "npc", "position": "standing", "desc": key.substr(5)}
		var got: String = str(RoomOccupantsBodies.appearance_for(occupants, mob).get("model", ""))
		check(got == model, "mob %s is drawn with the model made for it, %s (drawn: %s)" % [key, model.get_file(), got.get_file()])
		drawn += 1
	for key: String in table.by_notable:
		var model: String = table.by_notable[key]
		var entry: Dictionary = notables.notables.get(key, {})
		var names: Array = entry.get("names", [])
		var lines: Array = entry.get("lines", [])
		if names.is_empty() and lines.is_empty():
			# Named only in its rooms (local_names): its look, as the hook gives it there.
			check(str(notables.look_of(key).get("model", "")) == model, "notable %s (named in its rooms) wears %s" % [key, model.get_file()])
			drawn += 1
			continue
		var mob: Dictionary = {"name": str(names[0]) if not names.is_empty() else "xqzv", "type": "npc", "position": "standing"}
		if names.is_empty():
			mob["desc"] = str(lines[0])
		# A notable none of whose names finds it is never drawn (another notable or a bound mob wins them).
		check(notables.match_key(mob) == key, "notable %s is found by its own name or line" % key)
		var got: String = str(RoomOccupantsBodies.appearance_for(occupants, mob).get("model", ""))
		check(got == model, "notable %s is drawn with the model made for it, %s (drawn: %s)" % [key, model.get_file(), got.get_file()])
		drawn += 1
	# A bound model that fails to load: the generic body, never a stand-in found by matching for the binding.
	var missing: Dictionary = MadeFor.bind({"archetype": "wolf", "model": "res://x.glb"}, "res://assets/creatures/none_Tripo.glb", "test wolf")
	check(not missing.has("model") and missing.get("archetype") == "wolf", "a bound model that does not load leaves the generic body")
	var some: String = str(table.by_mob.values()[0])
	var hand: Dictionary = MadeFor.bind({"archetype": "wolf", "model": "res://x.glb"}, some, "test wolf")
	check(hand.get("model") == some, "a hand entry's other model is overridden by the binding")
	notables.free()
	occupants.queue_free()
	print("made for smoke: %d bound figures checked %s" % [drawn, "FAILED" if failed else "OK"])
	end_test(1 if failed else 0)
