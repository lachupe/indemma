# tier: fast
extends "res://tests/test_support.gd"

# Silhouettes and words of the room's things (docs/current/hud-and-input.md, "Silhouettes and words"; FEAT.909),
# synthetic: a made-up cave with a plain door and a hidden one, a chest, a corpse and loot in the room and an orc.
# At rest nothing is lit and no thing's words show; Alt held lights every actionable thing and shows its words, never
# the orc or a door not yet found; the hovered one is brighter; what comes while Alt is held is lit too; another key
# takes them away; let go, every mesh wears what it wore before.
#
#   ./run.sh --headless --script tests/thing_outline_smoke.gd

const ORC: int = 11
const CHEST: int = 0
const CORPSE: int = 1
const SECOND_CHEST: int = 2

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
	return WorldHover.door_meshes(app.world_hover.outlines._ports, direction)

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
	contents(lying)
	await settle(30)
	app.objects_view.show_items(PackedStringArray(["a long sword", "a torch"]))
	app.session_controller.update_facts()
	app.hud.doors.refresh()
	await settle(30)

	var drawn: Dictionary = things()
	check(drawn.has(CHEST) and drawn.has(CORPSE), "the chest and the corpse are drawn: %s" % [drawn.keys()])
	var gate: Array[MeshInstance3D] = door_meshes("north")
	check(not gate.is_empty() and app.objects_view.pile.visible, "the gate and the loot are drawn")
	check(lit().is_empty(), "at rest nothing is lit: %d" % lit().size())
	var corpse: EntityView = drawn[CORPSE]["record"]["node"]
	check(not corpse.plate.told and words_shown() == [false, false], "at rest a thing shows no words: %s" % [words_shown()])
	var before: Dictionary = {}
	for mesh: MeshInstance3D in meshes():
		before[mesh] = mesh.material_overlay

	await key(KEY_ALT, true)
	await settle(4)
	drawn = things()
	for index: int in [CHEST, CORPSE]:
		check(all_wear(drawn[index]["meshes"], ThingOutlines.REVEAL_STRENGTH), "Alt lights thing %d" % index)
	check(all_wear(door_meshes("north"), ThingOutlines.REVEAL_STRENGTH), "Alt lights the door")
	check(all_wear(under(app.objects_view.pile), ThingOutlines.REVEAL_STRENGTH), "Alt lights the loot")
	check(door_meshes("east").all(func(mesh: MeshInstance3D) -> bool: return is_zero_approx(strength(mesh.material_overlay))),
		"a hidden door not yet found stays dark")
	check(under(app.occupants.view_of(ORC)).all(func(mesh: MeshInstance3D) -> bool: return is_zero_approx(strength(mesh.material_overlay))),
		"nobody standing here is lit")
	check(corpse.plate.told and words_shown() == [true, true], "Alt shows the things' words: %s" % [words_shown()])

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

	await key(KEY_ALT, false)
	await settle(4)
	check(lit().is_empty(), "Alt up leaves nothing lit: %d" % lit().size())
	var changed: int = 0
	for mesh: Variant in before:
		if is_instance_valid(mesh) and (mesh as MeshInstance3D).material_overlay != before[mesh]:
			changed += 1
	corpse = things()[CORPSE]["record"]["node"]
	check(changed == 0 and not corpse.plate.told and words_shown() == [false, false],
		"every mesh wears what it wore and the words are gone: %d changed, %s" % [changed, words_shown()])
	app.world_hover.outlines.hover(ThingOutlines.thing_of(things()[CORPSE]["record"], colour), false)
	check(corpse.plate.told, "hovering a corpse shows its words")
	app.world_hover.outlines.hover(ThingOutlines.thing_of(things()[CORPSE]["record"], colour), true)
	check(not corpse.plate.told, "but not twice where the pill already says them")
	app.world_hover.outlines.hover(null, false)

	await key(KEY_ALT, true)
	await settle(4)
	check(not lit().is_empty(), "Alt again")
	await key(KEY_W, true)
	await settle(4)
	check(lit().is_empty(), "another key with Alt is the look ahead, and takes the silhouettes away: %d" % lit().size())
	await key(KEY_W, false)
	await key(KEY_ALT, false)
	app.queue_free()
	await settle(4)
	if not failed:
		print("PASS: things are silhouetted and named only while hovered or while Alt is held")
	end_test(1 if failed else 0)
