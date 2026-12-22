extends Control

## Reusable complete-image circular portrait, independent of HUD bars and layout.
const PaperDoll = preload("res://src/runtime/hud/paperdoll.gd")
const Catalogue = preload("res://src/runtime/profile/avatar_catalogue.gd")
const GROUND := Color(0.34, 0.32, 0.26, 0.95)
const CIRCLE_SHADER: Shader = preload("res://src/runtime/hud/avatar_circle.gdshader")
var race: String = ""
var texture: Texture2D
var avatar_id: String = ""
var catalogue := Catalogue.new()
var _image := TextureRect.new()

static func warm_drawn() -> Array[Dictionary]:
	return [{"shader": CIRCLE_SHADER.resource_path, "warmed": "only its source: the material is made with each portrait (MaterialLibrary.shaded), the unit frame's as the HUD is built; the canvas pipeline compiles at its first draw (a canvas warm-up is PERF.18)"}]

func _init() -> void:
	name = "Portrait"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.material = MaterialLibrary.shaded(CIRCLE_SHADER)
	add_child(_image)
	resized.connect(_layout_image)
	set_race("")
	HudStyle.on_theme(self, queue_redraw)

func _ready() -> void:
	_layout_image()

func set_race(value: String) -> void:
	race = value
	avatar_id = ""
	_image.visible = false
	texture = load("res://assets/ui/silhouettes/%s.svg" % PaperDoll.silhouette_race(value))
	queue_redraw()

func set_profile(profile: Dictionary) -> void:
	set_race(str(profile.get("race", "")))
	var id: String = str(profile.get("avatar_id", ""))
	var item: Dictionary = catalogue.entry(id)
	if not item.is_empty() and catalogue.compatible(item, profile):
		set_avatar(id)
	else:
		# No saved choice (or one that does not fit): the catalogue's first match for race, sex and class, as the group
		# frames; the silhouette only where the catalogue has none (the user, 2026-10-17: a picture is expected).
		find_avatar(str(profile.get("sex", "")), str(profile.get("class", "")))

## Compatibility hook for HUD group frames that know identity but have no saved portrait choice. The race, sex and
## class may come as MUME writes them (GMCP "Half-Elf", "Black Numenorean", "Female"); the catalogue's words are asked.
func find_avatar(sex: String = "", klass: String = "", _character: String = "") -> void:
	if sex.is_empty() or not avatar_id.is_empty():
		return
	var available: Array[Dictionary] = catalogue.choices({"race": race_id(race), "sex": sex.strip_edges().to_lower(),
		"class": klass.strip_edges().to_lower()})
	if not available.is_empty():
		set_avatar(str(available[0]["id"]))

## A race as the catalogue names it (data/races.json's ids): MUME's word or a profile's id.
static func race_id(value: String) -> String:
	var word: String = value.strip_edges().to_lower()
	if word.is_empty():
		return ""
	if "numen" in word or "númen" in word:
		return "numenorean"
	if "half" in word and "elf" in word:
		return "half-elf"
	return PaperDoll.silhouette_race(word)

func set_avatar(id: String) -> void:
	var image: Texture2D = catalogue.texture(id)
	if image == null:
		set_race(race)
		return
	avatar_id = id
	texture = image
	_image.texture = image
	_image.visible = true
	_layout_image()
	queue_redraw()

func _layout_image() -> void:
	var side: float = minf(size.x, size.y)
	_image.position = (size - Vector2.ONE * side) * 0.5
	_image.size = Vector2.ONE * side
	queue_redraw()

func head_region() -> Rect2:
	var bounds: Vector2 = PaperDoll.BODY_BOUNDS[PaperDoll.silhouette_race(race)]
	var tall: float = (bounds.y - bounds.x) * 0.25 + 4.0
	var wide: float = minf(tall * size.x / maxf(size.y, 1.0), float(PaperDoll.STAGE_SIZE.x))
	return Rect2(PaperDoll.STAGE_SIZE.x * 0.5 - wide * 0.5, bounds.x - 4.0, wide, tall)

## The ground behind the silhouette; a host (UnitFrame.Portrait) gives its own palette's.
func ground_style() -> StyleBox:
	return HudStyle.soft_panel(GROUND, 12, 0.0, 0.0)

func _draw() -> void:
	if not avatar_id.is_empty():
		return
	var area := Rect2(Vector2.ZERO, size)
	draw_style_box(ground_style(), area)
	if texture != null:
		draw_texture_rect_region(texture, area, head_region(), HudStyle.fade(1.0 if not race.is_empty() else 0.45))
