# tier: fast
extends "res://tests/test_support.gd"

# Silhouettes and words of the room's things (docs/current/hud-and-input.md, "Silhouettes and words"; FEAT.909),
# synthetic: a made-up cave with a plain door and a hidden one, a chest, a corpse, loot, a board, a fountain and an
# altar in the room and an orc. At rest nothing is lit and no thing's words show; Alt held 0.3 s lights every actionable
# thing and shows its words, never the orc or a door not yet found, and a shorter press or a chord lights nothing; the
# hovered one is brighter; what comes and goes while Alt is held is followed; a key, a window or a lost focus takes
# them away; let go, every mesh wears what it wore before. Door, loot, chest and corpse meshes use warmed rim layouts.
#
#   ./run.sh --headless --script tests/thing_outline_smoke.gd

const ORC: int = 11
const CHEST: int = 0
const CORPSE: int = 1
const SECOND_CHEST: int = 2
const CUT_OUT: int = 4
const SWORD: int = 6
const TORCH: int = 7
const FIXTURES: Dictionary[int, Array] = {
	3: ["a large bulletin board", "A large bulletin board, entitled \"Chronicles\", is mounted here."],
	4: ["a marble fountain", "A marble fountain stands here."],
	5: ["an ancient black altar", "An ancient black altar stands in the centre of the room."]}

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func add_exit(map: MapCatalogue, from: String, direction: String, to: String, flags: Array = ["EXIT"], door_flags: Array = [],
		door_name: String = "") -> void:
	map.room_table.set_exit(from, direction, {"flags": flags, "door_flags": door_flags, "door_name": door_name, "outgoing": [to]})

func small_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	var cells: Dictionary[String, Vector3] = {"1": Vector3(0, 0, 0), "2": Vector3(1, 0, 0), "3": Vector3(2, 0, 0), "4": Vector3(1, 1, 0)}
	for id: String in cells:
		var cell: Vector3 = cells[id]
		map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": "Room " + id,
			"description": "A plain chamber numbered " + id + ".", "map_position_enu": [int(cell.x), int(cell.y), int(cell.z)],
			"fields": {"terrain": ["CAVERN"]}, "exits": {}})
	add_exit(map, "1", "east", "2")
	add_exit(map, "2", "west", "1")
	add_exit(map, "2", "north", "4", ["EXIT", "DOOR"], [], "gate")
	add_exit(map, "4", "south", "2", ["EXIT", "DOOR"], [], "gate")
	add_exit(map, "2", "east", "3", ["EXIT", "DOOR"], ["HIDDEN"], "slab")
	add_exit(map, "3", "west", "2", ["EXIT", "DOOR"], ["HIDDEN"], "slab")
	return map

static func thing(index: int, line: String, keyword: String) -> Dictionary:
	return {"index": index, "line": line, "name": null, "count": 1, "container": true, "keyword": keyword, "target": keyword,
		"state": {"open": null, "locked": null, "pickproof": null, "empty": null, "known": 0}}

static func fixture(index: int) -> Dictionary:
	var found: Dictionary = thing(index, FIXTURES[index][1], FIXTURES[index][0].get_slice(" ", FIXTURES[index][0].get_slice_count(" ") - 1))
	found["name"] = FIXTURES[index][0]
	found["container"] = false
	return found

static func thrown(index: int, named: String, keyword: String) -> Dictionary:
	var found: Dictionary = thing(index, named.capitalize() + " lies here.", keyword)
	found["name"] = named
	found["container"] = false
	return found

func stand_props() -> void:
	var view: Node3D = app.window.views["2"]
	var props: Node = view.get_node_or_null("Props")
	if props == null:
		props = Node3D.new()
		props.name = "Props"
		view.add_child(props)
	for index: int in FIXTURES:
		var prop := MeshInstance3D.new()
		prop.mesh = BoxMesh.new()
		if index == CUT_OUT:
			var leaves := StandardMaterial3D.new()
			leaves.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			prop.material_override = leaves
		prop.set_meta("evidence", "contents: " + FIXTURES[index][1])
		prop.position = Vector3(float(index - 4), 0.5, 1.0)
		props.add_child(prop)

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.alt_pressed = down if code == KEY_ALT else true
	event.pressed = down
	Input.parse_input_event(event)
	await settle(2)

func pass_time(seconds: float) -> void:
	app.hud.peeks.tick(seconds)
	await settle(4)

func hold_alt() -> void:
	await key(KEY_ALT, true)
	await pass_time(0.2)
	await pass_time(0.11)

func release_alt() -> void:
	await key(KEY_ALT, false)
	await pass_time(0.0)

static func dark(of: Array) -> bool:
	for one: Variant in of:
		if is_instance_valid(one):
			var mesh: MeshInstance3D = one
			if not is_zero_approx(strength(mesh.material_overlay)):
				return false
	return true

func unwarmed(of: Array[MeshInstance3D]) -> PackedStringArray:
	var shipped: Dictionary[String, bool] = {}
	for kind: Dictionary in ShaderWarmup.read_file(ShaderWarmup.SHIPPED):
		shipped[ShaderWarmup.kind_id(kind)] = true
	var warm := ShaderWarmup.new()
	var missing: PackedStringArray = []
	var rims: int = 0
	for mesh: MeshInstance3D in of:
		for kind: Dictionary in warm.kinds_of(mesh):
			if str(kind["m"]) != WorldHover.SHADER.resource_path:
				continue
			rims += 1
			if not shipped.has(ShaderWarmup.kind_id(kind)):
				missing.append("%s %s" % [mesh.get_path(), ShaderWarmup.kind_id(kind)])
	warm.free()
	if rims == 0:
		missing.append("no rim kind on %d meshes" % of.size())
	return missing

static func fill(material: Material) -> float:
	var at: Material = material
	while at != null:
		var shaded := at as ShaderMaterial
		if shaded != null and shaded.shader == WorldHover.SHADER:
			var value: Variant = shaded.get_shader_parameter("rim_fill")
			return TypedRead.num_of(value)
		at = at.next_pass
	return 0.0

func all_filled(of: Array[MeshInstance3D], wanted: float = ThingOutlines.THING_FILL) -> bool:
	return not of.is_empty() and of.all(func(mesh: MeshInstance3D) -> bool: return is_equal_approx(fill(mesh.material_overlay), wanted))

func loot_pictures() -> Array[Sprite3D]:
	var found: Array[Sprite3D] = []
	for icon: Node in app.objects_view.heap_icons.get_children():
		if not icon.is_queued_for_deletion():
			found.append_array(GroundItemsView.pictures_of(icon))
	return found

func pictures_at(wanted: float, count: int = 2) -> bool:
	var found: Array[Sprite3D] = loot_pictures()
	return found.size() == count and found.all(func(picture: Sprite3D) -> bool: return is_equal_approx(picture.scale.x, wanted))

func picture_checks(lying: Array) -> void:
	var pictures: Array[Sprite3D] = loot_pictures()
	check(pictures.size() == 2, "two loot pictures stand over the pile: %d" % pictures.size())
	if pictures.size() != 2:
		return
	pictures[0].scale = Vector3.ONE * 0.8
	await hold_alt()
	check(is_equal_approx(pictures[0].scale.x, 0.8 * ThingOutlines.PICTURE_LIT), "Alt grows a picture from its own size: %s" % pictures[0].scale.x)
	await release_alt()
	check(is_equal_approx(pictures[0].scale.x, 0.8), "and Alt up gives it that size back: %s" % pictures[0].scale.x)
	pictures[0].scale = Vector3.ONE

	var view: GroundItemsView = app.objects_view
	var first: Node3D = view.heap_icons.get_child(0)
	var at: Vector2 = view.icon_rect(first, root.get_camera_3d()).get_center()
	var pointed: ThingOutlines.Thing = WorldHover.hovered_thing(app.contexts, app.thing_card, app.ground_loot, "item",
		{"loot": first.get_meta("loot_row")}, at, Color.WHITE)
	app.world_hover.outlines.hover(pointed, false)
	check(is_equal_approx(pictures[0].scale.x, ThingOutlines.PICTURE_LIT) and is_equal_approx(pictures[1].scale.x, 1.0),
		"the pointer on one loot picture lights that picture only: %s %s" % [pictures[0].scale.x, pictures[1].scale.x])
	app.world_hover.outlines.hover(null, false)
	check(pictures_at(1.0), "and it is its own size once the pointer leaves")

	var orc: ThingOutlines.Thing = WorldHover.hovered_thing(app.contexts, app.thing_card, app.ground_loot, "mob",
		{"figure": ORC}, Vector2.ZERO, Color.WHITE)
	app.world_hover.outlines.hover(orc, false)
	var worn: Array[MeshInstance3D] = under(app.occupants.view_of(ORC)).filter(
		func(mesh: MeshInstance3D) -> bool: return strength(mesh.material_overlay) > 0.0)
	check(all_filled(worn, 0.0), "a hovered mob has its rim and no fill: %d meshes" % worn.size())
	app.world_hover.outlines.hover(null, false)

	await hold_alt()
	contents(lying.filter(func(object: Dictionary) -> bool: return object["index"] != SWORD))
	await settle(30)
	check(pictures_at(ThingOutlines.PICTURE_LIT, 1), "a picture redrawn while Alt is held is lit")
	await release_alt()
	check(pictures_at(1.0, 1), "and is its own size once Alt is up")
	contents(lying)
	await settle(30)

func contents(objects: Array) -> void:
	link.feed([[Protocol.MMAPPER_ROOM_CONTENTS, {"serverId": 102, "seen": true, "entered": true, "objects": objects}]])

static func strength(material: Material) -> float:
	var at: Material = material
	while at != null:
		var shaded := at as ShaderMaterial
		if shaded != null and shaded.shader == WorldHover.SHADER:
			return float(shaded.get_shader_parameter("rim_strength"))
		at = at.next_pass
	return 0.0

func meshes() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	WorldHover.append_meshes(root, found)
	return found

func lit() -> Array[MeshInstance3D]:
	return meshes().filter(func(mesh: MeshInstance3D) -> bool: return strength(mesh.material_overlay) > 0.0)

func under(node: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	WorldHover.append_meshes(node, found)
	return found

func all_wear(of: Array[MeshInstance3D], wanted: float) -> bool:
	return not of.is_empty() and of.all(func(mesh: MeshInstance3D) -> bool: return is_equal_approx(strength(mesh.material_overlay), wanted))

func things() -> Dictionary:
	var found: Dictionary = {}
	var containers: ThingCard.ContainerViewScript = app.thing_card.containers
	for record: Dictionary in containers.drawn_things():
		var node: Node = record["node"]
		var body: Node = (node as EntityView).model if node is EntityView else node
		found[int(record.get("index", -1))] = {"meshes": under(body), "label": record.get("label"), "record": record}
	return found

func door_meshes(direction: String) -> Array[MeshInstance3D]:
	var ports: Contexts = app.contexts
	return WorldHover.door_meshes(ports, direction)

func words_shown() -> Array:
	var found: Array = []
	for label: Label3D in GroundItemsView.names(app.objects_view.heap_icons):
		found.append(label.visible)
	return found

func run() -> void:
	root.size = Vector2i(1280, 960)
	var map: MapCatalogue = small_map()
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	link = OfflineLink.new()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle(4)
	app.profile = {"name": "Seeker", "slug": "thing-outline-test-%d" % OS.get_process_id(), "mode": "explorer"}
	var overlay := MapOverlay.new()
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges and ways are baked")
	app.startup_watch.finish_load(StartupWatch.load_result(map, overlay, "synthetic.xml", ""))
	await settle(4)
	app.vitals.character = "Seeker"
	link.session_state_changed.emit({"upstream": "connected", "role": "driving", "echo": true})
	link.position_changed.emit({"serverId": 102})
	link.package_received.emit("Room.Info", {"id": 102, "exits": {"w": {"id": 101}, "n": {"id": 104}}})
	await settle(4)
	app.update_room_details()
	link.feed([ProtocolFrames.room_chars_set([{"id": ORC, "name": "a big orc", "type": "npc", "desc": "A big orc is standing here.", "position": "standing"}])])
	var lying: Array = [thing(CHEST, "A wooden chest stands in the corner.", "chest"), thing(CORPSE, "The corpse of a big orc is lying here.", "corpse")]
	for index: int in FIXTURES:
		lying.append(fixture(index))
	lying.append(thrown(SWORD, "a long sword", "sword"))
	lying.append(thrown(TORCH, "a torch", "torch"))
	stand_props()
	contents(lying)
	await settle(30)
	app.session_controller.update_facts()
	app.hud.doors.refresh()
	await settle(30)

	var drawn: Dictionary = things()
	check(drawn.has(CHEST) and drawn.has(CORPSE) and drawn.has_all(FIXTURES.keys()), "the chest, the corpse and the fixtures are drawn: %s" % [drawn.keys()])
	var gate: Array[MeshInstance3D] = door_meshes("north")
	check(not gate.is_empty() and app.objects_view.pile.visible, "the gate and the loot are drawn")
	check(lit().is_empty(), "at rest nothing is lit: %d" % lit().size())
	var corpse: EntityView = drawn[CORPSE]["record"]["node"]
	check(not corpse.plate.told and words_shown() == [false, false], "at rest a thing shows no words: %s" % [words_shown()])
	check(pictures_at(1.0), "at rest the loot pictures are their own size")
	app.hud.peeks.set_process(false)
	var tint := StandardMaterial3D.new()
	var tinted: MeshInstance3D = drawn[CHEST]["meshes"][0]
	tinted.material_overlay = tint
	var before: Dictionary = {}
	for mesh: MeshInstance3D in meshes():
		before[mesh] = mesh.material_overlay

	await key(KEY_ALT, true)
	await pass_time(0.2)
	await key(KEY_ALT, false)
	await pass_time(0.0)
	await pass_time(1.0)
	check(lit().is_empty(), "Alt let go within 0.3 s lights nothing: %d" % lit().size())
	await key(KEY_ALT, true)
	await pass_time(0.1)
	await key(KEY_W, true)
	await pass_time(1.0)
	check(lit().is_empty(), "Alt then another key within 0.3 s lights nothing: %d" % lit().size())
	await key(KEY_W, false)
	await release_alt()

	await key(KEY_ALT, true)
	await pass_time(0.2)
	check(lit().is_empty(), "nothing is lit before 0.3 s")
	await pass_time(0.11)
	drawn = things()
	for index: int in [CHEST, CORPSE] + FIXTURES.keys():
		check(all_wear(drawn[index]["meshes"], ThingOutlines.REVEAL_STRENGTH), "Alt held lights thing %d" % index)
	check(all_wear(door_meshes("north"), ThingOutlines.REVEAL_STRENGTH), "Alt lights the door")
	check(all_wear(under(app.objects_view.pile), ThingOutlines.REVEAL_STRENGTH), "Alt lights the loot")
	check(dark(door_meshes("east")), "a hidden door not yet found stays dark")
	check(dark(under(app.occupants.view_of(ORC))), "nobody standing here is lit")
	check(corpse.plate.told and words_shown() == [true, true], "Alt shows the things' words: %s" % [words_shown()])
	for index: int in [CHEST, CORPSE] + FIXTURES.keys():
		if index != CUT_OUT:
			check(all_filled(drawn[index]["meshes"]), "Alt fills thing %d" % index)
	check(all_filled(drawn[CUT_OUT]["meshes"], 0.0), "a cut-out mesh is not filled, or it would show as a solid card")
	check(all_filled(door_meshes("north")), "Alt fills the door")
	check(all_filled(under(app.objects_view.pile)), "Alt fills the loot")
	check(pictures_at(ThingOutlines.PICTURE_LIT), "Alt makes the loot pictures stand out")
	var warmed: Array[MeshInstance3D] = door_meshes("north")
	warmed.append_array(under(app.objects_view.pile))
	warmed.append_array(drawn[CHEST]["meshes"])
	warmed.append_array(drawn[CORPSE]["meshes"])
	var missing: PackedStringArray = unwarmed(warmed)
	check(missing.is_empty(), "the rim is warmed for every door, loot, chest and corpse layout: %s" % [missing])

	await release_alt()
	check(lit().is_empty(), "Alt up removes at once: %d" % lit().size())
	var changed: int = 0
	for one: Variant in before:
		if is_instance_valid(one):
			var mesh: MeshInstance3D = one
			if mesh.material_overlay != before[one]:
				changed += 1
	corpse = things()[CORPSE]["record"]["node"]
	check(changed == 0 and tinted.material_overlay == tint and not corpse.plate.told and words_shown() == [false, false],
		"every mesh wears what it wore and the words are gone: %d changed, %s" % [changed, words_shown()])
	check(pictures_at(1.0), "Alt up gives the loot pictures their size back")
	tinted.material_overlay = null

	await hold_alt()
	var leaf: MeshInstance3D = door_meshes("north")[0]
	IceCoat.coat_under(leaf.get_parent(), IceCoat.material(0.5))
	check(is_equal_approx(strength(leaf.material_overlay), ThingOutlines.REVEAL_STRENGTH), "a door that freezes while lit stays lit")
	await release_alt()
	check(IceCoat.coated(leaf), "and wears its ice once Alt is up")
	await picture_checks(lying)

	await hold_alt()
	drawn = things()
	var colour: Color = Color.WHITE
	app.world_hover.outlines.hover(ThingOutlines.thing_of(drawn[CHEST]["record"], colour), false)
	check(all_wear(drawn[CHEST]["meshes"], ThingOutlines.HOVER_STRENGTH) and all_wear(drawn[CORPSE]["meshes"], ThingOutlines.REVEAL_STRENGTH),
		"the hovered one is brighter than the rest")
	app.world_hover.outlines.hover(null, false)
	check(all_wear(drawn[CHEST]["meshes"], ThingOutlines.REVEAL_STRENGTH), "and as the rest once the pointer leaves")

	lying.append(thing(SECOND_CHEST, "A wooden chest has been left here.", "chest"))
	contents(lying)
	await settle(30)
	drawn = things()
	check(drawn.has(SECOND_CHEST) and all_wear(drawn[SECOND_CHEST]["meshes"], ThingOutlines.REVEAL_STRENGTH), "a thing that comes while Alt is held is lit")

	lying = lying.filter(func(object: Dictionary) -> bool: return object["index"] != SECOND_CHEST)
	contents(lying)
	await settle(30)
	drawn = things()
	check(not drawn.has(SECOND_CHEST) and all_wear(drawn[CHEST]["meshes"], ThingOutlines.REVEAL_STRENGTH),
		"a thing that goes while Alt is held leaves the rest lit")

	var left_behind: Array = door_meshes("north")
	left_behind.append_array(drawn[CHEST]["meshes"])
	left_behind.append_array(drawn[CORPSE]["meshes"])
	link.position_changed.emit({"serverId": 101})
	link.package_received.emit("Room.Info", {"id": 101, "exits": {"e": {"id": 102}}})
	await settle(30)
	check(dark(left_behind), "the room left behind with Alt held goes dark")
	link.position_changed.emit({"serverId": 102})
	link.package_received.emit("Room.Info", {"id": 102, "exits": {"w": {"id": 101}, "n": {"id": 104}}})
	contents(lying)
	await settle(30)
	app.hud.doors.refresh()
	await settle(30)
	drawn = things()
	check(drawn.has(CHEST) and all_wear(drawn[CHEST]["meshes"], ThingOutlines.REVEAL_STRENGTH), "and is lit again on the way back")

	await release_alt()
	check(lit().is_empty(), "Alt up leaves nothing lit: %d" % lit().size())
	corpse = things()[CORPSE]["record"]["node"]
	app.world_hover.outlines.hover(ThingOutlines.thing_of(things()[CORPSE]["record"], colour), false)
	check(corpse.plate.told, "hovering a corpse shows its words")
	app.world_hover.outlines.hover(ThingOutlines.thing_of(things()[CORPSE]["record"], colour), true)
	check(not corpse.plate.told, "but not twice where the pill already says them")
	app.world_hover.outlines.hover(null, false)

	await hold_alt()
	check(not lit().is_empty(), "Alt again")
	await key(KEY_W, true)
	await pass_time(0.0)
	check(lit().is_empty(), "another key with Alt is the look ahead, and takes the silhouettes away: %d" % lit().size())
	await key(KEY_W, false)
	await release_alt()

	await hold_alt()
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await pass_time(0.0)
	check(lit().is_empty(), "a lost focus takes them away: %d" % lit().size())
	await release_alt()

	var layer := CanvasLayer.new()
	root.add_child(layer)
	var window := Control.new()
	window.size = Vector2(200, 200)
	window.visible = false
	layer.add_child(window)
	DialogStack.join(window, func() -> void: window.hide())
	await hold_alt()
	check(not lit().is_empty(), "Alt before the window")
	window.show()
	await settle(4)
	await pass_time(0.0)
	check(lit().is_empty(), "a window that opens takes them away: %d" % lit().size())
	layer.queue_free()
	await release_alt()
	app.queue_free()
	await settle(4)
	if not failed:
		print("PASS: things are silhouetted and named only while hovered or while Alt is held")
	end_test(1 if failed else 0)
