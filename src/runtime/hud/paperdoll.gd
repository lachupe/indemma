extends Control

## Original 2D silhouettes, normalized for readability rather than relative race height.
const STAGE_SIZE := Vector2i(200, 360)
const RACES: PackedStringArray = ["man", "elf", "dwarf", "hobbit", "orc", "troll"]
var race: String = "man"
var texture: Texture2D
var fit_anatomy: bool = false
## Crop the empty margins of the artwork in the equipment frame. The contact sheet retains them.
const BODY_BOUNDS: Dictionary = {"man": Vector2(24, 326), "elf": Vector2(15, 334),
	"dwarf": Vector2(72, 323), "hobbit": Vector2(93, 332), "orc": Vector2(40, 328), "troll": Vector2(16, 333)}

func _init() -> void:
	name = "PaperDoll"
	custom_minimum_size = Vector2(STAGE_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_race("man")

func set_race(value: String) -> void:
	race = silhouette_race(value)
	texture = load("res://assets/ui/silhouettes/%s.svg" % race)
	queue_redraw()

## Which of the six silhouettes stands for a race as a profile or MUME names it: a half-elf is
## drawn as an elf, a Black Númenórean and anything unknown as a man. Shared with the player's
## frame (UnitFrame), whose portrait is the head of the same silhouette.
static func silhouette_race(value: String) -> String:
	var found: String = "man"
	for candidate: String in RACES:
		if candidate in value.to_lower():
			found = candidate
	if "dwar" in value.to_lower():
		found = "dwarf"
	return found

func _draw() -> void:
	var centre := size * Vector2(0.5, 0.48)
	draw_circle(centre, minf(size.x * 0.48, size.y * 0.35), Color(0.13, 0.18, 0.21, 0.32))
	draw_line(Vector2(size.x * 0.5, 8), Vector2(size.x * 0.5, size.y - 8), Color(0.4, 0.5, 0.55, 0.10))
	if texture != null:
		if fit_anatomy:
			var bounds: Vector2 = BODY_BOUNDS[race]
			draw_texture_rect_region(texture, Rect2(Vector2.ZERO, size), Rect2(0, bounds.x, 200, bounds.y - bounds.x))
		else:
			draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false)
