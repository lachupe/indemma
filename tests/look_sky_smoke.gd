# tier: fast
extends "res://tests/test_support.gd"

# The look-only sky (the user, 2026-10-10, TODO B.6 P3b: "Look-only sky"). A room's `look_sky` sets how it is drawn --
# the light, the roof or ceiling, the dark of rock -- and wins over its stated `sky` for the look, while everything that
# decides spaces (SpaceRules, which reads `sky`, `environment`, `building` and `region`: STATED_FIELDS) reads nothing of
# it, so a room given one stays in its frame. MUME's sun flag still wins: a SUNDEATH room stays under the open sky,
# and a NO_SUNDEATH room is never drawn open by a look_sky.
#
#   ./run.sh --headless --script tests/look_sky_smoke.gd

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func room(id: String, terrain: String, description: String = "", sundeath: String = "",
		position: Array = [0, 0, 0]) -> Dictionary:
	return {"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": position,
		"fields": {"terrain": [terrain], "description": [description], "sundeath": [sundeath]},
		"exits": {}}

func run() -> void:
	var catalogue := MapCatalogue.new()
	# An open frame: fields in a row; "2" is the room a reading puts under rock.
	catalogue.index_room(room("1", "FIELD", "A meadow under the sky.", "", [0, 0, 0]))
	catalogue.index_room(room("2", "FIELD", "A low hollow under a hill.", "", [2, 0, 0]))
	catalogue.index_room(room("3", "FIELD", "A meadow under the sky.", "", [4, 0, 0]))
	# The sun flag's rooms: SUNDEATH given a look_sky under rock, NO_SUNDEATH given an open one.
	catalogue.index_room(room("4", "FIELD", "A meadow under the sky.", "SUNDEATH", [6, 0, 0]))
	catalogue.index_room(room("5", "INDOORS", "A counter and shelves of goods.", "NO_SUNDEATH", [8, 0, 0]))
	# A shop a reading roofs over the street: "6" a city room, roofed for the look.
	catalogue.index_room(room("6", "FIELD", "A stall under the sky.", "", [10, 0, 0]))
	var overlay := MapOverlay.new()

	check(OverlaySchema.patch_error({"look_sky": "underground"}).is_empty(), "look_sky is an overlay field")
	check(not OverlaySchema.patch_error({"look_sky": "cellar"}).is_empty(), "An unknown look_sky is rejected")
	check(not "look_sky" in SpaceRulesLoad.STATED_FIELDS, "The space rules do not read look_sky")

	var before: String = SpaceRulesLoad.fingerprint(overlay)
	var frame_before: String = str(catalogue.layout.frame_of("2")) if catalogue.layout != null else ""
	overlay.data["rooms"]["2"] = {"look_sky": "underground", "note": "test: a reading's look"}
	overlay.data["rooms"]["4"] = {"look_sky": "underground", "note": "test: against the sun flag"}
	overlay.data["rooms"]["5"] = {"look_sky": "open", "note": "test: against the sun flag"}
	overlay.data["rooms"]["6"] = {"look_sky": "roofed", "note": "test: a reading's roof"}
	SkyRule.forget(catalogue)
	check_eq(BakedFixture.layout(catalogue, overlay), "", "the made-up map's layout is baked")

	# Membership: what the space rules read is the same, and the room's sky for them is the open sky as before.
	check(SpaceRulesLoad.fingerprint(overlay) == before, "A look_sky leaves what the space rules read unchanged")
	if catalogue.layout != null:
		check(str(catalogue.layout.frame_of("2")) == frame_before, "The room stays in its frame: %s" % frame_before)
	check(SkyRule.on(catalogue, overlay).sky("2") == SkyRule.OPEN, "Its stated sky (the space rules' and the layout's) stays open")
	# The look: under rock.
	check(SkyRule.on(catalogue, overlay).look_sky("2") == SkyRule.UNDERGROUND, "It is drawn under rock")
	check(SkyRule.on(catalogue, overlay).look_sky("1") == SkyRule.OPEN, "Its neighbours stay open")
	var ceiling: String = RoomCeiling.ceiling_kind(catalogue, overlay, "2")
	check(ceiling in [RoomCeiling.ROCK, RoomCeiling.HEWN, RoomCeiling.CUT], "It has a rock ceiling: '%s'" % ceiling)
	check(RoomCeiling.ceiling_kind(catalogue, overlay, "1") == "", "Its open neighbour has none")
	check(WallKitRule.roofed("FIELD", overlay.resolve(catalogue, "2")), "Its wall kit is the covered one")
	# A roofed look: a building's roof and walls (MapBuildings.encloses()) and a ceiling.
	check(SkyRule.on(catalogue, overlay).look_sky("6") == SkyRule.ROOFED and MapBuildings.encloses(catalogue, overlay, "6"),
		"A look_sky roofed is drawn as a building")
	check(RoomCeiling.ceiling_kind(catalogue, overlay, "6") != "", "and has a ceiling")
	# The sun flag wins.
	check(SkyRule.on(catalogue, overlay).look_sky("4") == SkyRule.OPEN, "A SUNDEATH room stays under the open sky")
	check(catalogue.field("4", "sundeath", "") == "SUNDEATH", "and keeps its sun flag")
	check(SkyRule.on(catalogue, overlay).look_sky("5") == SkyRule.ROOFED, "A NO_SUNDEATH room is never drawn open by a look_sky")

	var lighting := MapLighting.new()
	root.add_child(lighting)
	await process_frame
	lighting.enter(catalogue, overlay, "1", true)
	var open_ambient: float = lighting.environment.ambient_light_energy
	check(lighting.sky == SkyRule.OPEN and lighting.sun.light_energy > 0.0, "The open neighbour is lit by the sun")
	lighting.enter(catalogue, overlay, "2", true)
	check(lighting.sky == SkyRule.UNDERGROUND, "The light enters the look_sky: %s" % lighting.sky)
	check(is_zero_approx(lighting.sun.light_energy), "No sun in it")
	check(lighting.darkness() == 1.0, "The distant map goes out, as under rock")
	check(lighting.environment.ambient_light_energy < open_ambient, "It is darker than the field beside it: %.2f < %.2f"
		% [lighting.environment.ambient_light_energy, open_ambient])
	lighting.enter(catalogue, overlay, "4", true)
	check(lighting.sky == SkyRule.OPEN and lighting.sun.light_energy > 0.0, "The SUNDEATH room keeps the sun")
	lighting.queue_free()
	await process_frame

	print("Look sky smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
