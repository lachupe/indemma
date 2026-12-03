class_name CycleStrip
extends PanelContainer

# The small strip a held cycle shows (FEAT.478 slice 2, KeyCycles): a list's options in a row, the candidate marked,
# beside where its setting shows (mood, alertness and the spellcasting effort by the mode row in the lower right, the
# view by the log). Shown while the modifier is held and the key has been tapped again; gone at the commit, Escape or
# a cut-off. It takes no pointer. Its look is HudStyle's only (Fable's plan 1.2, rule 4): no colour or size of its own.

const GAP: float = 6.0

var row := HBoxContainer.new()
## Where it should stand beside: KeyCycles.anchor_of() for the list shown.
var cycles: KeyCycles = null

func _init() -> void:
	name = "CycleStrip"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", HudStyle.soft_panel())
	row.add_theme_constant_override("separation", int(GAP))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)

## Follows `source`'s cycles: shown at each step, hidden at the end.
func follow(source: KeyCycles) -> void:
	cycles = source
	source.shown.connect(show_options)
	source.hidden.connect(func() -> void: visible = false)

## The options, the candidate marked, beside where the list's setting shows.
func show_options(list_name: String, options: PackedStringArray, candidate: String) -> void:
	for child: Node in row.get_children():
		row.remove_child(child)
		child.queue_free()
	for option: String in options:
		var picked: bool = option == candidate
		var word: Label = HudStyle.text(option.capitalize(), HudStyle.SMALL_SIZE, &"accent" if picked else &"text_dim")
		if picked:
			HudStyle.embolden(word)
		row.add_child(word)
	reset_size()
	visible = true
	var beside: Rect2 = cycles.anchor_of(list_name) if cycles != null else Rect2()
	place(beside)
	# Its words' sizes are known for sure only after a frame: placed again then.
	place.call_deferred(beside)

## The candidate as shown, for the tests.
func candidate() -> String:
	for child: Node in row.get_children():
		var word := child as Label
		if word != null and word.theme_type_variation == HudPalette.LABEL_VARIATIONS.find_key(&"accent"):
			return word.text.to_lower()
	return ""

## Above `beside` (global), at its right edge where it stands in the right half of the screen, else at its left; at the
## screen's bottom centre when the setting does not show.
func place(beside: Rect2) -> void:
	var room: Vector2 = get_viewport_rect().size if is_inside_tree() else Vector2(1280.0, 720.0)
	var own: Vector2 = get_combined_minimum_size()
	size = own
	var at := Vector2((room.x - own.x) * 0.5, room.y - own.y - GAP * 8.0)
	if beside.has_area():
		var right: bool = beside.get_center().x > room.x * 0.5
		at = Vector2(beside.end.x - own.x if right else beside.position.x, beside.position.y - own.y - GAP)
	at.x = clampf(at.x, GAP, maxf(GAP, room.x - own.x - GAP))
	at.y = clampf(at.y, GAP, maxf(GAP, room.y - own.y - GAP))
	global_position = at
