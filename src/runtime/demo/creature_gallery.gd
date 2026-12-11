class_name CreatureGallery
extends Node3D

# Every creature the project can draw, stood in a grid and labelled.
#
# Choosing character art is a looking problem, not a reading one: a catalogue entry saying
# "uruk resolves to Orc.gltf" tells you nothing about whether the thing is the right size,
# the right style, or facing the right way. This puts them side by side at the heights they
# will actually stand at, through the same code path the game uses -- EntityView measures
# and scales each model on load -- so what you see here is what a room will show.
#
# Two views. ARCHETYPES answers "what does MUME's world look like", one figure per kind of
# creature, using whatever the catalogue picked. MODELS answers "what have I got", every
# model found under assets/creatures whether an archetype claims it or not, which is how you
# spot the good one a keyword missed.

const MODE_ARCHETYPES: String = "archetypes"
const MODE_MODELS: String = "models"
## Floor space per figure. A troll is 2.6 tall, so this is wide enough that neighbours do
## not overlap and tight enough that the whole set fits one screen.
const SPACING: float = 3.4
const ROW_SPACING: float = 3.4
## Longest a caption may get before it is cut. Two neighbours' captions must not meet.
const CAPTION_LIMIT: int = 18

var catalogue: CreatureCatalogue = CreatureCatalogue.load_default()
var lighting := MapLighting.new()
var rig := OrbitRig.new()
var figures := Node3D.new()
var status := Label.new()

var mode: String = MODE_ARCHETYPES
## Shows only entries whose label contains this, so a single archetype's candidates can be
## compared against each other.
var filter: String = ""
var entries: Array[Dictionary] = []
## Label pixel size for the current framing, so names stay readable at any grid size.
var _label_scale: float = 0.0035
## Orthographic drops the perspective divide, so a figure at the back is drawn at the same
## scale as one at the front. That is what makes two models comparable; perspective is
## better for judging one on its own.
var orthographic: bool = false

func _init() -> void:
	HeldNodes.own(self)

func _ready() -> void:
	lighting.name = "Lighting"
	add_child(lighting)
	lighting.snap(BakedRooms.OPEN)
	figures.name = "Figures"
	add_child(figures)
	add_child(rig)
	rig.max_zoom = 400.0
	setup_status()
	build()

func setup_status() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	status.position = Vector2(14.0, 10.0)
	status.add_theme_color_override("font_color", Color(0.90, 0.89, 0.84))
	status.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.08))
	status.add_theme_constant_override("outline_size", 6)
	layer.add_child(status)
	add_child(layer)

# -- Building --------------------------------------------------------------------------

func build() -> void:
	for child: Node in figures.get_children():
		child.queue_free()
	entries = gather()
	var columns: int = maxi(1, ceili(sqrt(float(entries.size()))))
	var rows: int = ceili(float(entries.size()) / float(columns))
	# Framing first, because the labels are sized against it: a name has to stay legible
	# whether five creatures are shown or eighty.
	frame(columns, rows)
	_label_scale = rig.camera.size / 2900.0
	for index: int in range(entries.size()):
		var entry: Dictionary = entries[index]
		var column: int = index % columns
		var row: int = index / columns
		var spot := Vector3(
			(float(column) - float(columns - 1) * 0.5) * SPACING,
			0.0,
			(float(row) - float(rows - 1) * 0.5) * ROW_SPACING)
		place(entry, spot)
	update_status()

## What to show, in a stable order so that two runs can be compared.
func gather() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if mode == MODE_ARCHETYPES:
		var names: Array = catalogue.archetypes.keys()
		names.sort()
		for archetype: String in names:
			# Asked for by name rather than resolved from one: an archetype's own name is
			# not always one of the words it matches -- MUME says "a mother eagle", never
			# "a bird" -- so going through the matcher would show the wrong body.
			var appearance: Dictionary = catalogue.appearance_of(archetype, archetype)
			var entry: Dictionary = appearance.duplicate()
			# Passed whole, so a stand-in shows with its body tint and a beast with its clips.
			entry["label"] = archetype
			entry["detail"] = str(appearance["model"]).get_file() \
				+ (" (stand-in)" if TypedRead.flag(appearance, "stand_in") else "") \
				+ (" (silhouette)" if TypedRead.flag(appearance, "silhouette") else "")
			found.append(entry)
	else:
		for path: String in catalogue.model_paths:
			found.append({
				"label": path.get_file().get_basename(),
				"detail": path.trim_prefix(CreatureCatalogue.CREATURE_ROOT + "/").get_base_dir(),
				"model": path,
				"height": CreatureCatalogue.FALLBACK_HEIGHT,
				"tint": Color(0.62, 0.60, 0.55),
			})
	if filter.is_empty():
		return found
	var needle: String = filter.to_lower()
	var kept: Array[Dictionary] = []
	for entry: Dictionary in found:
		if needle in str(entry["label"]).to_lower() or needle in str(entry["model"]).to_lower():
			kept.append(entry)
	return kept

func place(entry: Dictionary, spot: Vector3) -> void:
	var view := EntityView.new()
	figures.add_child(view)
	view.configure_creature(entry, "")
	catalogue.dress(view, entry)
	view.position = spot
	# Turned a little off square so that depth reads; a figure seen flat on is a silhouette.
	view.rotation.y = PI + 0.35

	var label := Label3D.new()
	label.text = "%s\n%s" % [shorten(str(entry["label"])), shorten(str(entry["detail"]))]
	label.font_size = 26
	label.pixel_size = _label_scale
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.outline_size = 8
	label.outline_modulate = Color(0.04, 0.05, 0.07, 0.9)
	# At the feet: above the head runs into the row behind at this camera angle.
	label.position = spot + Vector3(0.0, 0.02, 0.9)
	figures.add_child(label)

static func shorten(text: String) -> String:
	return text if text.length() <= CAPTION_LIMIT else text.substr(0, CAPTION_LIMIT - 1) + "…"

func frame(columns: int, rows: int) -> void:
	var width: float = float(columns) * SPACING
	var depth: float = float(rows) * ROW_SPACING
	rig.focus = Vector3(0.0, 0.8, 0.0)
	rig.yaw = 0.0
	rig.pitch = 0.74
	# The map view offsets the camera to clear its side panel; a gallery has no panel and
	# wants the grid in the middle.
	rig.camera.h_offset = 0.0
	rig.camera.projection = Camera3D.PROJECTION_ORTHOGONAL if orthographic \
		else Camera3D.PROJECTION_PERSPECTIVE
	# camera.size frames the view vertically, so the grid's width has to be divided by the
	# aspect before the two are compared. The depth is foreshortened by the camera's pitch
	# first. Framing on the raw numbers leaves most of the view empty.
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = viewport_size.x / maxf(viewport_size.y, 1.0)
	rig.camera.size = maxf(8.0, maxf(width / maxf(aspect, 0.1), depth * sin(rig.pitch)) * 1.2)
	rig.pan_bounds = Rect2(-width, -depth, width * 2.0, depth * 2.0)
	rig.update_camera()

func update_status() -> void:
	var lines: String = "%s — %d shown" % [mode, entries.size()]
	if not filter.is_empty():
		lines += "  (filter: %s)" % filter
	lines += "\n%d models found, %d of them townsfolk" % [
		catalogue.model_count(), catalogue.fallback_models.size()]
	lines += "    %s" % ("orthographic" if orthographic else "perspective")
	lines += "\nTab: archetypes / models    O: projection    R: reframe    right-drag orbit"
	status.text = lines

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_TAB:
		mode = MODE_MODELS if mode == MODE_ARCHETYPES else MODE_ARCHETYPES
		build()
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_O:
		orthographic = not orthographic
		build()
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_R:
		build()
		get_viewport().set_input_as_handled()
