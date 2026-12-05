# tier: fast
extends "res://tests/test_support.gd"
# An arch stands wherever the room's words name one (FEAT.144 T10; the user, 2026-11-08: "Archway whenever named"). Rules on
# synthetic rooms, no map: each pair is a room and one across its east side joined by an exit.
#
#   ./run.sh --headless --script tests/arches_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const EAST: int = 2

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func pair(map: MapCatalogue, row: int, words: String, door: bool = false, name: String = "", terrain: String = "FIELD") -> String:
	var id: String = str(100 + row * 2)
	var other: String = str(101 + row * 2)
	LayoutOrder.add_room(map, id, Vector3i(0, row * 4, 0), terrain, {}, {"description": words})
	LayoutOrder.add_room(map, other, Vector3i(1, row * 4, 0), "FIELD", {}, {"description": "A meadow."})
	for ends: Array in [[id, "east", other], [other, "west", id]]:
		map.rooms[ends[0]]["exits"][ends[1]] = {"flags": ["EXIT", "DOOR"] if door else ["EXIT"], "door_flags": [],
			"door_name": name, "outgoing": [ends[2]]}
	return id

func built(map: MapCatalogue, overlay: MapOverlay, id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	RoomMaterials.dress(view, map, overlay)
	return view

func arch_of(view: MapRoomView) -> Node:
	var found: Array[Node] = view.find_children("Arch", "Node3D", true, false)
	return found[0] if not found.is_empty() else null

## Props the builder stood in the room for the way kinds (an archway or portcullis standing loose).
func loose_ways(view: MapRoomView) -> int:
	var count: int = 0
	for node: Node in view.find_children("*", "Node3D", true, false):
		if node.has_meta("kind") and str(node.get_meta("kind")) in RoomProps.DOORWAY_KINDS:
			count += 1
	return count

func arches_in(view: MapRoomView) -> int:
	return view.find_children("Arch", "Node3D", true, false).size()

func with_prop(overlay: MapOverlay, id: String, prop: String) -> void:
	overlay.set_room_entry(id, {"props": [{"prop": prop, "origin": "words", "evidence": "test"}]})

func kind(map: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	return EdgeWays.owner_for(map, overlay).record(id, "east").way_kind

func run() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var plain: String = pair(map, 0, "An archway leads east.")
	var gateway: String = pair(map, 1, "A gateway opens to the east.")
	var away: String = pair(map, 2, "An archway leads north.")
	var door: String = pair(map, 3, "An archway leads east.", true, "door")
	var ruin: String = pair(map, 4, "A ruined arch stands to the east.")
	var none: String = pair(map, 5, "Grass.")
	var prop_open: String = pair(map, 6, "Grass.")
	var prop_wood: String = pair(map, 7, "A carved, wooden arch stands to the east.")
	var prop_bars: String = pair(map, 8, "Grass.")
	var bars_door: String = pair(map, 9, "A portcullis hangs in the doorway to the east.", true, "")
	var door_words: String = pair(map, 10, "An archway leads east.", true, "door")
	var bars_loose: String = pair(map, 11, "A large iron gate hangs here halfway open with its long sharp ends pointing towards the ground.", false, "", "INDOORS")
	var bars_iron: String = pair(map, 12, "A paved yard.", false, "", "CITY")
	var bars_across: String = pair(map, 13, "Grass.")
	with_prop(overlay, prop_open, "archway@east")
	with_prop(overlay, prop_wood, "archway@east")
	with_prop(overlay, prop_bars, "portcullis@east")
	with_prop(overlay, bars_door, "portcullis@east")
	with_prop(overlay, door_words, "archway@east")
	with_prop(overlay, bars_loose, "portcullis")
	with_prop(overlay, bars_iron, "portcullis:iron")
	with_prop(overlay, bars_across, "archway@east")
	with_prop(overlay, str(int(bars_across) + 1), "portcullis@west")
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})

	check(kind(map, overlay, plain) == "arch", "an open way whose own side words say an archway is an arch, got '%s'" % kind(map, overlay, plain))
	check(kind(map, overlay, gateway) == "gateway", "a gateway is a gateway, got '%s'" % kind(map, overlay, gateway))
	check(kind(map, overlay, away) == "open", "an arch named on another side is no arch, got '%s'" % kind(map, overlay, away))
	check(kind(map, overlay, door) == "door", "a door called door with arch words is still a door, got '%s'" % kind(map, overlay, door))
	check(kind(map, overlay, none) == "open", "no words, an open way")

	var stone: MapRoomView = built(map, overlay, plain)
	check(arch_of(stone) != null, "an arch piece stands on a named archway")
	check(arch_of(built(map, overlay, away)) == null, "no arch where another side is named")
	check(arch_of(built(map, overlay, door)) == null, "no loose arch beside a door")
	var ruined: Node = arch_of(built(map, overlay, ruin))
	check(ruined != null and bool((ruined.get_meta("arch_choice") as Dictionary)["ruin"]), "a ruined arch takes the ruin choice")

	# FEAT.144 T2: a way prop is the side's look, never a loose prop
	var open_view: MapRoomView = built(map, overlay, prop_open)
	check(arches_in(open_view) == 1 and loose_ways(open_view) == 0, "an archway prop on an open way: one arch by the side, no loose prop (%d, %d)" % [arches_in(open_view), loose_ways(open_view)])
	var across: MapRoomView = built(map, overlay, str(int(prop_open) + 1))
	check(arches_in(across) == 0 and loose_ways(across) == 0, "and the room across stands none: one arch for the edge")
	var wood_view: MapRoomView = built(map, overlay, prop_wood)
	var timber: Node = wood_view.find_child("Arch", true, false)
	check(timber != null and bool((timber.get_meta("arch_choice") as Dictionary).get("wood", false)) and loose_ways(wood_view) == 0, "a carved wooden arch is the timber frame")
	var bar_view: MapRoomView = built(map, overlay, prop_bars)
	var bar_arch: Node = bar_view.find_child("Arch", true, false)
	check(bar_arch != null and bool((bar_arch.get_meta("arch_choice") as Dictionary)["bars"]) and loose_ways(bar_view) == 0, "a portcullis on an open way: the arch with its raised bars, no loose prop")
	# The bars are the way's, whichever room names them: an archway named on one face and a portcullis on the other (the guard
	# chamber 102840's barred door under the audience chamber's archway) hang the arch with its bars.
	var across_arch: Node = built(map, overlay, bars_across).find_child("Arch", true, false)
	check(across_arch != null and bool((across_arch.get_meta("arch_choice") as Dictionary)["bars"]),
		"a portcullis the room across names on the way: the arch hangs its bars")
	if WayLid.bars_leaf() != null:
		check(not bar_view.find_children("Bars*", "MeshInstance3D", true, false).is_empty(), "and the bars are the barred leaf")
	var door_view: MapRoomView = built(map, overlay, bars_door)
	check(EdgeWays.look_on(map, overlay, bars_door, EAST) == "barred", "a portcullis on a way with a door: the barred leaf, got '%s'" % EdgeWays.look_on(map, overlay, bars_door, EAST))
	check(arches_in(door_view) == 0 and loose_ways(door_view) == 0, "and no second prop or arch beside the door")
	var both: MapRoomView = built(map, overlay, door_words)
	check(arches_in(both) == 0 and loose_ways(both) == 0, "a door with arch words and an archway prop: the door's doorway, no extra arch")
	# A portcullis is only ever a way's look: one read without a side stands nowhere, never loose on the floor (its points down
	# read as a palisade upside down, the Old Castle Gate 5048).
	# The props are the map window's (MapProps.build()), not build_map_room()'s: stood here as the window stands them.
	for loose: String in [bars_loose, bars_iron]:
		var yard: MapRoomView = built(map, overlay, loose)
		MapProps.build(yard, map, overlay)
		check(loose_ways(yard) == 0, "a portcullis without a side stands no loose prop (room %s: %d)" % [loose, loose_ways(yard)])
	check(RoomProps.side_owned("portcullis") and RoomProps.side_owned("portcullis:iron") and not RoomProps.side_owned("archway"),
		"a portcullis is a way's look with or without a side; a lone archway may stand")

	# The choice, by material
	var said: Dictionary = {"kind": "elven_open", "kit": "elven", "bars": false}
	check(RoomArches.choice(said, true, false)["piece"] == "gate_open", "an elven arch record: the elven gate_open")
	var dressed: Dictionary = RoomArches.choice({"kind": "kit", "kit": "", "bars": false}, true, false)
	check(dressed["piece"] == "gate" and not dressed["ruin"], "a town's record: the dressed-stone doorway")
	check(RoomArches.choice({"kind": "ruin", "kit": "", "bars": false}, true, false)["ruin"], "a ruin record is the ruin")
	var wooden: Dictionary = RoomArches.choice({"kind": "timber", "kit": "timber", "bars": false}, true, false)
	check(wooden["kit"] == "timber" and not wooden["ruin"], "a wooden arch is the timber frame")
	check(RoomArches.choice({"kind": "growth", "kit": "", "bars": false}, true, false)["piece"] == "growth", "a growth record is the grown arch")
	check(RoomArches.choice(said, true, true).is_empty() and RoomArches.choice(said, false, false).is_empty() and RoomArches.choice({}, true, false).is_empty(),
		"none with a door, no opening or no record")
	print("Arches smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
