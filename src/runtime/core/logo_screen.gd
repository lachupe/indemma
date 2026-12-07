class_name LogoScreen
extends Control


const MEANING: String = "Quenya for “mind-picture” — a vision or image transferred directly from one mind to another"
const TITLE_TEXT: String = "INDEMMA"
const TITLE_FONT: FontFile = preload("res://assets/fonts/CinzelDecorative-Regular.ttf")
const MEANING_FONT: FontFile = preload("res://assets/fonts/CormorantGaramond-Italic.ttf")
const TENGWAR: Texture2D = preload("res://assets/brand/indemma-tengwar.png")

const DESIGN_W: float = 1920.0
const DESIGN_H: float = 1080.0
const TITLE_TOP: float = 250.0
const TITLE_SIZE: float = 150.0
const TITLE_SPACING: float = 14.0
const TENGWAR_TOP: float = 500.0
const TENGWAR_SCALE: float = 1.25
const MEANING_TOP: float = 790.0
const MEANING_SIZE: float = 36.0
const BAR_TOP: float = 905.0
const BAR_HALF: float = 170.0
const BAR_HEIGHT: float = 4.0

const DENSE := Color8(15, 13, 11)
const INNER := Color8(34, 29, 23)
const TITLE_COLOUR := Color8(242, 232, 207)
const TEXT_COLOUR := Color8(233, 223, 199)
const ACCENT := Color8(176, 141, 86)
const TRACK := Color8(52, 46, 38)

@export_range(0.3, 1.0) var logo_share: float = 1.0

var ground: TextureRect = null
var title: Label = null
var tengwar: TextureRect = null
var meaning: Label = null
var bar: ProgressBar = null
var footer: VBoxContainer = null
var _title_font: FontVariation = null


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground = TextureRect.new()
	ground.texture = _vignette()
	ground.stretch_mode = TextureRect.STRETCH_SCALE
	ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ground)
	_title_font = FontVariation.new()
	_title_font.base_font = TITLE_FONT
	title = _label(TITLE_TEXT, _title_font, TITLE_COLOUR)
	tengwar = TextureRect.new()
	tengwar.texture = TENGWAR
	tengwar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tengwar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tengwar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tengwar)
	meaning = _label(MEANING, MEANING_FONT, TEXT_COLOUR)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.add_theme_stylebox_override("background", _box(TRACK))
	bar.add_theme_stylebox_override("fill", _box(ACCENT))
	add_child(bar)
	footer = VBoxContainer.new()
	add_child(footer)
	resized.connect(_layout)


func _ready() -> void:
	_layout()


func show_name(on: bool) -> void:
	for part: Control in [title, tengwar, meaning]:
		part.visible = on


func set_progress(fraction: float) -> void:
	bar.value = clampf(fraction, 0.0, 1.0)


func scale_now() -> float:
	return minf(size.x / DESIGN_W, size.y * logo_share / DESIGN_H)


func _layout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var k: float = scale_now()
	var area_h: float = size.y * logo_share
	var top: float = (area_h - DESIGN_H * k) / 2.0
	_title_font.spacing_glyph = roundi(TITLE_SPACING * k)
	title.add_theme_font_size_override("font_size", maxi(1, roundi(TITLE_SIZE * k)))
	_centre(title, top + TITLE_TOP * k)
	var glyphs := Vector2(TENGWAR.get_width(), TENGWAR.get_height()) * TENGWAR_SCALE * k
	tengwar.size = glyphs
	tengwar.position = Vector2((size.x - glyphs.x) / 2.0, top + TENGWAR_TOP * k)
	meaning.add_theme_font_size_override("font_size", maxi(1, roundi(MEANING_SIZE * k)))
	_centre(meaning, top + MEANING_TOP * k)
	bar.custom_minimum_size = Vector2.ZERO
	bar.size = Vector2(BAR_HALF * 2.0 * k, maxf(3.0, BAR_HEIGHT * k))
	bar.position = Vector2((size.x - bar.size.x) / 2.0, top + BAR_TOP * k)
	footer.position = Vector2(0.0, area_h)
	footer.size = Vector2(size.x, size.y - area_h)


func _centre(label: Label, y: float) -> void:
	label.size = label.get_minimum_size()
	label.position = Vector2((size.x - label.size.x) / 2.0, y)


func _label(text: String, font: Font, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_color_override("font_color", colour)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


static func _box(colour: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(2)
	return box


static func _vignette() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, INNER)
	gradient.set_color(1, DENSE)
	gradient.set_offset(0, 0.0)
	gradient.set_offset(1, 1.0)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	return texture
