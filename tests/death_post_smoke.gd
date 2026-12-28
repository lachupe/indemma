# tier: fast
extends "res://tests/test_support.gd"

# A deathtrap is not drawn, and the way into one has a warning post beside it (the user, 2026-10-07, of a chasm whose
# falls drew as red planes: "Huge deathtrap plane covers the view. Make it a little bar next to the exit? Or may be make
# it a 'post sign' at the exit border in each room? Something more lore valid"). On a made-up map in a window of its
# own, headless; no map needed.
#
#   ./run.sh --headless --script tests/death_post_smoke.gd
#
# - The ground: a deathtrap's tile has its terrain's colour, no red of its own; no level's list holds a deathtrap, in
#   the world or in a space a hand stood it in (MapHorizon.space_rooms()), so it has no tile; the window builds no room
#   for it: no floor, no walls, no ceiling.
# - The post (RoomExits.death_post(), stand_death_post()): in the room that has the exit, at the side's edge, to the
#   right of the way's line, on the ground; the warnings' board with a skull painted on it on a taller, darker post
#   with a skull on its top (SignKit.warning_sign()), no words, no light; no bar across the way; the words "⚠ DEATH" as before; beside the
#   mouth of a way down to death; shown and hidden with the floor marks.
# - Discovery mode (FEAT.9's options): a post at a deadly exit of a room entered while "Show deathtraps anyway" is on,
#   else only once the deathtrap is known; road signs once the way was used (kept in the profile's knowledge), or at
#   once with "Exit signs before learning" on; everything outside the mode.
# - The warning signs (FEAT.11; the user, 2026-10-29: one shape, special and recognisable at once): a level board on a short
#   sturdy post, one painted symbol -- a climb, a fall, a way that hurts, no fleeing at their exit; no riding, the sun's
#   death (a troll's only), no portal (an option, off) at the way into that room -- beside the way to the left of one
#   who leaves, shown only near the body; sober. A one-way has no sign; a climb no floor ladder; no return keeps its
#   bar. The death post shows as far as its room is drawn.

const SpaceFixture = preload("res://tests/space_fixture.gd")
const WARNING_BOARD: String = "ks2_sign_board_wall"
const FALLS: Dictionary = {"description": "You fall into the dark."}
var failed: bool = false

func add_room(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary = {}, terrain: String = "FIELD", deathtrap: bool = false,
		flags: Dictionary = {}, ridable: String = "", more: Dictionary = {}, name: String = "Room") -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		var way_flags: Array = ["EXIT"]
		way_flags.append_array(flags.get(direction, []))
		built[direction] = {"flags": way_flags, "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	var fields: Dictionary = {"terrain": [terrain], "loadflag": ["DEATHTRAP"] if deathtrap else []}
	if not ridable.is_empty():
		fields["ridable"] = [ridable]
	for key: String in more:
		fields[key] = [more[key]]
	map.index_room({"room_id": id, "server_id": "", "name": "" if name.is_empty() else name + " " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": fields, "exits": built})

func made_up_map(overlay: MapOverlay) -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), {"north": "21", "east": "2", "down": "22"})
	add_room(map, "21", Vector3i(0, 1, 0), {}, "FIELD", true, {}, "", FALLS)
	add_room(map, "22", Vector3i(0, 0, -1), {}, "CAVERN", true, {}, "", {}, "")
	add_room(map, "2", Vector3i(1, 0, 0), {"west": "1", "east": "3", "south": "24"}, "FIELD", false, {"south": ["FALL"]})
	add_room(map, "24", Vector3i(1, -1, 0), {"south": "27"})
	add_room(map, "27", Vector3i(1, -2, 0), {}, "FIELD", true, {}, "", {"description": "The mud has a deadly drag."})
	add_room(map, "3", Vector3i(2, 0, 0), {"west": "2", "east": "4", "north": "25"}, "FIELD", false, {"north": ["CLIMB"]})
	add_room(map, "25", Vector3i(2, 1, 0), {"south": "3"}, "FIELD", false, {"south": ["CLIMB"]})
	add_room(map, "4", Vector3i(3, 0, 0), {"west": "3", "east": "10", "south": "26"}, "FIELD", false, {"west": ["DAMAGE", "NO_FLEE"]},
		"RIDABLE", {"sundeath": "NO_SUNDEATH", "portable": "PORTABLE"})
	add_room(map, "26", Vector3i(3, -1, 0), {"north": "4"}, "FIELD", false, {}, "NOT_RIDABLE", {"sundeath": "SUNDEATH", "portable": "NOT_PORTABLE"})
	add_room(map, "10", Vector3i(40, 0, 0), {"west": "4", "east": "11", "north": "23"}, "CAVERN")
	add_room(map, "11", Vector3i(41, 0, 0), {"west": "10"}, "CAVERN")
	add_room(map, "23", Vector3i(40, 1, 0), {}, "CAVERN", true, {}, "", FALLS)
	var positions: Dictionary = {}
	var at: Dictionary = {"10": [0, 0, 0], "11": [1, 0, 0], "23": [0, 1, 0]}
	for id: String in at:
		positions[id] = {"local": {"space": "cave", "at": at[id], "origin": "hand"}}
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"cave": {"rooms": at.keys(), "front": "4 east",
		"origin": "hand", "display": "instance", "name": "The Cave"}}), null, positions)
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges and ways are baked")
	return map

func marker_of(window: MapWindow, id: String, direction: String) -> Node3D:
	if not window.views.has(id):
		return null
	return (window.views[id] as Node).get_node_or_null("ExitWarning_" + direction) as Node3D

func post_of(window: MapWindow, id: String, direction: String) -> Node3D:
	var marker: Node3D = marker_of(window, id, direction)
	return marker.get_node_or_null(RoomExits.POST_NAME) as Node3D if marker != null else null

## The marker of a room's exit whatever it says (warning, manner, or only its signs), or null.
func any_marker_of(window: MapWindow, id: String, direction: String) -> Node3D:
	if not window.views.has(id):
		return null
	for prefix: String in ["ExitWarning_", "ExitManner_", "ExitSign_"]:
		var found := (window.views[id] as Node).get_node_or_null(prefix + direction) as Node3D
		if found != null:
			return found
	return null

## The road sign of `kind` at a room's exit (RoomExits.stand_signs()), or null.
func sign_of(window: MapWindow, id: String, direction: String, kind: String) -> Node3D:
	var marker: Node3D = any_marker_of(window, id, direction)
	return marker.get_node_or_null("Marks/" + RoomExits.SIGN_PREFIX + kind) as Node3D if marker != null else null

## The mesh pieces of a sign or post, and the box around them in its own frame.
func bounds_of(thing: Node3D) -> AABB:
	var box := AABB()
	for piece: Node in thing.find_children("*", "MeshInstance3D", true, false):
		var part := piece as MeshInstance3D
		var placed: AABB = thing.global_transform.affine_inverse() * part.global_transform * part.mesh.get_aabb()
		box = placed if box.size == Vector3.ZERO else box.merge(placed)
	return box

## Whether a sign is sober as the user asked: shaded, no glow, no words, no light, no skull (round pieces), and no
## bright colour -- the strike through the horse a faded red, every other piece wood or dark paint.
func sober_sign(thing: Node3D) -> bool:
	if not thing.find_children("*", "Label3D", true, false).is_empty() or not thing.find_children("*", "Light3D", true, false).is_empty():
		return false
	for piece: Node in thing.find_children("*", "MeshInstance3D", true, false):
		var part := piece as MeshInstance3D
		if part.material_override == null and part.mesh == NatureMeshes.mesh(WARNING_BOARD):
			continue
		var look := part.material_override as StandardMaterial3D
		if look == null or look.emission_enabled or look.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or part.mesh is SphereMesh:
			return false
		var colour: Color = look.albedo_color
		if maxf(colour.r, maxf(colour.g, colour.b)) > 0.6 or colour.s > 0.75:
			return false
	return true

func words_of(marker: Node3D) -> String:
	for label: Node in marker.find_children("*", "Label3D", true, false):
		return (label as Label3D).text
	return ""

## The one-way marks under a marker's marks (OneWayMark: "leave" or "blocked"), in one line.
func one_way_marks_of(marker: Node3D) -> String:
	var found: PackedStringArray = []
	for piece: Node in marker.find_children(OneWayMark.NAME + "*", "MeshInstance3D", true, false):
		found.append(str(piece.get_meta("one_way_mark", "")))
	return ",".join(found)

## Whether a colour is a red: a marking colour, not a ground's.
func reddish(colour: Color) -> bool:
	return colour.r > colour.g * 1.5 and colour.r > colour.b * 1.5

## The warning signs on the made-up map, the body in room 3, so that 2, 3 and 4 are all near it and show their marks;
## back to room 1 after.
func check_signs(window: MapWindow) -> void:
	window.refresh("3")
	window.settle_now()
	var fall: Node3D = sign_of(window, "2", "south", RoomExits.SIGN_FALL)
	var climb: Node3D = sign_of(window, "3", "north", RoomExits.SIGN_CLIMB)
	var no_ride: Node3D = sign_of(window, "4", "south", RoomExits.SIGN_NO_RIDE)
	var damage: Node3D = sign_of(window, "4", "west", RoomExits.SIGN_DAMAGE)
	var no_flee: Node3D = sign_of(window, "4", "west", RoomExits.SIGN_NO_FLEE)
	var found: Array = [fall, climb, no_ride, damage, no_flee]
	check(not found.has(null), "A fall, a climb, a way no horse goes, a way that hurts and one no one flees by have their signs: %s" % [
		found.map(func(thing: Variant) -> bool: return thing != null)])
	check(sign_of(window, "2", "south", "one_way") == null, "A way with no way back has no sign of its own")
	check(sign_of(window, "4", "west", RoomExits.SIGN_NO_RIDE) == null and sign_of(window, "26", "north", RoomExits.SIGN_NO_RIDE) == null
		and sign_of(window, "4", "south", RoomExits.SIGN_SUNDEATH) == null and sign_of(window, "4", "south", RoomExits.SIGN_NO_PORTAL) == null,
		"and no other way has one: no sun's sign for one not a troll, no portal's sign with the option off")
	var no_ride_marker: Node3D = any_marker_of(window, "4", "south")
	check(no_ride_marker != null and str(no_ride_marker.name) == "ExitSign_south" and no_ride_marker.find_children("*", "Label3D", true, false).is_empty(),
		"A way that is only no-ride is its sign alone: no words over it")
	if found.has(null):
		return
	# Beside the way, at the side's edge like the post, but to the left of one who leaves (the first of a way's); facing
	# the room; on the ground.
	for item: Array in [[fall, "2", "south", true], [climb, "3", "north", true], [no_ride, "4", "south", true], [damage, "4", "west", true],
			[no_flee, "4", "west", false]]:
		var road: Node3D = item[0]
		var view: MapRoomView = window.views[item[1]]
		var side: int = Grid.SIDES.find(item[2])
		var normal: Vector3 = view.normals[side]
		var along := Vector3(-normal.z, 0, normal.x)
		var label_at: Vector3 = (road.get_parent().get_parent() as Node3D).get_meta("point", Vector3.ZERO)
		var flat := Vector3(road.position.x, 0.0, road.position.z)
		check(absf(flat.dot(normal) - (Grid.SIZE * 0.5 - RoomExits.SIGN_INSET)) < 0.01, "%s stands %.1f in from the side's edge: %.2f" % [
			road.name, RoomExits.SIGN_INSET, flat.dot(normal)])
		if bool(item[3]):
			check(flat.dot(along) < label_at.dot(along) - 0.9, "%s stands to the left of one who leaves: %.2f" % [road.name, flat.dot(along)])
		check(absf(road.position.y - DrawnGround.in_room(view, flat)) < 0.01, "%s on the ground" % road.name)
		check(road.basis.z.dot(-normal) > 0.99, "%s faces the room" % road.name)
		check(sober_sign(road), "%s is sober: wood and worn paint, shaded, no glow, floating words, light or skull" % road.name)
		var high: float = bounds_of(road).end.y
		check(high > SignKit.WARNING_CENTRE + 0.2 and high < SignKit.WARNING_CENTRE + 0.5, "%s's board tops it at about breast height: %.2f" % [road.name, high])
		var band := road.find_child("Band", true, false) as MeshInstance3D
		var board := road.find_child("Board", true, false) as MeshInstance3D
		check(band != null and board != null and board.mesh == NatureMeshes.mesh(WARNING_BOARD),
			"%s is painted on the installed medieval board" % road.name)
	check((fall.find_child("Band", true, false) as MeshInstance3D).material_override.albedo_color.is_equal_approx(SignKit.MADDER)
		and (climb.find_child("Band", true, false) as MeshInstance3D).material_override.albedo_color.is_equal_approx(SignKit.OCHRE),
		"Harm is banded in madder, advice in ochre")
	var inked: int = 0
	for piece: Node in climb.find_children("*", "MeshInstance3D", true, false):
		var look := (piece as MeshInstance3D).material_override as StandardMaterial3D
		inked += int((piece as MeshInstance3D).mesh is BoxMesh and look != null and look.albedo_color.is_equal_approx(SignKit.INK))
	check(inked >= 8, "The climb's ladder painted on it, two rails and four rungs: %d dark strokes" % inked)
	check(no_ride.find_child("Strike", true, false) != null and no_flee.find_child("Strike", true, false) != null
		and climb.find_child("Strike", true, false) == null and fall.find_child("Strike", true, false) == null,
		"The horse and the runner crossed out, the others not")
	# No ladder on the floor any more for a climb: the sign says it.
	var ladder: int = 0
	for piece: Node in any_marker_of(window, "3", "north").find_children("*", "MeshInstance3D", true, false):
		var box := (piece as MeshInstance3D).mesh as BoxMesh
		ladder += int(box != null and box.size.is_equal_approx(Vector3(0.07, 0.035, 1.5)))
	check(ladder == 0, "No ladder lies on the floor of a climb")
	# The sun's sign for a troll, at the way into the sun's reach; the portal's with the option on; at the way in only.
	DiscoveryPolicy.of(window.catalogue).troll = true
	DiscoveryPolicy.of(window.catalogue).portal_signs = true
	window.rebuild_rooms(["4", "26"])
	window.settle_now()
	check(sign_of(window, "4", "south", RoomExits.SIGN_SUNDEATH) != null and sign_of(window, "4", "south", RoomExits.SIGN_NO_PORTAL) != null,
		"A troll sees the sun's sign at the way into its reach, and the portal's sign shows with its option on")
	check(sign_of(window, "26", "north", RoomExits.SIGN_SUNDEATH) == null and sign_of(window, "26", "north", RoomExits.SIGN_NO_PORTAL) == null,
		"but not at the way out of it")
	DiscoveryPolicy.of(window.catalogue).troll = false
	DiscoveryPolicy.of(window.catalogue).portal_signs = false
	window.rebuild_rooms(["4", "26"])
	window.refresh("1")
	window.settle_now()

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var prefabs_on: bool = PropPrefabs.on()
	PropPrefabs.choose(false)
	var drawn := MapOverlay.new()
	var map: MapCatalogue = made_up_map(drawn)
	var layout: MapLayout = map.layout

	for id: String in ["21", "22", "23"]:
		var ground: Array = map.layout.room_rows.tile_ground(id)
		var terrain: String = map.field(id, "terrain", "FIELD")
		check((ground[0] as Color).is_equal_approx(Color(Vocab.ground_colour(terrain))) and not reddish(ground[0]),
			"A deathtrap's ground is its terrain's, no red: %s is %s" % [id, (ground[0] as Color).to_html(false)])
	check(layout.room_rows.listed_storey("21") == GroundKinds.NOT_LISTED and layout.room_rows.listed_storey("1") == 0,
		"No level of the world lists a deathtrap")
	check(layout.frame_of("23") == &"cave" and layout.frame_of("10") == &"cave" and layout.deathtrap("23"),
		"The crevice stands inside the cave, where a hand put it: %s" % layout.frame_of("23"))
	var members: Array[String] = SpaceRead.members_at(layout, &"cave", layout.storey_of("10"))
	var listed: PackedStringArray = MapHorizon.space_rooms(layout, &"cave", layout.storey_of("10"))
	check("23" in members and not "23" in listed and "10" in listed and "11" in listed and listed.size() == members.size() - 1,
		"The cave's storey holds it, and the level made of the storey does not: %s of %s" % [listed, members])

	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, drawn, "1")
	window.settle_now()
	check(window.views.has("1") and window.views.has("2") and not window.views.has("21") and not window.views.has("22")
		and not window.resting_pool.resting.has("21") and not window.resting_pool.resting.has("22"), "The window builds no fall and no wordless deathtrap: no floor, no walls")
	check(not window.horizon.indices.has("21") and not window.horizon.indices.has("22"), "and the level has no tile for one")
	check(not layout.undrawn("27") and layout.deathtrap("27") and window.views.has("27") and window.horizon.indices.has("27")
		and layout.room_rows.listed_storey("27") == 0, "A deathtrap with words that say no fall is drawn: its room and its tile")
	check(ExitSigns.warning(map, "24", "south") == "DEATH" and post_of(window, "24", "south") != null, "and the way into it is still warned of, with its post")
	var view: MapRoomView = window.views.get("1")
	var north: Node3D = marker_of(window, "1", "north")
	var post: Node3D = post_of(window, "1", "north")
	check(north != null and str(north.get_meta("warning")) == "DEATH" and words_of(north) == "⚠ DEATH",
		"The way to death keeps its marker and its words: %s" % (words_of(north) if north != null else "none"))
	check(post != null and one_way_marks_of(north).is_empty(), "It has a post and no one-way mark")
	if post != null and view != null:
		check(not north.has_node("Marks") and post.get_parent() == north and post.is_visible_in_tree(),
			"The post stands under the marker itself, not among the marks shown near the body, and shows")
		var side: int = Grid.SIDES.find("north")
		var normal: Vector3 = view.normals[side]
		var along := Vector3(-normal.z, 0, normal.x)
		var label: Vector3 = (north.find_children("*", "Label3D", true, false)[0] as Node3D).position
		var way := Vector3(label.x, 0.0, label.z)
		var wanted: Vector3 = normal * (Grid.SIZE * 0.5 - RoomExits.POST_INSET) + along * (way.dot(along) + RoomExits.POST_ASIDE)
		var flat := Vector3(post.position.x, 0.0, post.position.z)
		check(flat.distance_to(wanted) < 0.01, "It stands %.1f in from the side's edge and %.1f to the right of the way's line: %s, wanted %s" % [
			RoomExits.POST_INSET, RoomExits.POST_ASIDE, flat, wanted])
		check(absf(flat.dot(along) - way.dot(along)) > 0.9, "beside the way, not in it")
		check(absf(post.position.y - DrawnGround.in_room(view, flat)) < 0.01, "on the ground: %.3f" % post.position.y)
		check((post.basis.z).dot(-normal) > 0.99, "its front to the room")
		var high: float = 0.0
		var low: float = INF
		for piece: Node in post.find_children("*", "MeshInstance3D", true, false):
			var part := piece as MeshInstance3D
			var bounds: AABB = post.global_transform.affine_inverse() * part.global_transform * part.mesh.get_aabb()
			high = maxf(high, bounds.end.y)
			low = minf(low, bounds.position.y)
		check(high > SignKit.DEATH_HEIGHT + 0.2 and high < SignKit.DEATH_HEIGHT + 0.45 and low < 0.0 and low > -0.3,
			"A post driven in, the skull on its top: from %.2f to %.2f" % [low, high])
		check(post.find_child("Skull", true, false) != null, "the skull kept (the user: \"keep the skull\")")
		var stake := post.find_child("Post", true, false) as MeshInstance3D
		var band := post.find_child("Band", true, false) as MeshInstance3D
		check(stake != null and (stake.material_override as StandardMaterial3D).albedo_color.is_equal_approx(SignKit.DEATH_POST)
			and band != null and (band.material_override as StandardMaterial3D).albedo_color.is_equal_approx(SignKit.MADDER),
			"on the darker post, banded in madder")
		var painted: Node3D = post.find_child("Symbol", true, false) as Node3D
		check(painted != null and sober_sign(painted) and post.find_children("*", "Label3D", true, false).is_empty()
			and post.find_children("*", "Light3D", true, false).is_empty() and post.find_children("*", "RoomObjectView", true, false).size() == 1
			and str(post.find_children("*", "RoomObjectView", true, false)[0].get_meta("warning", "")) == SignKit.DEATH,
			"sober, the skull painted: shaded, no glow, no words, no light; SignKit's death sign")
	var first: Transform3D = post.transform if post != null else Transform3D.IDENTITY
	window.rebuild_rooms(["1"])
	window.settle_now()
	post = post_of(window, "1", "north")
	check(post != null and post.transform.is_equal_approx(first), "Built again it stands as it stood")

	var down: Node3D = marker_of(window, "1", "down")
	var pit: Node3D = post_of(window, "1", "down")
	check(down != null and str(down.get_meta("warning")) == "DEATH" and words_of(down) == "⚠ DEATH ↓",
		"A way down to death keeps its words: %s" % (words_of(down) if down != null else "none"))
	check(pit != null, "and has its post")
	if pit != null:
		var mouth: Vector3 = (down.find_children("*", "Label3D", true, false)[0] as Node3D).position
		var apart := Vector2(pit.position.x - mouth.x, pit.position.z - mouth.z)
		check(absf(absf(apart.x) - RoomExits.POST_FROM_MOUTH) < 0.01 and absf(apart.y) < 0.01,
			"beside the way's mouth, %.1f from it: %s" % [RoomExits.POST_FROM_MOUTH, apart])
		check(absf(pit.position.x) <= Grid.SIZE * 0.5 and absf(pit.position.z) <= Grid.SIZE * 0.5, "inside the room")

	var out: Node3D = marker_of(window, "2", "south")
	var back: Node3D = marker_of(window, "24", "north")
	check(out != null and str(out.get_meta("warning")) == "ONE WAY" and not out.has_node("Marks/" + RoomExits.SIGN_PREFIX + "one_way")
		and out.has_node("Marks/" + RoomExits.SIGN_PREFIX + RoomExits.SIGN_FALL)
		and one_way_marks_of(out) == OneWayMark.LEAVE and not out.has_node(RoomExits.POST_NAME),
		"One way is its -|-> mark, no sign of its own (its fall has one), no death post")
	check(back != null and str(back.get_meta("warning")) == "NO RETURN" and one_way_marks_of(back) == OneWayMark.BLOCKED
		and back.get_node("Marks").get_child_count() == 1 and not back.has_node("Marks/" + RoomExits.POST_NAME),
		"No return is the red cross alone, with no post")

	check_signs(window)

	window.refresh("4")
	window.settle_now()
	if window.views.has("1"):
		var far: Node3D = post_of(window, "1", "north")
		check(far != null and far.is_visible_in_tree(), "Three rooms off the post still shows: a warning seen in time")
	if window.views.has("2"):
		var gone: Node3D = sign_of(window, "2", "south", RoomExits.SIGN_FALL)
		check(gone != null and not gone.is_visible_in_tree() and not RoomExits.exit_marks_visible(window.views["2"]),
			"while the fall's sign two rooms off is kept and hidden, as the marks are")
	var ride: Node3D = sign_of(window, "4", "south", RoomExits.SIGN_NO_RIDE)
	check(ride != null and ride.is_visible_in_tree(), "The no-ride sign in the body's room shows")

	window.refresh("10")
	window.settle_now()
	check(window.active_frame == &"cave" and window.views.has("10") and window.views.has("11"), "The window draws the cave: %s" % window.active_frame)
	check(not window.views.has("23") and not window.resting_pool.resting.has("23"), "and builds no room for the crevice: no floor, no walls, no ceiling")
	check(window.horizon.frame == &"cave" and window.horizon.indices.has("10") and window.horizon.indices.has("11")
		and not window.horizon.indices.has("23"), "The cave's level has a tile for each room and none for the crevice: %s" % [window.horizon.indices.keys()])
	var cave: Node3D = post_of(window, "10", "north")
	check(cave != null and one_way_marks_of(marker_of(window, "10", "north")).is_empty() and cave.is_visible_in_tree(),
		"The room beside it has the post at its way north, shown")
	window.queue_free()
	await process_frame

	var hidden_overlay := MapOverlay.new()
	var hidden: MapCatalogue = made_up_map(hidden_overlay)
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	for id: String in ["1", "2", "3", "4"]:
		knowledge.record_visit(hidden, id, "live")
	DiscoveryPolicy.of(hidden).configure(hidden, knowledge.data, true)
	check(DiscoveryPolicy.of(hidden).deathtraps_anyway and not DiscoveryPolicy.of(hidden).signs_early, "Discovery's options as shipped: deathtraps anyway on, signs early off")
	check(ExitSigns.warning(hidden, "1", "north") == "DEATH", "Deathtraps anyway: a deadly exit of a room entered is warned of")
	var fogged := MapWindow.new()
	root.add_child(fogged)
	fogged.configure(hidden, hidden_overlay, "1")
	fogged.settle_now()
	check(post_of(fogged, "1", "north") != null and post_of(fogged, "1", "down") != null, "and its posts stand, the deathtraps not entered")
	DiscoveryPolicy.of(hidden).deathtraps_anyway = false
	check(ExitSigns.warning(hidden, "1", "north") != "DEATH", "With the option off a deathtrap not entered is not warned of")
	fogged.rebuild_rooms(["1"])
	fogged.settle_now()
	var unknown: Node3D = marker_of(fogged, "1", "north")
	check(fogged.views.has("1") and post_of(fogged, "1", "north") == null and post_of(fogged, "1", "down") == null
		and (unknown == null or str(unknown.get_meta("warning")) != "DEATH"), "and no post stands at the way to it")
	knowledge.record_visit(hidden, "21", "live")
	DiscoveryPolicy.of(hidden).visit("21")
	fogged.rebuild_rooms(["1"])
	fogged.settle_now()
	check(ExitSigns.warning(hidden, "1", "north") == "DEATH" and post_of(fogged, "1", "north") != null
		and post_of(fogged, "1", "down") == null, "Known as deathly, the way has its post; the other, not known, has none")

	fogged.refresh("3")
	fogged.settle_now()
	check(sign_of(fogged, "2", "south", RoomExits.SIGN_FALL) == null and sign_of(fogged, "3", "north", RoomExits.SIGN_CLIMB) == null
		and sign_of(fogged, "4", "south", RoomExits.SIGN_NO_RIDE) == null, "In Discovery mode no road sign stands at a way not used")
	check(not RoomExits.has_signs(hidden, "2", "west") and RoomExits.has_signs(hidden, "3", "north") and RoomExits.has_signs(hidden, "4", "south"),
		"though the climb and the no-ride have signs to stand")
	check(knowledge.record_exit_used(hidden, "3", "north") and not knowledge.record_exit_used(hidden, "3", "north"),
		"A way walked is kept once in the profile's knowledge")
	check(DiscoveryPolicy.of(hidden).use("3", "north") and not DiscoveryPolicy.of(hidden).use("3", "north"), "and the policy learns it once")
	fogged.rebuild_rooms(["3"])
	fogged.settle_now()
	check(sign_of(fogged, "3", "north", RoomExits.SIGN_CLIMB) != null and sign_of(fogged, "4", "south", RoomExits.SIGN_NO_RIDE) == null,
		"The climb used has its sign; the no-ride not used has none")
	DiscoveryPolicy.of(hidden).configure(hidden, knowledge.data, true)
	check(DiscoveryPolicy.of(hidden).signs_shown("3", "north") and not DiscoveryPolicy.of(hidden).signs_shown("4", "south"), "Learned ways are read again from the knowledge")
	DiscoveryPolicy.of(hidden).signs_early = true
	fogged.rebuild_rooms(["2", "4"])
	fogged.settle_now()
	check(sign_of(fogged, "2", "south", RoomExits.SIGN_FALL) != null and sign_of(fogged, "4", "south", RoomExits.SIGN_NO_RIDE) != null,
		"Exit signs before learning: every sign stands at once")
	check(not DiscoveryPolicy.of(hidden).use("4", "south"), "and a way used then builds nothing again")
	DiscoveryPolicy.of(hidden).enabled = false
	check(DiscoveryPolicy.of(hidden).signs_shown("4", "east") and DiscoveryPolicy.of(hidden).deathtrap_warned("26"), "Outside Discovery mode every sign and post shows")
	fogged.queue_free()
	await process_frame
	PropPrefabs.choose(prefabs_on)
	print("Death post smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)
