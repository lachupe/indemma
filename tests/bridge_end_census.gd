# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const ReadonlyWorld = preload("res://tests/readonly_world.gd")
const MapSource = preload("res://tests/map_source.gd")

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var laid: BakedMapLoad.Loaded = ReadonlyWorld.laid(MapSource.require())
	check(laid.error.is_empty(), "The map is laid out: " + laid.error)
	var map: MapCatalogue = laid.catalogue
	for id: String in ["12826", "12833", "38154", "96425", "98125", "4"]:
		if not map.room_table.has(id):
			continue
		var deck_room: String = BridgeFace.deck_room_over(map, id)
		print("CENSUS %s deck_room '%s'" % [id, deck_room])
		if deck_room.is_empty():
			continue
		var frame: StringName = map.layout.frame_of(id)
		var floor_in: float = SpaceRead.floor_in_frame(map.layout, id, frame)
		var floor_deck: float = SpaceRead.floor_in_frame(map.layout, deck_room, frame)
		var sill: float = floor_in - floor_deck
		var slot: Dictionary = {}
		var look: String = PropLooks.bridge_look(map, deck_room, OverlayKeys.stable_key(map, deck_room), "bridge", "", slot)
		print("CENSUS %s look %s floor_room %.3f floor_deck %.3f sill %.3f deck_ways %s" % [id, look, floor_in, floor_deck, sill, map.room_table.exits(deck_room).keys()])
		print("CENSUS %s waterfront_deck %s" % [id, BakedRooms.record(map, deck_room, "waterfront_deck")])
		var deck: Node3D = BridgeFace.built(look, slot)
		root.add_child(deck)
		for end: float in [-1.0, 1.0]:
			for up: float in BridgeFace.UP:
				var row: Array[String] = []
				for across: float in BridgeFace.ACROSS:
					row.append("%.2f" % BridgeFace.solid_in(deck, Vector3(0.0, sill + up * 1.9, across * 0.8), end))
				print("CENSUS %s end %+.0f at %.2f above floor (%.2f over the deck's floor): closed in, across -1..1: %s" % [id, end, up * 1.9, sill + up * 1.9, row])
		deck.free()
	end_test(0)
