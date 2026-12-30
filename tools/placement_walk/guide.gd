extends Node

const _Study = preload("res://tools/placement_walk/study.gd")
const _Stage = preload("res://tools/placement_walk/stage.gd")
const _StudyWalker = preload("res://tools/placement_walk/study_walker.gd")

const APART: float = 1024.0
const CAPTION_WIDE: float = 380.0
const CAPTION_SIZE: int = 13
const CAPTION_GAP: float = 10.0
const CAPTION_GROUND: float = 0.88
const KINDS: Dictionary[String, String] = {
	"level": "level floor",
	"step": "test ramp",
	"proposed": "proposed road",
	"paper": "paper line",
	"incomplete": "NOT DRAWN, jumps",
	"drop": "OPEN EDGE, jumps",
	"jump": "jumps",
	"outside": "leaves the study",
}
const LEGEND: String = "Blue: proposed road.  Amber: paper line, not a design.  Violet: test ramp.  Red: drawn, but not walkable.  Grey: room floor.  The minimap shows today's layout."

var app: MapExplorer
var study: _Study
var stage := _Stage.new()
var walker: _StudyWalker
var note: String = ""
var _caption := PanelContainer.new()
var _label: Label
var _legend: Label
var _room: String = ""
var _revision: int = -1
var _walking: bool = false

func _init(explorer: MapExplorer, from: _Study) -> void:
	app = explorer
	study = from
	walker = _StudyWalker.new(app.contexts, study, Vector3.ZERO)
	app.walker = walker

static func take_offline(explorer: MapExplorer) -> OfflineLink:
	var link := OfflineLink.new()
	link.attached = false
	link.driving = false
	link.open_state = ""
	explorer.link.free()
	explorer.link = link
	return link

func begin() -> String:
	if not app.navigator.free_travel():
		return "the client is not travelling offline"
	var why: String = study.mismatch(app.catalogue)
	if not why.is_empty():
		return why
	var low: float = INF
	for cell: Vector3i in app.catalogue.room_table.cells():
		low = minf(low, cell.x * Grid.SIZE)
	walker.base = Vector3(low - study.extent.end.x - APART, 0.0, 0.0)
	stage.position = walker.base
	stage.visible = false
	add_child(stage)
	stage.build(study)
	walker.folded.connect(_on_folded)
	app.rig.land = _land_under
	_add_caption()
	return ""

func inside() -> bool:
	return study.has(app.body_view.body_room)

func unknown(id: String, way: String) -> bool:
	return DiscoveryPolicy.of(app.catalogue).way_unknown(app.catalogue, id, way)

func ways_of(id: String) -> String:
	var out: PackedStringArray = []
	for link: _Study.Link in study.links_of(id):
		if not unknown(id, link.way):
			out.append("%s: %s%s" % [link.way, KINDS[link.kind], " (%s)" % link.note if not link.note.is_empty() else ""])
	return "\n".join(out)

func _process(delta: float) -> void:
	if app.catalogue == null or app.loading or stage.study == null:
		return
	_place_caption()
	var here: String = app.body_view.body_room
	var within: bool = inside()
	stage.visible = within
	app.window.visible = not within
	for feature: Node in app.features:
		if feature is FarWays:
			(feature as FarWays).visible = not within
	if within:
		stage.look_from(app.actor.global_position)
		walker.turn_with_walk(app.actor, delta)
		var box := AABB(study.extent.position + walker.base, study.extent.size)
		app.rig.pan_bounds = Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(Grid.SIZE)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(app.catalogue)
	var walking: bool = walker.walked_link(app.actor) != null
	var told: bool = here == _room and policy.map_revision == _revision
	if told and walking == _walking:
		return
	stage.show_known(unknown, here, walking and policy.map_revision == _revision)
	_revision = policy.map_revision
	_walking = walking
	if not told:
		_tell(_room, here)
		_room = here

func _tell(from: String, here: String) -> void:
	_legend.visible = study.has(here)
	if not study.has(here):
		_label.text = "Outside the study: today's game."
		return
	var lines: PackedStringArray = ["Study %s, %d rooms. Not built, not baked." % [study.sha.left(12), study.rooms.size()]]
	lines.append("Here: %s (%s), %.1f m" % [study.rooms[here].name, here, study.rooms[here].level])
	var link: _Study.Link = walker.walked_link(app.actor)
	note = ""
	if link != null and link.to == here and link.from == from:
		note = "Reached %s by %s" % [link.way, KINDS[link.kind]]
		if link.route >= 0:
			var route: _Study.Route = study.routes[link.route]
			note += ": %s, from %s" % [route.title, route.source]
			if not route.holds.is_empty():
				note += "\nOpen points: " + " ".join(route.holds)
	elif not from.is_empty() and from != here:
		var jumped: _Study.Link = study.link_of(from, here, "")
		note = "Jumped, no floor walked" + (": " + jumped.note if jumped != null and not jumped.note.is_empty() and not unknown(from, jumped.way) else "")
	if not note.is_empty():
		lines.append(note)
	lines.append("")
	lines.append(ways_of(here))
	_label.text = "\n".join(lines)

func _add_caption() -> void:
	var layer := CanvasLayer.new()
	layer.layer = app.hud.base.layer
	add_child(layer)
	var ground := HudStyle.panel(HudStyle.ink(null, &"surface_window"), CAPTION_GAP, true, CAPTION_GROUND)
	ground.border_color = HudStyle.ink(null, &"outline")
	_caption.add_theme_stylebox_override(&"panel", ground)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.custom_minimum_size.x = CAPTION_WIDE
	layer.add_child(_caption)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", int(CAPTION_GAP))
	_caption.add_child(column)
	_label = HudStyle.text("", CAPTION_SIZE, &"text")
	_legend = HudStyle.text(LEGEND, CAPTION_SIZE, &"text_dim")
	for words: Label in [_label, _legend] as Array[Label]:
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(words)

func caption_rect() -> Rect2:
	return _caption.get_global_rect()

func _place_caption() -> void:
	var top: float = CAPTION_GAP
	for ground: Dictionary in app.hud.grounds.shown:
		if ground["name"] == &"top_left":
			var taken: Rect2 = ground["rect"]
			top = taken.end.y + CAPTION_GAP
	_caption.position = Vector2(CAPTION_GAP, top)
	_caption.reset_size()

func _land_under(x: float, z: float, feet: float) -> float:
	return NAN if inside() else app.camera_controller.land_under(x, z, feet)

func _on_folded(offset: Vector3) -> void:
	app.rig.focus += offset
	app.rig.update_camera()
