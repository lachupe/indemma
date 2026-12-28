class_name MapGate
extends RefCounted

signal login_form_wanted
signal in_game_changed(on: bool)

const CHARACTER_LIFT: float = 64.0
const LOGIN_CHIP_WORDS: String = "Back to login form"
const LOGIN_CHIP_TOP: float = 34.0

var in_game: bool = true
var offline: bool = false
var terminal_login: bool = false
var minimap_option: bool = true
var veil: LogoScreen
var login_chip := Button.new()
var hud: Hud

func _init() -> void:
	HeldNodes.own(self)

func attach(owner_hud: Hud) -> void:
	if hud != null:
		return
	hud = owner_hud
	var layer := CanvasLayer.new()
	layer.name = "MapVeilLayer"
	layer.layer = 0
	veil = LogoScreen.new()
	veil.name = "MapVeil"
	veil.bar.visible = false
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.ground.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.visible = not in_game
	layer.add_child(veil)
	hud.add_child(layer)
	login_chip.name = "BackToLoginForm"
	HudStyle.soft_button(login_chip, LOGIN_CHIP_WORDS)
	login_chip.tooltip_text = "Bring the login window back"
	login_chip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, int(LOGIN_CHIP_TOP))
	login_chip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	login_chip.visible = false
	login_chip.pressed.connect(func() -> void: login_form_wanted.emit())
	hud.top.add_child(login_chip)
	refresh()

func set_in_game(on: bool, offline_run: bool = false) -> void:
	var turned: bool = in_game != on
	in_game = on
	offline = offline_run
	if on:
		set_terminal_login(false)
	refresh()
	if turned:
		in_game_changed.emit(on)

func set_terminal_login(on: bool) -> void:
	var want: bool = on and not in_game
	if want == terminal_login:
		return
	terminal_login = want
	if hud != null:
		hud.set_view_mode("transcript" if want else hud.kept_view, false)
		hud.apply_view()
	refresh()
	if want and hud != null and hud.console != null:
		hud.console.input.grab_focus.call_deferred()

func refresh() -> void:
	if hud == null:
		return
	if veil.visible != not in_game:
		veil.visible = not in_game
		if veil.is_inside_tree():
			veil.get_viewport().update_mouse_cursor_state()
	hud.base.visible = in_game
	hud.log_layer.visible = in_game or terminal_login
	hud.map_clock.visible = in_game
	hud.menu.visible = in_game
	hud.top_strip.status.visible = in_game
	hud.transcript_chip.visible = in_game and hud.transcript_covers_screen()
	hud.pregame_bar.visible = not in_game
	login_chip.visible = terminal_login
	apply_minimap_option(minimap_option)
	hud.refresh_console()
	hud.windows.place_all()
	hud.queue_layout()

func apply_minimap_option(shown: bool) -> void:
	minimap_option = shown
	if hud == null:
		return
	var want: bool = shown and in_game
	if hud.minimap.visible != want:
		hud.minimap.visible = want
		hud.queue_layout()
