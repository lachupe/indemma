# tier: fast
extends "res://tests/test_support.gd"

const FIXTURE_MAP: String = "res://tests/fixtures/ground_map"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	LandAsk.asking({})
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(ProjectSettings.globalize_path(FIXTURE_MAP), false, false)
	check(laid.error.is_empty() and laid.catalogue != null, "the fixture is laid out: %s" % laid.error)
	if not laid.error.is_empty() or laid.catalogue == null:
		LandAsk.stop()
		end_test(1)
		return
	var catalogue: MapCatalogue = laid.catalogue
	var overlay: MapOverlay = laid.overlay
	var owner: EdgeWays = EdgeWays.owner_for(catalogue, overlay)
	var faces: int = 0
	var sets: int = 0
	for room: Variant in catalogue.rooms:
		var id: String = str(room)
		for side: int in range(EdgeWays.SIDE_DIRS.size()):
			var runs: Dictionary = owner.segments(id, side)
			check(runs.has(EdgeWays.WHOLE_SIDE), "%s side %d: the whole side has its facts" % [id, side])
			if not runs.has(EdgeWays.WHOLE_SIDE):
				continue
			faces += 1
			var key: String = owner.edge_key(id, side)
			var door_class: String = owner.door_class_of(id, side)
			var beside: Array = catalogue.layout.beside(id, side)
			check_eq(runs[EdgeWays.WHOLE_SIDE]["side"], BorderFacts.of(catalogue, overlay, id, side, beside, key, door_class),
				"%s side %d: the whole side's facts are BorderFacts' of the rooms beside" % [id, side])
			for name: String in runs:
				if name == EdgeWays.WHOLE_SIDE:
					continue
				sets += 1
				var rooms: Array = Array(name.split(",", false))
				var asked: Dictionary = BorderFacts.of(catalogue, overlay, id, side, rooms, key, door_class)
				check_eq(runs[name]["side"], asked, "%s side %d across %s: the run's facts are BorderFacts' of its rooms" % [id, side, name])
				check_accents(catalogue, overlay, id, side, rooms, key, asked)
	check(faces > 0 and sets > 0, "the fixture has faces and runs to read (%d, %d)" % [faces, sets])
	LandAsk.stop()
	end_test(1 if failed else 0)

func check_accents(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, rooms: Array, key: String, facts: Dictionary) -> void:
	var place: String = str(facts["place"])
	for kind: String in BorderFacts.CLASSES:
		var level: String = EdgeRules.accent_at(catalogue, overlay, id, side, kind, place, false, key, rooms)
		var dropped: String = EdgeRules.accent_at(catalogue, overlay, id, side, kind, place, true, key, rooms)
		var bare: String = EdgeRules.accent_at(catalogue, overlay, id, side, kind, "", false, key, rooms)
		check_eq(str(facts["accent"][kind]), level, "%s side %d %s: the accent is EdgeRules.accent_at()'s" % [id, side, kind])
		check_eq(str((facts.get("lip", {}) as Dictionary).get(kind, level)), dropped, "%s side %d %s: the lip is accent_at()'s on a drop" % [id, side, kind])
		check_eq(kind in (facts.get("named_wall", []) as Array), bare == "wall", "%s side %d %s: a named wall is accent_at()'s wall with no place" % [id, side, kind])
