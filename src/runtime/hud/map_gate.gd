class_name MapGate
extends RefCounted

# FEAT.219 and FEAT.220, the start of a run on the HUD. Until a character is in the game the screen shows no UI: the user,
# 2026-11-09: "until char loads, do not show any UI elements". One state, `in_game`, set by StartController
# (set_in_game()): offline when a profile is played or made, online when MMapper's session state says `game` "playing" or "void" (SessionState.in_game).
# Not in the game: a veil in the world's ground colour stands over the 3D view and under every HUD layer, and the ONE
# rule in refresh() holds back the in-game layers and parts: the HUD layer (side panels, action bar, room, avatar,
# status), the log layer (the transcript), the minimap with its compass, the clock. Staying visible are what stands
# outside them: the settings (menu), the start and profile windows and the loading status (popup layer). Only
# visibility is held; everything keeps loading and updating behind it, so the screen is complete the frame the character
# is in, and a panel's own toggle (the minimap option, the room) still holds after, as the gate only holds back.
#
# Also the one place for how far above the middle the character windows stand (lift()): the shader-loading panel
# has the bottom of the window (LoadingPanel).

## How far above the middle character creation and selection stand, in the UI's 1280 x 800 units.
const CHARACTER_LIFT: float = 64.0

## The user, 2026-11-09, on hiding the transcript too: "possibly" it shows later for the online login prompts. The one
## switch: true brings the log back while online and not yet in (MUME's prompts are answered there).
const LOGIN_TRANSCRIPT: bool = false

## Whether a character is in the game (a run with no start window is in from the start).
var in_game: bool = true
## Whether a profile is played offline, without MUME (StartController's "offline" phases): windows open at their large
## size then (WindowPlace.default_large(), ADR 0194).
var offline: bool = false
## Online and not yet in, with LOGIN_TRANSCRIPT on: the transcript stands for the login prompts.
var transcript_for_login: bool = false
## The minimap's own option (Discovery's minimap setting), which the in-game state only holds back.
var minimap_option: bool = true
## Made by attach(): a HUD that never attaches the gate (a test's) owns no node that nothing would free.
var veil: ColorRect
var hud: Hud

## Puts the veil under the HUD's layers; once.
func attach(owner_hud: Hud) -> void:
	if hud != null:
		return
	hud = owner_hud
	var layer := CanvasLayer.new()
	layer.name = "MapVeilLayer"
	layer.layer = 0
	veil = ColorRect.new()
	veil.name = "MapVeil"
	veil.color = Color(0.035, 0.04, 0.05, 1.0)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.visible = not in_game
	layer.add_child(veil)
	hud.add_child(layer)
	refresh()

func set_in_game(on: bool, login_transcript: bool = false, offline_run: bool = false) -> void:
	in_game = on
	offline = offline_run
	transcript_for_login = LOGIN_TRANSCRIPT and login_transcript and not on
	refresh()

## The one rule: what the screen holds back until a character is in.
func refresh() -> void:
	if hud == null:
		return
	veil.visible = not in_game
	hud.base.visible = in_game
	hud.log_layer.visible = in_game or transcript_for_login
	hud.game_clock.visible = in_game
	apply_minimap_option(minimap_option)
	hud.refresh_console()
	# The windows' default size follows the state (ADR 0194).
	hud.windows.place_all()

## The minimap is shown where the option says so and a character is in the game.
func apply_minimap_option(shown: bool) -> void:
	minimap_option = shown
	if hud == null:
		return
	var want: bool = shown and in_game
	if hud.minimap.visible != want:
		hud.minimap.visible = want
		hud.queue_layout()
