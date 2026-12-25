extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const Probe = preload("res://tools/figures_ground_probe.gd")

const OURS: PackedStringArray = ["Halbarad", "Beregond", "Mablung", "Damrod", "Ioreth", "Elladan", "Gimrin", "Thorald",
	"Haldan", "Anborn", "Elrohir", "Derufin"]
const THEIRS: PackedStringArray = ["*an Orc*", "*a Troll*", "*a Black Numenorean*"]
const WILD: PackedStringArray = ["a brown bear", "a grey wolf"]
const WILD_COUNT: int = 3
const OURS_FROM: int = 101
const THEIRS_FROM: int = 201
const WILD_FROM: int = 301
const STAGES: String = "lines,hit,rescue,third"

var app: MapExplorer
var drawing: bool = DisplayServer.get_name() != "headless"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	create_timer(float(HeadlessWorld.argument("limit", "900"))).timeout.connect(quit.bind(2))
	var out: String = HeadlessWorld.argument("out", "res://build/battle_line")
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 800)
	var link := OfflineLink.new()
	link.attached = false
	link.driving = false
	app = await HeadlessWorld.boot(self, map_path, HeadlessWorld.OVERLAY, link) as MapExplorer
	if app.catalogue == null:
		quit(1)
		return
	for layer: Node in app.hud.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	app.window.tooltip.visible = false
	if drawing:
		var why: String = await HeadlessWorld.await_drawn_view(self, app)
		if not why.is_empty():
			push_error(why)
			quit(1)
			return
	var floors: PackedStringArray = HeadlessWorld.list("floors")
	for id: String in floors:
		await floor_counted(id)
	if floors.is_empty():
		for id: String in HeadlessWorld.list("rooms", ["119414", "3184"]):
			await stage_room(link, id, out)
	print("battle_line_capture: done")
	quit(0)

func floor_counted(id: String) -> void:
	app.navigator.request_room(id, true)
	await Probe.settle(self, app)
	var places: Array[Vector3] = app.occupants.legal_places()
	print("OPEN %s %d %s things %d doors %d" % [id, places.size(), app.occupants.room_rect.size, app.occupants.obstacles.size(), app.occupants.doors.size()])

func stage_room(link: OfflineLink, id: String, out: String) -> void:
	link.feed([[Protocol.ROOM_CHARS_SET, []]])
	app.navigator.request_room(id, true)
	await Probe.settle(self, app)
	app.world_clock.set_preview(12.5, 0.0)
	for step: int in range(3):
		app.lighting.advance(30.0)
	for stage: String in HeadlessWorld.argument("stages", STAGES).split(",", false):
		link.feed([[Protocol.ROOM_CHARS_SET, []]])
		await process_frame
		link.feed([[Protocol.ROOM_CHARS_SET, crowd_of(stage)]])
		if stage == "rescue":
			await rested()
			link.feed([[Protocol.MMAPPER_COMBAT_EVENT, {"kind": Protocol.COMBAT_KIND_RESCUE, "actor": OURS[1], "target": "you"}]])
			for index: int in range(0, 13, 2):
				link.feed([[Protocol.ROOM_CHARS_UPDATE, {"id": THEIRS_FROM + index, "fighting": OURS_FROM + 1}]])
		await rested()
		tell(id, stage)
		view_told(id, stage)
		if stage == "lines":
			floor_told(id)
		if drawing:
			await pictures("%s/%s-%s" % [out, id, stage])

func rested() -> void:
	while app.occupants.views.values().any(func(view: EntityView) -> bool: return not view.has_body() or view.fade > 0.01):
		await process_frame
	await Probe.still(self, app)
	await create_timer(1.5).timeout
	while app.combat_camera.is_processing() and (app.combat_camera.waiting() or app.combat_camera.easing()):
		await process_frame
	await create_timer(0.5).timeout

func view_told(id: String, stage: String) -> void:
	var box := Rect2()
	for figure: EntityView in app.occupants.views.values() + [app.actor]:
		for height: float in [0.0, figure.figure_height() + CombatCamera.NAME_RISE]:
			var at: Vector2 = app.rig.camera.unproject_position(figure.global_position + Vector3.UP * height * figure.scale.y)
			box = box.expand(at) if box != Rect2() else Rect2(at, Vector2.ZERO)
	print("VIEW %s %s framed %s, camera size %.1f of %.1f, the fight at %s of %s, free %s" % [id, stage, app.combat_camera.framing, app.rig.camera.size,
		app.camera_controller.player_zoom(), box, root.get_visible_rect().size, app.hud.free_rect])

func pictures(named: String) -> void:
	var axis: Vector3 = app.occupants.global_basis * app.occupants.field.axis
	var along: float = atan2(-axis.x, -axis.z)
	await picture(named + "-game")
	app.combat_camera.set_process(false)
	var before := Vector3(app.rig.yaw, app.rig.pitch, app.rig.camera.size)
	for view: String in ["behind", "side"]:
		app.rig.yaw = along + (PI / 2.0 if view == "side" else 0.0)
		app.rig.pitch = 0.75
		app.rig.camera.size = float(HeadlessWorld.argument("size", "22"))
		app.rig.settle_keep()
		await rested()
		await picture("%s-%s" % [named, view])
	app.rig.yaw = before.x
	app.rig.pitch = before.y
	app.rig.camera.size = before.z
	app.rig.settle_keep()
	app.camera_controller.set_first_person(true)
	app.fps.yaw = along
	app.fps.pitch = -0.05
	app.fps.orient()
	await rested()
	await picture(named + "-eyes")
	app.camera_controller.set_first_person(false)
	app.rig.camera.size = before.z
	app.rig.settle_keep()
	app.combat_camera.set_process(true)
	await rested()

func picture(named: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(named + ".png")
	print("battle_line_capture: %s.png" % ProjectSettings.globalize_path(named))

func tell(id: String, stage: String) -> void:
	var occupants: RoomOccupants = app.occupants
	var rows: PackedStringArray = ["you %s" % told(occupants, RoomChars.PLAYER, occupants.viewer)]
	for figure: int in occupants.views:
		rows.append("%d %s" % [figure, told(occupants, figure, occupants.stand_point(figure, occupants.mob_of(figure)))])
	print("BATTLE %s %s size %.2f spacing %.2f gap %.2f floor %d: %s" % [id, stage, occupants.crowd_scale, occupants.crowd_pitch,
		RoomOccupantsFight.line_gap(occupants, occupants.field), occupants.legal_places().size(), "; ".join(rows)])

func floor_told(id: String) -> void:
	var occupants: RoomOccupants = app.occupants
	print("FLOOR %s scale %.3f rect %s deck %s things %s lying %s doors %s ways %s" % [id, occupants.room_scale, occupants.room_rect, occupants.deck_here() != null, occupants.things, occupants.lying, occupants.doors, RoomArea.of(occupants.ground_view).ways])
	for ahead: int in range(9, -9, -1):
		var row: String = ""
		for aside: int in range(-8, 9):
			var at: Vector3 = occupants.field.at(float(aside) * occupants.room_scale, float(ahead) * occupants.room_scale)
			row += "#" if not occupants.legal(at) else ("." if RoomOccupantsFloor.in_sight(occupants, at) else "o")
		print("FLOOR %s %3d %s" % [id, ahead, row])

func told(occupants: RoomOccupants, figure: int, at: Vector3) -> String:
	var axis: Vector3 = occupants.field.axis
	var from: Vector3 = at - occupants.viewer
	return "%s%s %.1f/%.1f" % [RoomOccupantsLine.Camp.find_key(occupants.line.camp_of(figure)),
		" front" if occupants.line.stands_first(figure) else "", from.dot(axis), from.dot(axis.cross(Vector3.UP))]

static func crowd_of(stage: String) -> Array[Dictionary]:
	var crowd: Array[Dictionary] = []
	var each: int = 7 if stage == "third" else 13
	for index: int in range(each - 1):
		crowd.append(person(OURS_FROM + index, OURS[index], "ally", foe_of(stage, index, THEIRS_FROM)))
	for index: int in range(each):
		var foe: Variant = foe_of(stage, index, OURS_FROM)
		if stage in ["hit", "rescue"] and index % 2 == 0:
			foe = "you"
		crowd.append(person(THEIRS_FROM + index, THEIRS[index % THEIRS.size()], "enemy", foe))
	if stage == "third":
		for index: int in range(WILD_COUNT):
			crowd.append(person(WILD_FROM + index, WILD[index % WILD.size()], "npc", (OURS_FROM if index % 2 == 0 else THEIRS_FROM) + 2 + index))
	return crowd

static func foe_of(stage: String, index: int, others: int) -> int:
	if stage == "third" and index >= 2 and index < 2 + WILD_COUNT:
		return WILD_FROM + index - 2
	return others + index % 2

static func person(id: int, name: String, type: String, foe: Variant) -> Dictionary:
	return {"id": id, "name": name, "type": type, "position": "standing", "fighting": foe}
