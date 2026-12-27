# tier: fast
extends "res://tests/test_support.gd"

const WARNING_BOARD: String = "ks2_sign_board_wall"
const TRADE_BOARD: String = "ks2_sign_hanging_bracket"

# The signs as normal middle-ages signs (the user, 2026-10-29: "the 'road signs' look way too modern ... normal middle
# ages signs, with may be some hand drawn stuff on them"), one owner of their look (SignKit), no map:
#   - every warning (SignKit.warning_sign(), SignKit.WARNINGS; the user, 2026-10-29: special and recognisable at once,
#     unlike the trade boards and signposts) is one silhouette: a short sturdy post and an installed medieval
#     board, its planks painted inside a band, madder for harm (SignKit.HARMS), ochre for advice, one symbol painted
#     on it in strokes, no words; muted, shaded, no Label3D or light; struck through only where a thing is forbidden;
#     the deathtrap's on a taller, darker post; no warning's silhouette is a trade board's or a signpost's;
#   - which way has which warning (RoomExits.sign_kinds()) comes from MMapper's flags: a climb across a side, FALL,
#     DAMAGE, NO_FLEE at their exit; no riding, the sun's death (a troll's only), no portal (the option) at the way into
#     that room from one without it; none for a way with no way back; the option is off as shipped;
#   - a board's outline is no rectangle: a pointed or notched end, edges that wander;
#   - the prop kind `signpost` is SignKit's fingerpost of two or three arms, the same arms for the same slot, other
#     arms elsewhere; no kind names the old models (the survival kit's `signpost`, the Meshy kit's rustic signposts)
#     any more;
#   - a shop's sign is one kind, `sign_trade`, the installed hanging board on a post with the trade's
#     emblem painted on in strokes (the user, 2026-10-29, of the old post with a pot model: "i always thought it was a
#     bug"): every emblem a rule names is one SignKit paints; no kit emblem model is left;
#
#   ./run.sh --headless --script tests/sign_kit_smoke.gd

func run() -> void:
	var prefabs_on: bool = PropPrefabs.on()
	PropPrefabs.choose(false)
	check_warnings()
	check_warning_rules()
	check_no_ride_at_houses()
	check_outlines()
	check_signposts()
	check_plain_boards()
	PropPrefabs.choose(prefabs_on)
	end_test(0)

## Every mesh under `node`.
func meshes(node: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for piece: Node in node.find_children("*", "MeshInstance3D", true, false):
		found.append(piece as MeshInstance3D)
	return found

## Whether `part` is of a deathtrap's skull (SignKit's BONE, RoomObjectView.skull()), which is bone, not paint.
func of_skull(part: Node) -> bool:
	var up: Node = part.get_parent()
	while up != null:
		if str(up.name) == "Skull":
			return true
		up = up.get_parent()
	return false

## Whether everything of `node` is muted and shaded, with no light, glow or floating label (a deathtrap's skull aside).
func muted(node: Node) -> String:
	if not node.find_children("*", "Label3D", true, false).is_empty() or not node.find_children("*", "Light3D", true, false).is_empty():
		return "a label or a light"
	for part: MeshInstance3D in meshes(node):
		if of_skull(part) or part.material_override == null and part.mesh in [NatureMeshes.mesh(WARNING_BOARD), NatureMeshes.mesh(TRADE_BOARD)]:
			continue
		var look := part.material_override as StandardMaterial3D
		if look == null:
			return "%s has no look" % part.name
		if look.emission_enabled or look.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			return "%s glows" % part.name
		var colour: Color = look.albedo_color
		if maxf(colour.r, maxf(colour.g, colour.b)) > 0.6 or colour.s > 0.75:
			return "%s is bright: %s" % [part.name, colour]
	return ""

func check_warnings() -> void:
	var forbidding: Array[String] = [SignKit.NO_RIDE, SignKit.NO_FLEE, SignKit.NO_PORTAL]
	for kind: String in SignKit.WARNINGS:
		var holder: Node3D = stood(kind)
		var sign := holder.get_child(0) as RoomObjectView
		check(sign != null and sign.shape_kind == "warning_" + kind and str(sign.get_meta("warning", "")) == kind, "%s: a warning built as one" % kind)
		var stake := holder.find_child("Post", true, false) as MeshInstance3D
		var band := holder.find_child("Band", true, false) as MeshInstance3D
		var board := holder.find_child("Board", true, false) as MeshInstance3D
		check(stake != null and band != null and stands_on(board, WARNING_BOARD),
			"%s: a post and a painted band on the installed medieval board" % kind)
		check(holder.find_child("Finial", true, false) == null and holder.find_child("Bracket", true, false) == null
			and holder.find_child("*Arm*", true, false) == null, "%s: none of a signpost's or a trade board's pieces" % kind)
		if band == null or stake == null or board == null:
			holder.free()
			continue
		check_painted(holder, "Symbol", 1, kind)
		var colour: Color = (band.material_override as StandardMaterial3D).albedo_color
		check(colour.is_equal_approx(SignKit.MADDER if kind in SignKit.HARMS else SignKit.OCHRE), "%s: banded in %s" % [kind,
			"madder" if kind in SignKit.HARMS else "ochre"])
		var post_box: AABB = stake.mesh.get_aabb()
		var deadly: bool = kind == SignKit.DEATH
		check(post_box.size.y < (SignKit.DEATH_HEIGHT if deadly else SignKit.WARNING_HEIGHT) + 0.2 and post_box.size.x >= SignKit.POST_WIDTH * 1.25,
			"%s: a short sturdy post: %s" % [kind, post_box.size])
		check(not deadly or ((stake.material_override as StandardMaterial3D).albedo_color.is_equal_approx(SignKit.DEATH_POST)
			and post_box.size.x > SignKit.POST_WIDTH * 1.6), "the deathtrap's post is thicker and darker")
		check((holder.find_child("Skull", true, false) != null) == deadly, "%s: a skull on the post only for a deathtrap" % kind)
		var texts: int = 0
		var primitives: Array[String] = []
		var strokes: int = 0
		for part: MeshInstance3D in meshes(holder):
			texts += int(part.mesh is TextMesh)
			if not of_skull(part) and (part.mesh is PrismMesh or part.mesh is SphereMesh
					or (part.mesh is CylinderMesh and (part.mesh as CylinderMesh).radial_segments > 8)):
				primitives.append(str(part.name))
			strokes += int(part.mesh is BoxMesh and str(part.get_parent().name) == "Symbol")
		check(texts == 0, "%s: no words, the symbol says it" % kind)
		check(primitives.is_empty(), "%s: no prism, disc or ball: %s" % [kind, primitives])
		check(strokes >= 4, "%s: one symbol painted in strokes: %d" % [kind, strokes])
		var reason: String = muted(holder)
		check(reason.is_empty(), "%s: muted wood and paint, shaded, no glow or floating words (%s)" % [kind, reason])
		check((holder.find_child("Strike", true, false) != null) == (kind in forbidding), "%s: struck through only where a thing is forbidden" % kind)
		holder.free()

func stood(kind: String) -> Node3D:
	if kind == SignKit.DEATH:
		var post: Node3D = RoomExits.death_post(kind.hash())
		root.add_child(post)
		return post
	var view := MapRoomView.new()
	view.id = "1"
	root.add_child(view)
	var marks := Node3D.new()
	view.add_child(marks)
	RoomExits.stand_signs(view, marks, "north", Vector3(0.0, 0.0, -Grid.SIZE * 0.5), PackedStringArray([kind]))
	var sign := marks.get_child(0) as Node3D
	marks.remove_child(sign)
	root.add_child(sign)
	view.free()
	return sign

func touching(view: Node3D, a: MeshInstance3D, b: MeshInstance3D) -> bool:
	return a != null and b != null and (NatureMeshes.relative_transform(a, view) * a.mesh.get_aabb()).grow(0.01).intersects(
		NatureMeshes.relative_transform(b, view) * b.mesh.get_aabb())

func check_plain_boards() -> void:
	for made: Array in [["warning", SignKit.FALL + "|0", 1], ["trade_sign", "anvil", 2]]:
		var view := RoomObjectView.new()
		root.add_child(view)
		view.build(str(made[0]), str(made[1]))
		var board := view.find_child("Board", true, false) as MeshInstance3D
		var post := view.find_child("Post", true, false) as MeshInstance3D
		check(board != null and board.mesh != null, "%s with no model: a plain board stands in its place" % made[0])
		if board != null and board.mesh != null:
			check_painted(view, "Symbol" if made[0] == "warning" else "Emblem", int(made[2]), str(made[0]) + " with no model")
			var arm := view.find_child("Bracket", true, false) as MeshInstance3D
			var hanger := view.find_child("Hanger", true, false) as MeshInstance3D
			check(touching(view, board, post) or touching(view, board, hanger) and touching(view, hanger, arm) and touching(view, arm, post),
				"%s with no model: the board is held by its post" % made[0])
			for part: MeshInstance3D in meshes(view):
				if str(part.name).begins_with("Band"):
					check(touching(view, part, board), "%s with no model: the paint lies on the board" % made[0])
			check(muted(view).is_empty(), "%s with no model: muted (%s)" % [made[0], muted(view)])
		view.free()

func stands_on(board: MeshInstance3D, model: String) -> bool:
	return board != null and board.mesh != null and board.mesh == NatureMeshes.mesh(model)

func check_painted(sign: Node3D, field_name: String, sides: int, label: String) -> void:
	var grounds: Array[AABB] = []
	for part: MeshInstance3D in meshes(sign):
		if str(part.name).begins_with("Band"):
			var points: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var box: AABB = part.mesh.get_aabb()
			var corners: int = 0
			for point: Vector3 in points:
				corners += int(absf(point.x) > box.size.x * 0.4 and absf(point.y) > box.size.y * 0.3)
			check(corners > 0, "%s: the board lies level, not on its corner" % label)
		if str(part.name).begins_with("Ground"):
			grounds.append(NatureMeshes.relative_transform(part, sign) * part.mesh.get_aabb())
	check(grounds.size() == sides, "%s: painted on %d sides: %d" % [label, sides, grounds.size()])
	var fields: int = 0
	for field: Node in sign.find_children(field_name + "*", "Node3D", true, false):
		if field is MeshInstance3D or field.get_child_count() == 0:
			continue
		var drawn := AABB()
		for part: MeshInstance3D in meshes(field):
			var bounds: AABB = NatureMeshes.relative_transform(part, sign) * part.mesh.get_aabb()
			drawn = bounds if drawn.size == Vector3.ZERO else drawn.merge(bounds)
		var ground: AABB = grounds[mini(fields, grounds.size() - 1)]
		fields += 1
		check(drawn.position.x > ground.position.x and drawn.end.x < ground.end.x and drawn.position.y > ground.position.y and drawn.end.y < ground.end.y,
			"%s: the drawing stays inside its board: %s in %s" % [label, drawn, ground])
		check(drawn.size.x > ground.size.x * 0.85 or drawn.size.y > ground.size.y * 0.85, "%s: and fills it: %s in %s" % [label, drawn.size, ground.size])
	check(fields == sides, "%s: drawn on %d sides: %d" % [label, sides, fields])

## Which way warns of what, from MMapper's flags, on a made-up map: 1 east to 2 a climb that falls and hurts and no
## one flees by; 2 east to 3 into a room no horse is ridden in, the sun's reach and no portal's; 2 south a way with no
## way back.
func check_warning_rules() -> void:
	var map := MapCatalogue.new()
	var room := func(id: String, x: int, exits: Dictionary, fields: Dictionary) -> void:
		var built: Dictionary = {}
		for direction: String in exits:
			var flags: Array = ["EXIT"]
			flags.append_array(exits[direction][1])
			built[direction] = {"flags": flags, "outgoing": [str(exits[direction][0])], "door_name": "", "door_flags": [], "fields": {}}
		var all: Dictionary = {"terrain": ["FIELD"], "loadflag": []}
		for key: String in fields:
			all[key] = [fields[key]]
		map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {}, "map_position_enu": [x, 0, 0],
			"fields": all, "exits": built})
	var open_land: Dictionary = {"ridable": "RIDABLE", "sundeath": "NO_SUNDEATH", "portable": "PORTABLE"}
	room.call("1", 0, {"east": ["2", ["CLIMB", "FALL", "DAMAGE", "NO_FLEE"]]}, open_land)
	room.call("2", 1, {"west": ["1", []], "east": ["3", []], "south": ["4", []]}, open_land)
	room.call("3", 2, {"west": ["2", []]}, {"ridable": "NOT_RIDABLE", "sundeath": "SUNDEATH", "portable": "NOT_PORTABLE"})
	room.call("4", 1, {}, open_land)
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map), "", "the made-up map's layout is baked")
	check(not DiscoveryPolicy.of(map).troll and not DiscoveryPolicy.of(map).portal_signs and not bool(DiscoveryOptions.DEFAULTS[DiscoveryOptions.PORTAL_SIGNS]),
		"As shipped: not a troll, the portal's signs off")
	check(Array(RoomExits.sign_kinds(map, "1", "east")) == [SignKit.CLIMB, SignKit.FALL, SignKit.DAMAGE, SignKit.NO_FLEE],
		"A way's own flags: climb, fall, damage, no flee: %s" % [RoomExits.sign_kinds(map, "1", "east")])
	check(Array(RoomExits.sign_kinds(map, "2", "east")) == [SignKit.NO_RIDE], "Into a room no horse is ridden in: no riding alone: %s" % [
		RoomExits.sign_kinds(map, "2", "east")])
	DiscoveryPolicy.of(map).troll = true
	DiscoveryPolicy.of(map).portal_signs = true
	check(Array(RoomExits.sign_kinds(map, "2", "east")) == [SignKit.NO_RIDE, SignKit.SUNDEATH, SignKit.NO_PORTAL],
		"and for a troll the sun's, with the option the portal's: %s" % [RoomExits.sign_kinds(map, "2", "east")])
	check(RoomExits.sign_kinds(map, "3", "west").is_empty(), "None on the way out of those rooms: %s" % [RoomExits.sign_kinds(map, "3", "west")])
	check(not SignKit.WARNINGS.has("one_way") and not RoomExits.sign_kinds(map, "2", "south").has("one_way"),
		"A way with no way back has no warning sign: %s" % [RoomExits.sign_kinds(map, "2", "south")])

func check_no_ride_at_houses() -> void:
	var map := MapCatalogue.new()
	var add := func(id: String, at: Vector2i, ridable: String, exits: Dictionary) -> void:
		var built: Dictionary = {}
		for direction: String in exits:
			built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
		map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {}, "map_position_enu": [at.x, at.y, 0],
			"fields": {"terrain": ["FIELD"], "loadflag": [], "ridable": [ridable]}, "exits": built})
	add.call("street", Vector2i(0, 0), "RIDABLE", {"north": "place", "east": "building", "south": "wood"})
	add.call("place", Vector2i(0, 1), "NOT_RIDABLE", {"south": "street"})
	add.call("building", Vector2i(1, 0), "NOT_RIDABLE", {"west": "street"})
	add.call("wood", Vector2i(0, -1), "NOT_RIDABLE", {"north": "street"})
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map), "", "the made-up street's layout is baked")
	map.layout.buildings = {"keys": {"building": "building"}, "clusters": {}}
	map.layout.frames.frame_of["place"] = &"space:place"
	check(RoomExits.sign_kinds(map, "street", "east").is_empty(), "No sign at a way into a building's room: %s" % [RoomExits.sign_kinds(map, "street", "east")])
	check(Array(RoomExits.sign_kinds(map, "street", "south")) == [SignKit.NO_RIDE], "A wood no horse is ridden in keeps its sign: %s" % [
		RoomExits.sign_kinds(map, "street", "south")])
	for icon: String in MapLayout.ICONS + [SpaceSchema.LEGEND_DOOR]:
		map.layout.frames.spaces[&"space:place"] = {"icon": icon}
		var house: bool = icon in ["house", "hut", "tower", "dark_tower", "chapel", SpaceSchema.LEGEND_DOOR]
		check(Array(RoomExits.sign_kinds(map, "street", "north")) == ([] if house else [SignKit.NO_RIDE]), "A way into a place drawn as a %s %s: %s" % [
			icon, "has no sign" if house else "keeps its sign", RoomExits.sign_kinds(map, "street", "north")])
	for direction: String in ["north", "east", "south"]:
		check("noride" in ExitSigns.flag_words(map, "street", direction), "The exit list still says no riding to the %s: %s" % [
			direction, ExitSigns.flag_words(map, "street", direction)])

func check_outlines() -> void:
	for ends: Array in [["notch", "point"], ["cut", "point"], ["notch", "notch"]]:
		var points: PackedVector2Array = SignKit.outline(0.9, 0.2, str(ends[0]), str(ends[1]), 7)
		check(points.size() > 8 and not Geometry2D.triangulate_polygon(points).is_empty(), "A %s-%s board's outline is whole: %d points" % [
			ends[0], ends[1], points.size()])
		var ys: Dictionary = {}
		for point: Vector2 in points:
			ys[snappedf(point.y, 0.001)] = true
		check(ys.size() > 4, "and no rectangle: its edges wander (%d heights)" % ys.size())

func check_signposts() -> void:
	var kinds: Dictionary = PropNames.kind_rows()
	var post: Dictionary = kinds.get("signpost", {})
	check(str(JSON.stringify(post.get("pieces", []))).contains("\"procedural\":\"fingerpost\""), "The signpost kind is SignKit's fingerpost: %s" % [post.get("pieces")])
	var old: Array[String] = []
	for kind: String in kinds:
		var text: String = JSON.stringify((kinds[kind] as Dictionary).get("pieces", []))
		if text.contains("\"piece\":\"signpost\"") or text.contains("rustic_signpost") or text.contains("trade_emblem") or text.contains("trade_post"):
			old.append(kind)
		check(kind == "sign_trade" or not kind.begins_with("sign_"), "One kind of trade sign, not %s" % kind)
	check(old.is_empty(), "No kind names the old signpost models or the old trade emblems any more: %s" % [old])
	check(JSON.stringify(kinds.get("sign_trade", {}).get("pieces", [])) == "[{\"procedural\":\"trade_sign\"}]",
		"A trade sign is SignKit's hung board on its post alone, no kit emblem model: %s" % [kinds.get("sign_trade", {}).get("pieces")])
	var warning: Node3D = stood(SignKit.CLIMB)
	var wide: float = 0.0
	for part: MeshInstance3D in meshes(warning):
		wide = maxf(wide, (NatureMeshes.relative_transform(part, warning) * part.mesh.get_aabb()).size.x)
	check(RoomExits.SIGN_SPACING > wide, "Two warnings side by side do not overlap: %.2f apart, %.2f wide" % [RoomExits.SIGN_SPACING, wide])
	warning.free()
	check_trade_signs()
	var arms: Array[int] = []
	var looks: Dictionary = {}
	for i: int in range(6):
		var group := Node3D.new()
		root.add_child(group)
		var holder: Node3D = MapProps.place(group, post, "", {"position": Vector3(i * 3.0, 0, 0), "yaw": 0.0}, null)
		var again: Node3D = MapProps.place(group, post, "", {"position": Vector3(i * 3.0, 0, 0), "yaw": 0.0}, null)
		var view := holder.find_children("*", "RoomObjectView", true, false)[0] as RoomObjectView
		var twin := again.find_children("*", "RoomObjectView", true, false)[0] as RoomObjectView
		var count: int = int(view.get_meta("arms", 0))
		arms.append(count)
		check(count >= 2 and count <= 3 and view.find_children("*Arm*", "Node3D", true, false).size() == count,
			"A signpost has two or three arms: %d" % count)
		check(view.variety == twin.variety, "the same arms for the same slot")
		looks[view.variety] = true
		var reason: String = muted(view)
		check(reason.is_empty(), "and is muted, with no label or light (%s)" % reason)
		var nails: int = 0
		for part: MeshInstance3D in meshes(view):
			nails += int(str(part.name).contains("Nail"))
		check(nails >= count * 2, "its arms nailed on: %d nails" % nails)
		group.free()
	check(looks.size() > 3, "and other arms in other slots: %d looks of 6" % looks.size())

## Every emblem a rule names is one SignKit paints; each trade sign is the installed hanging board on its post
## and paints the emblem on both faces in brush strokes; a name it does not know paints none.
func check_trade_signs() -> void:
	var rules: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/props/rules.json"))
	for rule: Dictionary in rules["rules"]:
		for prop: Variant in rule.get("props", []):
			var name: String = str(prop).get_slice("@", 0)
			if name.begins_with("sign_trade:"):
				check(name.get_slice(":", 1) in SignKit.EMBLEMS, "Rule %s names an emblem SignKit paints: %s" % [rule["id"], name])
	var strokes_of := func(view: RoomObjectView) -> int:
		var count: int = 0
		for part: MeshInstance3D in meshes(view):
			count += int(part.mesh is BoxMesh and part.get_parent() is Node3D and str(part.get_parent().name).begins_with("Emblem"))
		return count
	var plain := RoomObjectView.new()
	root.add_child(plain)
	plain.build("trade_sign", "no such trade")
	var border: int = strokes_of.call(plain)
	var trade: Dictionary = PropNames.kind_row("sign_trade")
	for emblem: String in SignKit.EMBLEMS:
		var group := Node3D.new()
		root.add_child(group)
		var holder: Node3D = MapProps.place(group, trade, emblem, {"position": Vector3.ZERO, "yaw": 0.0}, null)
		var view := holder.find_children("*", "RoomObjectView", true, false)[0] as RoomObjectView
		var board := view.find_child("Board", true, false) as MeshInstance3D
		check(stands_on(board, TRADE_BOARD) and view.find_child("Post", true, false) != null, "%s: the installed hanging board on a post" % emblem)
		check_painted(view, "Emblem", 2, emblem)
		check(board != null and board.position.y < SignKit.BRACKET_HEIGHT and board.position.x > SignKit.POST_WIDTH,
			"%s: the board hangs under the bracket, out from the post" % emblem)
		check(strokes_of.call(view) >= border + 6, "%s: painted on both faces in brush strokes: %d" % [emblem, strokes_of.call(view) - border])
		check(str(view.get_meta("emblem", "")) == emblem, "%s: named on the sign" % emblem)
		var reason: String = muted(view)
		check(reason.is_empty(), "%s: muted, shaded (%s)" % [emblem, reason])
		group.free()
	check(str(plain.get_meta("emblem", "x")) == "", "A trade SignKit does not know paints no emblem")
	for inn: String in SignKit.PAINTED:
		var street := Node3D.new()
		root.add_child(street)
		var stood_inn: Node3D = MapProps.place(street, trade, inn, {"position": Vector3.ZERO, "yaw": 0.0}, null)
		var sign := stood_inn.find_children("*", "RoomObjectView", true, false)[0] as RoomObjectView
		var tall := sign.find_child("Post", true, false) as MeshInstance3D
		check(tall != null and tall.mesh.get_aabb().size.y > SignKit.INN_POST_HEIGHT, "%s: its sign hangs from the tall post" % inn)
		check(sign.find_child("Board", true, false) == null and sign.find_child("Emblem*", true, false) == null,
			"%s: its own painted board, not a trade's" % inn)
		street.free()
	plain.free()
