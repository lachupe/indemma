class_name PkPill
extends Button

const NAME: String = "PkPill"
const LABEL: String = "PK"
const TOOLTIP_MANUAL: String = "PK mode on · click to turn off"
const TOOLTIP_AUTO: String = "PK mode on (player fight) · client helpers off"

var pk_switch: PkSwitch = null

static func attach(hud: Hud, bound: PkSwitch) -> PkPill:
	var made := PkPill.new()
	made.bind(bound)
	if hud != null:
		hud.attach_capture_mark(made, TopStrip.Mark.PK)
	return made

func _init() -> void:
	name = NAME
	HudStyle.bare_button(self, LABEL, HudStyle.SMALL_SIZE)
	focus_mode = Control.FOCUS_NONE
	HudStyle.on_theme(self, repaint)
	repaint()
	visible = false
	pressed.connect(_on_pressed)

func bind(bound: PkSwitch) -> void:
	if pk_switch != null and pk_switch.changed.is_connected(_on_changed):
		pk_switch.changed.disconnect(_on_changed)
	pk_switch = bound
	if pk_switch != null:
		pk_switch.changed.connect(_on_changed)
	refresh()

func _on_changed(_on: bool) -> void:
	refresh()

func _on_pressed() -> void:
	if pk_switch != null:
		pk_switch.toggle()

func repaint() -> void:
	HudStyle.tint(self, &"danger")

func refresh() -> void:
	var on: bool = pk_switch != null and pk_switch.active()
	visible = on
	if not on:
		return
	text = LABEL
	tooltip_text = TOOLTIP_AUTO if pk_switch.auto and not pk_switch.manual else TOOLTIP_MANUAL
	repaint()
