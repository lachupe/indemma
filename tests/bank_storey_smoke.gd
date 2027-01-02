# tier: fast
extends "res://tests/test_support.gd"

# Open water is drawn with its banks' storey (FIX.908 R6, the fact `window.storeys`; the instance study's 2b item 1): from
# the Greyflood under Tharbad's bridges (11595, storey -1) the window drew the river's storey alone, the town over both
# banks undrawn. On a made-up town of two storeys in the game itself, needs no map:
#
#   ./run.sh --headless --script tests/bank_storey_smoke.gd
#
#   - the rule (Storeys.bank_rooms()): every room of water under the open sky with a room of the next storey up under the
#     open sky beside it or over it in plan is drawn with that storey; a pond with no bank, a cellar and the streets are not;
#   - the gate check: from every room of open water, every one of its banks is in window_rooms(), found here by the test's
#     own reading of "beside or over in plan" (rectangles within half a cell), not by the rule's;
#   - the river's storey is kept under the streets' key (no switch from the street down to the water), drawn from the
#     banks' storey (the distant map's level, the highest drawn) down to its own; the street draws its own storey alone,
#     as before; the cellar draws its storey alone;
#   - the deck over the body (WallFade.decks_over()): the bridge, a room of the banks' storey over a room of the river in
#     plan, is seen through from the water under it and solid from the deck and from the water beside it.

const SpaceFixture = preload("res://tests/space_fixture.gd")
var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary, name: String, terrain: String, description: String = "") -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": name, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": [terrain], "description": [description]}, "exits": built})

## The made-up town, by room: its local cell, terrain and ways. Two rows of streets on storey 0 (N, S), a river a storey
## under them between the rows (R), a bridge over the river's middle room (B), a cellar under rock (C) and a pond far from
## any street (P), both on the river's storey.
const ROOMS: Dictionary = {
	"N1": [[0, 0, 0], "CITY", {"west": "1", "east": "N2", "down": "R1"}],
	"N2": [[1, 0, 0], "CITY", {"west": "N1", "east": "N3", "south": "B"}],
	"N3": [[2, 0, 0], "CITY", {"west": "N2", "down": "C"}],
	"B": [[1, 1, 0], "CITY", {"north": "N2", "south": "S2", "down": "R2"}],
	"S1": [[0, 2, 0], "CITY", {"east": "S2"}],
	"S2": [[1, 2, 0], "CITY", {"west": "S1", "east": "S3", "north": "B"}],
	"S3": [[2, 2, 0], "CITY", {"west": "S2", "down": "R3"}],
	"R1": [[0, 1, -1], "WATER", {"up": "N1", "east": "R2"}],
	"R2": [[1, 1, -1], "WATER", {"west": "R1", "east": "R3", "up": "B"}],
	"R3": [[2, 1, -1], "WATER", {"west": "R2", "up": "S3"}],
	"C": [[5, 0, -1], "INDOORS", {"up": "N3", "east": "P"}],
	"P": [[9, 6, -1], "WATER", {"west": "C"}],
}
const WORDS: Dictionary = {
	"R1": "The river flows slowly westwards between the town's banks under the open sky.",
	"R2": "The river flows under the open sky; a bridge spans it overhead.",
	"R3": "The river flows slowly westwards between the town's banks under the open sky.",
	"C": "A damp cellar under the street, its vaulted ceiling low overhead.",
	"P": "A still pond under the open sky, far from the streets.",
}

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), {"east": "t-N1"}, "The Road", "ROAD")
	var positions: Dictionary = {}
	var rooms: Array[String] = []
	for name: String in ROOMS:
		var row: Array = ROOMS[name]
		var at: Array = row[0]
		var ways: Dictionary = {}
		for direction: String in row[2]:
			var to: String = str(row[2][direction])
			ways[direction] = to if to == "1" else "t-" + to
		add_room(map, "t-" + name, Vector3i(10 + int(at[0]), int(at[1]), int(at[2])), ways, "town %s" % name, str(row[1]), str(WORDS.get(name, "")))
		positions["t-" + name] = {"local": {"space": "town", "at": at, "origin": "hand"}}
		rooms.append("t-" + name)
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"town": {"rooms": rooms, "front": "1 east", "origin": "hand",
		"display": "instance", "name": "town"}}), null, positions)
	return map

func land_of(layout: MapLayout, frame: StringName, storey: int, standing: String = "") -> FrameLandFile:
	var box := Rect2(layout.rect_of("t-N1"))
	for id: String in SpaceRead.members_of(layout, frame):
		box = box.merge(layout.rect_of(id))
	box = box.grow(2.0)
	var wide: int = ceili(box.size.x)
	var deep: int = ceili(box.size.y)
	var land := FrameLandFile.new()
	land.loaded = true
	land.header = {"per": 1, "frames": {str(frame): {"west": floorf(box.position.x), "north": floorf(box.end.y), "wide": wide, "deep": deep,
		"offset": 0, "count": wide * deep}}}
	land.body.resize(6 * wide * deep)
	for k: int in wide * deep:
		land.body.encode_s8(5 * wide * deep + k, storey)
	if not standing.is_empty():
		var at: int = land.index_of(frame, layout.rect_of(standing).get_center() + Vector2(0.5, 0.5))
		land.body.encode_s8(5 * wide * deep + at, layout.storey_of(standing))
	return land

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(4):
		await process_frame

func go(id: String) -> void:
	app.navigator.confirm_room(id, true)
	await settle_scene()

## The rooms the window draws, shown.
func drawn() -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	for id: String in app.window.views:
		var view: Node3D = app.window.views[id]
		if view.visible and view.is_inside_tree():
			found[id] = true
	return found

func view_modes_under_the_deck(window: MapWindow) -> void:
	var regimes: Array[StringName] = []
	for mode: StringName in [CameraController.HIGH_VIEW, CameraController.FIRST_PERSON, CameraController.THIRD_PERSON, CameraController.FIRST_PERSON, CameraController.HIGH_VIEW]:
		app.camera_controller.set_view_mode(mode, true)
		await settle_scene()
		var eyes: bool = mode == CameraController.FIRST_PERSON
		regimes.append(window.view_regime())
		check((window.view_regime() == ViewRegime.EYES) == eyes, "%s has its own view: %s" % [mode, window.view_regime()])
		check(window.current == "t-R2" and drawn().has("t-B"), "%s: the body stays in the water and the deck over it is drawn" % mode)
		check(deck_faded("t-B") != eyes, "%s: the deck overhead is %s" % [mode, "solid" if eyes else "seen through"])
		check(see_through_pieces("t-B").is_empty() == eyes, "%s: its pieces are drawn %s: %s" % [mode, "solid" if eyes else "seen through", see_through_pieces("t-B")])
		check(window.wall_fade.over_rooms.has("t-B") != eyes, "%s: the roofs and walls of the storey overhead follow it" % mode)
	print("  regimes under the deck: %s" % [regimes])

func see_through_pieces(id: String) -> Array[String]:
	var found: Array[String] = []
	for node: Node in (app.window.views[id] as Node).find_children("*", "MeshInstance3D", true, false):
		if node.has_meta(PieceSurfaces.DECK):
			found.append(str(node.name))
	return found

## Whether the room's view is seen through as a deck over the body (WallFade.update_bridge()).
func deck_faded(id: String) -> bool:
	var view: Node3D = app.window.views.get(id) as Node3D
	return view != null and bool(view.get_meta("deck_faded", false))

func banks(map: MapCatalogue, overlay: MapOverlay, id: String) -> Array[String]:
	var layout: MapLayout = map.layout
	var found: Array[String] = []
	for other: String in map.room_table.ids():
		if layout.frame_of(other) == layout.frame_of(id) and layout.storey_of(other) == layout.storey_of(id) + 1 \
				and SkyRule.on(map, overlay, layout).sky(other) == SkyRule.OPEN \
				and layout.rect_of(id).grow(0.5).intersects(layout.rect_of(other)):
			found.append(other)
	return found

func open_water(map: MapCatalogue, overlay: MapOverlay, frame: StringName) -> Array[String]:
	var found: Array[String] = []
	for id: String in map.room_table.ids():
		if map.layout.frame_of(id) == frame and map.layout.terrain_of(id) in Vocab.terrain("water") \
				and SkyRule.on(map, overlay, map.layout).sky(id) == SkyRule.OPEN:
			found.append(id)
	return found

func run() -> void:
	var map: MapCatalogue = made_up_map()
	var layout: MapLayout = map.layout
	var overlay := MapOverlay.new()
	overlay.set_room_entry("t-B", {"props": [{"prop": "bridge@north", "origin": "words", "evidence": "a bridge spans the river"}]})
	var town: StringName = layout.frame_of("t-N1")
	check(town != MapLayout.WORLD and layout.frame_of("t-R1") == town and layout.storey_of("t-R1") == layout.storey_of("t-N1") - 1,
		"The town is an instance, its river a storey under its streets (%d, %d)" % [layout.storey_of("t-N1"), layout.storey_of("t-R1")])
	var street: int = layout.storey_of("t-N1")
	var river: int = layout.storey_of("t-R1")
	var skies: Dictionary = {}
	for id: String in ["t-N1", "t-B", "t-R1", "t-R2", "t-R3", "t-C", "t-P"]:
		skies[id] = SkyRule.on(map, overlay, layout).sky(id)
	print("  skies: %s" % [skies])
	check(skies["t-C"] != SkyRule.OPEN, "The cellar is not under the open sky")

	var waters: Array[String] = open_water(map, overlay, town)
	var banked: Dictionary = Storeys.bank_rooms(map, overlay, layout, town, river)
	var with_banks: Array[String] = waters.filter(func(id: String) -> bool: return not banks(map, overlay, id).is_empty())
	check(with_banks.size() >= 2, "At least two rooms of the river are open water with banks over them: %s of %s" % [with_banks, waters])
	for id: String in waters:
		check(banked.has(id) != banks(map, overlay, id).is_empty(),
			"%s is drawn with its banks' storey exactly where it has a bank (%s)" % [id, banks(map, overlay, id)])
	check(not banked.has("t-C") and not banked.has("t-P") and Storeys.bank_rooms(map, overlay, layout, town, street).is_empty()
		and Storeys.bank_rooms(map, overlay, layout, MapLayout.WORLD, 0).is_empty(),
		"Not the cellar, not the pond with no bank, not the streets, never the world")

	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	map.set_meta(BakedEdges.HELD, BakedEdges.new())
	map.set_meta(&"way_records", WayRecords.new())
	app.window.configure(map, overlay, "t-N1")
	await go("t-N1")
	var window: MapWindow = app.window
	check(window.shown_storey("t-N1") == street and window.shown_storey("t-P") == river and window.shown_storey("t-C") == river,
		"The street, the pond and the cellar are drawn up to their own storeys")
	check(window.key_storey("t-R1") == window.key_storey("t-N1") and window.floor_storey("t-R1") == river,
		"The river's storey is kept under the streets' key (%d) and drawn down to its own (%d)" % [window.key_storey("t-R1"), window.floor_storey("t-R1")])

	var original := FrameLandFile.of(map)
	var land := FrameLandFile.new()
	land.loaded = true
	land.header = {"frames": {str(town): {}}}
	map.set_meta(FrameLandFile.HELD, land)
	var storeys: Dictionary = layout.storeys[str(town)]
	var original_street: Dictionary = storeys.get(str(street), {})
	storeys[str(street)] = {"b": river}
	check(window.floor_storey("t-N1") == river, "The fixture draws down to the river under the town")
	check(window.surround_storey("t-N1") == street and window.surround_storey("t-B") == street,
		"The street and bridge retain the land up to the visible banks")
	for id: String in with_banks:
		check(window.surround_storey(id) == street, "From open river water the town retains the same height")
	check(window.surround_storey("t-C") == river and window.surround_storey("t-P") == river,
		"The cellar and isolated pond keep their lower cut")
	var original_river := TypedRead.dict(storeys, str(river))
	storeys[str(river)] = {"b": river, "k": []}
	check(window.surround_storey("t-N1") == river, "Without a bank or hillside the town uses its lower cut")
	map.set_meta(FrameLandFile.HELD, land_of(layout, town, street))
	check(window.surround_storey("t-N1") == street, "A town's street that is open ground of its own keeps the ground at its level with no bank or hillside")
	check(window.surround_storey("t-C") == river, "The cellar keeps its cut under that ground")
	check_eq(window.ground_storey(town, river - 1, river), river - 1, "Open ground above the body is not counted")
	map.set_meta(FrameLandFile.HELD, land_of(layout, town, street, "t-P"))
	check_eq(window.ground_storey(town, river - 1, river), river, "The open pond on land of its own is ground")
	map.set_meta(FrameLandFile.HELD, land_of(layout, town, street, "t-C"))
	check_eq(window.ground_storey(town, river - 1, river), river - 1, "The cellar on land of its own is no open ground")
	map.set_meta(FrameLandFile.HELD, land_of(layout, town, river))
	check(window.surround_storey("t-N1") == river, "A street over ground of a lower storey, as a wall walk is, leaves that ground cut")
	map.set_meta(FrameLandFile.HELD, land)
	var entry := TypedRead.dict(layout.space(town), "entry")
	entry["hillside"] = {"storey": street, "rooms": ["t-S1"]}
	check(window.surround_storey("t-N1") == street and window.surround_storey("t-S1") == street,
		"The whole hillside stays up from both the ordinary street and the sloping lane")
	check(window.floor_storey("t-N1") == river and window.surround_storey("t-C") == river,
		"The lower town stays in view and the cellar keeps its cut")
	storeys[str(street)] = {"b": river - 1}
	entry["hillside"] = {"storey": river, "rooms": ["t-S1"]}
	check(window.surround_storey("t-S1") == river, "A high approach keeps the hillside between it and the lower town")
	entry.erase("hillside")
	storeys[str(river)] = original_river
	storeys[str(street)] = original_street
	map.set_meta(FrameLandFile.HELD, original)

	for id: String in waters:
		var held: Array[String] = window.window_rooms(id, float(window.reach_for(id) * Grid.SIZE))
		var missing: Array[String] = banks(map, overlay, id).filter(func(bank: String) -> bool: return not held.has(bank))
		check(missing.is_empty(), "From %s every bank is in window_rooms(): missing %s" % [id, missing])

	var on_street: Dictionary[String, bool] = drawn()
	check(not on_street.has("t-R1") and on_street.has("t-S1"), "On the street its own storey is drawn, the river's not: %s" % [on_street.keys()])
	var key: int = window.drawn_storey
	if not with_banks.is_empty():
		var water: String = with_banks[0]
		await go(water)
		var shown: Dictionary[String, bool] = drawn()
		var undrawn: Array[String] = banks(map, overlay, water).filter(func(bank: String) -> bool: return not shown.has(bank))
		check(undrawn.is_empty() and shown.has(water), "From the water (%s) its banks are drawn: missing %s of %s" % [water, undrawn, shown.keys()])
		check(window.drawn_storey == key and window.active_frame == town, "and nothing was switched: the frame is kept under the key %d" % key)
		check(window.horizon.level == street and window.lowest_storey == river and window.storeys_drawn() == [river, street],
			"the distant map is the banks' level (%d), drawn down to the river's (%d)" % [window.horizon.level, window.lowest_storey])
	await go("t-R2")
	var over: Array[String] = WallFade.decks_over(layout, "t-R2", window.shown_storey("t-R2"))
	check(over.has("t-B") and WallFade.decks_over(layout, "t-R1", window.shown_storey("t-R1")).is_empty(),
		"Over R2 stands the deck B, over R1 nothing: %s" % [over])
	check(deck_faded("t-B") and drawn().has("t-B"), "From the water under it the deck is drawn and seen through")
	await go("t-B")
	check(not deck_faded("t-B") and WallFade.decks_over(layout, "t-B", window.shown_storey("t-B")).is_empty(),
		"On the deck it is solid: nothing is over the body there")
	await go("t-R2")
	check(deck_faded("t-B"), "Back in the water under it, seen through again")
	await view_modes_under_the_deck(window)
	await go("t-R1")
	check(not deck_faded("t-B"), "In the water beside it, solid again")
	await go("t-C")
	var cellar: Dictionary[String, bool] = drawn()
	check(cellar.has("t-C") and not cellar.has("t-N1") and window.horizon.level == river, "The cellar draws its own storey alone: %s" % [cellar.keys()])

	print("Bank storey smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
