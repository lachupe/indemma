class_name EquipButtons
extends HBoxContainer

# Equipment swap placeholders (2026-10-12): cloak for movement, defence and offence;
# boots for movement and defence. Deliberately no commands, profile overrides or editors.
# The pictures reuse the existing generated item artwork and its recorded provenance.
# FEAT.27 (the user, 2026-10-13): the action words are role glyphs now -- a boot for movement, a shield for
# defence, a sword for offence (assets/ui/icons) -- drawn over the button's right end beside the item's own
# picture, which still says which item the button stands for. The word stays where a reader looks for it: the
# button's tooltip (assets/ui/icons/README.md keeps accessible names for icon-only controls). The casting glyph
# prepared there has no button and no command here.

const CLOAK: String = "res://assets/items/defaults/armour-cloak/v001.png"
const BOOTS: String = "res://assets/items/defaults/armour-boots/v001.png"
## The role glyphs, by the words they replace.
const GLYPHS: Dictionary = {"Move": "res://assets/ui/icons/move.svg",
	"Defence": "res://assets/ui/icons/defense.svg", "Offence": "res://assets/ui/icons/offense.svg"}
const DEFAULTS: Array[Dictionary] = [
	{"label": "Move", "icon": CLOAK},
	{"label": "Defence", "icon": CLOAK},
	{"label": "Offence", "icon": CLOAK},
	{"label": "Move", "icon": BOOTS},
	{"label": "Defence", "icon": BOOTS},
]
const ICON_SIZE: float = 24.0
## The role glyph's side, in pixels; the gap between it and the item's picture, and from the button's edge.
const GLYPH_SIZE: float = 16.0
const GLYPH_GAP: float = 3.0
const GLYPH_EDGE: float = 3.0

var buttons: Array[Button] = []

func _init() -> void:
	name = "EquipButtons"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", 4)
	for index: int in range(DEFAULTS.size()):
		var entry: Dictionary = DEFAULTS[index]
		var purpose: String = str(entry["label"])
		var button := Button.new()
		HudStyle.framed_button(button, "", HudStyle.SMALL_SIZE)
		button.name = "Equip%d" % (index + 1)
		button.icon = load(str(entry["icon"])) as Texture2D
		button.expand_icon = true
		button.custom_minimum_size = Vector2(ICON_SIZE + GLYPH_GAP + GLYPH_SIZE + GLYPH_EDGE * 2.0, ICON_SIZE + 4.0)
		button.add_theme_constant_override("icon_max_width", int(ICON_SIZE))
		button.add_theme_constant_override("h_separation", 4)
		# The role glyph, over the button's right end: it takes no pointer of its own, and the word it stands for
		# stays the button's tooltip and accessible name (assets/ui/icons/README.md).
		var glyph := TextureRect.new()
		glyph.name = "Role"
		glyph.texture = load(str(GLYPHS[purpose])) as Texture2D if GLYPHS.has(purpose) else null
		glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glyph.modulate = HudStyle.fade(0.9)
		button.add_child(glyph)
		button.tooltip_text = purpose
		button.resized.connect(func() -> void: place_glyph(button, glyph))
		add_child(button)
		buttons.append(button)

## The role glyph at its button's right end, centred on the item's picture.
func place_glyph(button: Button, glyph: TextureRect) -> void:
	var side: float = minf(GLYPH_SIZE, maxf(button.size.y - 8.0, 8.0))
	glyph.size = Vector2(side, side)
	glyph.position = Vector2(button.size.x - side - GLYPH_EDGE, (button.size.y - side) * 0.5)

# Keep the HUD's existing binding interface while these buttons remain presentation only.
func bind(_library: HudIcons, _sender: Callable, _gate: SessionGate, _who: Callable = Callable()) -> void:
	pass

func open_profile(_store: ProfileStore, _profile: Dictionary) -> void:
	pass

## The purposes the buttons stand for ("Move", "Defence", "Offence"), as they read, for comparing.
func purposes() -> PackedStringArray:
	var words: PackedStringArray = []
	for child: Node in get_children():
		if child is Button and not child.is_queued_for_deletion():
			words.append((child as Button).tooltip_text)
	return words
