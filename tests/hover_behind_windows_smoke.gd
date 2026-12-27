# tier: fast
extends "res://tests/test_support.gd"

const ZONE: String = "lhun-valley"

class EveryZone extends ZoneController:
	var zoned: bool = true
	func zone_under(_point: Vector2) -> String:
		return ZONE if zoned else ""

var app: MapExplorer
var failed: bool = false
var mural := Node3D.new()
var every: EveryZone
var cards: Array[HoverCard] = []

func _initialize() -> void:
	run.call_deferred()

func point_at(at: Vector2) -> void:
	carry_mural()
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * at
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await settle(4)

func carry_mural() -> void:
	var camera: Camera3D = root.get_camera_3d()
	mural.global_transform = camera.global_transform.translated_local(Vector3(0.0, 0.0, -camera.near - 5.0))

func hovers() -> PackedStringArray:
	await settle(4)
	var at: Vector2 = root.get_mouse_position()
	var out: PackedStringArray = []
	if not app.world_hover.zone.is_empty() or not app.zones.hovered.is_empty() or app.zones.tip.visible:
		out.append("zone")
	if app.window.tooltip.panel.visible:
		out.append("prop")
	if app.world_hover.pill.visible:
		out.append("pill")
	every.zoned = false
	app.world_hover.clear()
	await settle(2)
	for card: HoverCard in cards:
		if not card.blocked(root, at):
			out.append("figure card")
	if not app.ground_loot.blocked(root, at):
		out.append("item card")
	every.zoned = true
	app.world_hover.clear()
	await settle(2)
	return out

func covered(at: Vector2, where: String) -> void:
	await point_at(at)
	var found: PackedStringArray = await hovers()
	check(found.is_empty(), "%s: nothing of the world is hovered: %s (over %s)" % [where, found, root.gui_get_hovered_control()])

func open_world(at: Vector2, where: String) -> void:
	await point_at(at)
	var found: PackedStringArray = await hovers()
	for kind: String in ["zone", "prop", "figure card", "item card"]:
		check(found.has(kind), "%s: the world's %s is hovered: %s (over %s)" % [where, kind, found, root.gui_get_hovered_control()])

func start() -> void:
	root.size = Vector2i(1280, 800)
	var map := MapCatalogue.new()
	map.index_room({"room_id": "5", "server_id": "705", "name": "Dark Alcove", "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["CAVERN"], "description": ["A dark alcove in the rock."]}, "exits": {}})
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle(3)
	app.catalogue = map
	app.overlay = MapOverlay.new()
	check_eq(BakedFixture.layout(map, app.overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, app.overlay), "", "the made-up map's edges are baked")
	app.window.configure(map, app.overlay, "5")
	link.feed([ProtocolFrames.char_name("Tester")])
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "trade": 1, "echo": true}]])
	app.navigator.confirm_room("5", true)
	link.feed([[Protocol.MMAPPER_MAP_POSITION, {"serverId": 705}]])
	await settle(10)
	mural.set_meta("extent", AABB(Vector3(-200.0, -200.0, -0.5), Vector3(400.0, 400.0, 1.0)))
	mural.set_meta("tooltip", "Mural")
	root.add_child(mural)
	var targets: Array[Node3D] = [mural]
	app.window.extra_tooltip_targets = targets
	app.window.tooltip.wait_seconds = 0.0
	for found: Node in app.hud.popup_layer.find_children("*", "Control", true, false):
		if found is HoverCard:
			cards.append(found)
	check(cards.size() == 1, "the Hud has its figure card")

func run() -> void:
	await start()
	var real: ZoneController = app.commands.land_zones
	every = EveryZone.new(null, app.zones.book)
	app.commands.land_zones = every
	var hud: Hud = app.hud
	var world_at: Vector2 = hud.free_rect.get_center()
	for line: int in range(60):
		hud.console.write("Short line %d.\n" % line)
	await open_world(world_at, "the Log view")

	hud.set_view_mode("transcript")
	await settle(4)
	var panel: Rect2 = hud.console.get_global_rect()
	await covered(Vector2(panel.position.x + 3.0, panel.get_center().y), "the Transcript's margin")
	await covered(panel.get_center(), "right of the Transcript's short lines")
	await open_world(Vector2((panel.end.x + root.get_visible_rect().end.x) * 0.5, world_at.y), "beside the Transcript")

	await point_at(world_at)
	hud.set_full_transcript(true)
	await settle(4)
	check(hud.transcript_covers_screen(), "the Transcript covers the screen")
	var screen: Rect2 = root.get_visible_rect()
	for share: Vector2 in [Vector2(0.03, 0.5), Vector2(0.3, 0.5), Vector2(0.5, 0.5), Vector2(0.75, 0.6), Vector2(0.97, 0.6)]:
		await covered(screen.size * share, "the full screen Transcript at %s" % share)
	hud.set_full_transcript(false)
	hud.set_view_mode("log")
	await settle(4)
	await open_world(world_at, "back in the Log view")

	var window := PanelContainer.new()
	window.name = "SomeWindow"
	window.custom_minimum_size = Vector2(300.0, 200.0)
	window.visible = false
	HudStyle.window_ground(window, 12.0)
	var words := Label.new()
	words.text = "Words"
	window.add_child(words)
	hud.add_popup(window, false)
	window.visible = true
	await settle(4)
	await covered(window.get_global_rect().get_center(), "a window of the Hud")
	window.visible = false

	var menu := PopupMenu.new()
	menu.add_item("One")
	menu.add_item("Two")
	root.add_child(menu)
	await open_world(world_at, "before a menu opens")
	menu.popup(Rect2i(Vector2i(world_at) - Vector2i(30, 20), Vector2i(120, 60)))
	await settle(4)
	await covered(world_at, "a menu opened under the pointer")
	menu.hide()
	await settle(2)
	await open_world(world_at, "the menu closed")

	app.commands.land_zones = real
	every.card.free()
	every.notice.free()
	every.tip.free()
	mural.queue_free()
	menu.queue_free()
	print("hover behind windows smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)
