class_name MapGate
extends RefCounted

const CHARACTER_LIFT: float = 64.0

const LOGIN_TRANSCRIPT: bool = false

var in_game: bool = true
var offline: bool = false
var transcript_for_login: bool = false
var minimap_option: bool = true
var veil: LogoScreen
var hud: Hud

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
	veil.visible = not in_game
	layer.add_child(veil)
	hud.add_child(layer)
	refresh()

func set_in_game(on: bool, login_transcript: bool = false, offline_run: bool = false) -> void:
	in_game = on
	offline = offline_run
	transcript_for_login = LOGIN_TRANSCRIPT and login_transcript and not on
	refresh()

func refresh() -> void:
	if hud == null:
		return
	veil.visible = not in_game
	hud.base.visible = in_game
	hud.log_layer.visible = in_game or transcript_for_login
	hud.game_clock.visible = in_game
	hud.menu.visible = in_game
	apply_minimap_option(minimap_option)
	hud.refresh_console()
	hud.windows.place_all()

func apply_minimap_option(shown: bool) -> void:
	minimap_option = shown
	if hud == null:
		return
	var want: bool = shown and in_game
	if hud.minimap.visible != want:
		hud.minimap.visible = want
		hud.queue_layout()
