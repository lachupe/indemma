# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const Probe = preload("res://tools/water_depth_probe.gd")
const FiguresProbe = preload("res://tools/figures_ground_probe.gd")

const ROOMS: Dictionary = {"5939": "", "12192": "", "4989": "swim", "5375": "float", "708": "", "110683": "swim",
	"110714": "swim"}
const MESHY_BODY: String = "res://assets/creatures/meshy/players/Black_Numenorean_Warrior_Male_Meshy.glb"
const MESHY_RACE: String = "numenorean"
const GULF: Array[String] = ["110683", "110714"]
const HEAD_OVER: float = 0.3
const HEAD_OVER_SWIMMING: float = 0.05
const SHOULDERS_OVER: float = 0.2
const FLOOR: float = 0.05

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func check_row(row: Dictionary, who: String) -> void:
	print(Probe.describe(row))
	var id: String = row["room"]
	var along: bool = str(row["name"]).ends_with("[swimming along]")
	var surface: float = FiguresProbe.survey_surface(row)
	check(not is_nan(surface), "%s%s: the %s under the figure is found" % [who, id, "water's surface" if bool(row["swims"]) else "drawn ground"])
	check(str(row["figure_water"]) == ROOMS[id], "%s%s: the figure is in the water as '%s': '%s'" % [who, id, ROOMS[id], row["figure_water"]])
	var head: float = FiguresProbe.over_surface(row, "head", surface)
	var shoulders: float = FiguresProbe.over_surface(row, "shoulders", surface)
	if str(ROOMS[id]).is_empty():
		check(absf(float(row["feet"]) - surface) <= FLOOR, "%s%s: the wader stands on the floor: feet %+.3f" % [who, id, float(row["feet"]) - surface])
		check(absf(float(row["float"])) < 0.01, "%s%s: and is not lowered: %.3f" % [who, id, float(row["float"])])
	elif along:
		check(head >= HEAD_OVER_SWIMMING, "%s%s: swimming along, the head is over the water: %+.3f" % [who, id, head])
	else:
		check(bool(row["swims"]), "%s%s: the figure treads water" % [who, id])
		check(head >= HEAD_OVER, "%s%s: treading water, the head is over the water: %+.3f" % [who, id, head])
		check(shoulders >= SHOULDERS_OVER, "%s%s: and the shoulders: %+.3f" % [who, id, shoulders])

const WADE_DEPTH: float = 0.7
func check_bake_waded() -> void:
	var layout: MapLayout = app.catalogue.layout
	var ground: GroundHeight = layout.ground
	var rule: int = 0
	var listed: int = 0
	var unlisted: Array[String] = []
	var not_rule: Array[String] = []
	var deep: Array[String] = []
	for id: String in app.catalogue.room_table.ids():
		if layout.frame_of(id) != MapLayout.WORLD or layout.realised(id) or layout.storey_of(id) != 0 or is_nan(ground.reach_level(id)):
			continue
		var waded: bool = WaterRooms.waded(app.catalogue, app.overlay, id)
		rule += 1 if waded else 0
		listed += 1 if ground.waded(id) else 0
		if waded and not ground.waded(id):
			unlisted.append(id)
		elif ground.waded(id) and not waded:
			not_rule.append(id)
		if ground.waded(id) and waded:
			var middle: Vector3 = RectIndex.room_transform(layout, id).origin
			var depth: float = ground.reach_level(id) - ground.at(middle.x, middle.z)
			if depth > WADE_DEPTH + 0.05:
				deep.append("%s %.2f" % [id, depth])
	print("waded: the rule %d rooms with the bake's water, the bake lists %d" % [rule, listed])
	check(rule >= 5, "The bake's water holds the map's lone rooms of open water on the land: %d" % rule)
	print("waded: listed by the bake, not by the rule on this layout: %s" % [not_rule])
	check(unlisted.is_empty(), "Every room the rule wades (WaterRooms.waded()) is in the bake's waded list (water.json), its bed carved for it: not listed %s" % [unlisted])
	for id: String in not_rule:
		check(app.walker.room_water(id) == "", "A room the bake lists as waded is waded in the game: %s '%s'" % [id, app.walker.room_water(id)])
	check(deep.is_empty(), "A waded room's bed lies at most %.1f under its water at its middle: %s" % [WADE_DEPTH, deep])

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return
	var lone: int = 0
	for id: String in app.catalogue.room_table.ids():
		if app.catalogue.field(id, "terrain", "") in ["WATER", "RAPIDS"] and WaterRooms.pool_shape(app.catalogue, app.overlay, id) != Vector4.ZERO:
			lone += 1
			check(app.walker.room_water(id) == "", "A lone room of open water, %s %s, is waded: '%s'" % [id, app.catalogue.field(id, "name", ""), app.walker.room_water(id)])
	check(lone >= 10, "The map has its lone rooms of open water: %d" % lone)
	check_bake_waded()
	var ids: Array[String] = []
	for id: String in ROOMS:
		ids.append(id)
	var rows: Array[Dictionary] = await Probe.survey(self, app, ids)
	var seen: Dictionary = {}
	for row: Dictionary in rows:
		seen[row["room"]] = true
		check_row(row, "")
	check(seen.size() == ROOMS.size(), "Every room was measured: %s" % [seen.keys()])
	if ResourceLoader.exists(MESHY_BODY):
		app.actor.rebody({"model": MESHY_BODY, "height": app.race_table.height(MESHY_RACE), "tint": Color.WHITE}, "")
		await process_frame
		var gulf: Array[String] = []
		gulf.assign(GULF)
		for row: Dictionary in await Probe.survey(self, app, gulf):
			check_row(row, "the Meshy body: ")
	else:
		check(false, "The user's body is installed: %s" % MESHY_BODY)
	app.navigator.request_room("110683", true)
	await FiguresProbe.settle(self, app)
	app.link.feed([[Protocol.ROOM_CHARS_SET, [{"id": 41, "name": "a guard", "type": "npc"}]]])
	await FiguresProbe.still(self, app)
	await await_until(func() -> bool:
		return app.occupants.views.values().any(func(view: EntityView) -> bool: return is_instance_valid(view) and view.swims()),
		15.0, "a mob swimming in 110683")
	await create_timer(EntityView.FLOAT_SECONDS + 0.5).timeout
	var others: int = 0
	for key: int in app.occupants.views:
		var view: EntityView = app.occupants.views[key]
		if not is_instance_valid(view):
			continue
		var at: Vector3 = view.global_position
		var surface: float = float(app.walker.ground_field().surface(at.x, at.z, at.y).get("water_y", NAN))
		print("110683: in the room %s water '%s' swim clips %s, %s, mount %s, feet %+.3f over the water" % [view.name, view.water,
			view.clips.has("swim_idle"), view.clips.has("swim"), view.saddle.mount, at.y - surface])
		if not view.swims():
			continue
		others += 1
		check(not is_nan(surface), "110683: the water's surface under %s is found" % view.name)
		var bones: Dictionary = await Probe.lowest_bones(self, view)
		check(view.is_visible_in_tree(), "110683: %s in the room is drawn" % view.name)
		var scale: float = view.global_transform.basis.get_scale().y
		var head: float = (float(bones["head"]) - surface) / scale
		var shoulders: float = (float(bones["shoulders"]) - surface) / scale
		check(head >= HEAD_OVER and shoulders >= SHOULDERS_OVER,
			"110683: %s treading water keeps its head (%+.3f) and shoulders (%+.3f) over the water, drawn at scale %.3f"
			% [view.name, head, shoulders, scale])
	check(others > 0, "110683: a mob in the room swims there: %d of %d" % [others, app.occupants.views.size()])
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])
	print("water depth smoke: %d rows in %d rooms, %d lone rooms of open water %s" % [rows.size(), seen.size(), lone, "FAILED" if failed else "OK"])
	end_test(1 if failed else 0)
