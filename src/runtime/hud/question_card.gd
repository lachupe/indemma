class_name QuestionCard
extends CanvasLayer

signal answered(choice: String)

const WIDTH: float = 420.0
const HEIGHT_SHARE: float = 0.3

var card := PanelContainer.new()
var question_line: Label = HudStyle.text("", HudStyle.BODY_SIZE, &"title")
var choice_row := HFlowContainer.new()
var _id: int = -1

func _init() -> void:
	name = "QuestionLayer"
	layer = Hud.POPUP_LAYER + 2
	card.name = "QuestionCard"
	card.visible = false
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = HEIGHT_SHARE
	card.anchor_bottom = HEIGHT_SHARE
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	HudStyle.keep_keys_away(card)
	HudStyle.window_ground(card, 14.0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP)
	card.add_child(column)
	column.add_child(HudStyle.text("MUME asks", HudStyle.SMALL_SIZE, &"text_dim"))
	question_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question_line.custom_minimum_size = Vector2(WIDTH, 0.0)
	column.add_child(question_line)
	choice_row.add_theme_constant_override("h_separation", HudStyle.GAP)
	choice_row.add_theme_constant_override("v_separation", HudStyle.GAP)
	choice_row.alignment = FlowContainer.ALIGNMENT_END
	column.add_child(choice_row)
	add_child(card)

func ask(id: int, question: String, choices: PackedStringArray) -> void:
	if id == _id:
		return
	_id = id
	question_line.text = question
	for old: Node in choice_row.get_children():
		choice_row.remove_child(old)
		old.queue_free()
	for choice: String in choices:
		var button := Button.new()
		HudStyle.window_button(button, choice, &"", _answer.bind(id, choice))
		HudStyle.keep_keys_away(button)
		choice_row.add_child(button)
	card.visible = not choices.is_empty()
	card.reset_size()

func dismiss() -> void:
	card.visible = false

func forget() -> void:
	_id = -1
	dismiss()

func stay() -> void:
	card.visible = true

func _answer(id: int, choice: String) -> void:
	if id != _id or not card.visible:
		return
	dismiss()
	answered.emit(choice)
