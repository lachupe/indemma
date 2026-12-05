class_name ModeLetters
extends HBoxContainer

# The character's switches as the left group of the status line, the one line across the very bottom of
# the screen (docs/current/hud-and-input.md, "Lower right: effects, modes and figures"; the user, 2026-10-02: "the switches and their current state").
# They were MUME's prompt letters R C W S in the band's left corner (TODO 11.7); the cells are still kept by
# those letters (`buttons["R"]`).
#
#     Ride · Climb · Swim · Sneak      (· Hidden, last, only while hidden)
#
# Each cell is its bare word, and its colour says the state (the user, 2026-10-02: "No need to write on or off
# for climb, ride etc. highlight by colour"): a light green at full strength while on, plain grey while off,
# warm while blocked (sneaking that cannot just now, the prompt's small s; Ride while the character is itself
# ridden, r), and the faintest while MUME has not said it or, for Ride, off with no mount known: nothing to
# click there. On and off differ in hue as well as in strength, so that they are told apart at a glance in
# small type. MUME's climbing modes are not told apart (the user, 2026-09-30: "mark it as just climb"). A
# cell's word never changes, so a state that changes moves nothing beside it. All of it is GMCP Char.Vitals
# through CharModes.
#
# A click sends MUME's own command -- plain `climb`, `swim`, `sneak`; on Ride `lead` while riding (the
# character gets down and the mount follows; the user, 2026-10-01: "Riding - to lead") and bare `ride`
# while not riding (dimmer where no mount is known, has_mount(): one ridden since the character came into
# the game, or one whose moves MUME states, but clickable: a horse just led is none of those); Ride does
# nothing while MUME has not said whether the character rides -- and never flips
# the cell: it fades and ignores clicks until the next Char.Vitals that carries the key, or
# AWAIT_SECONDS. When that answer carries the key, the state it confirms is said on the line over the band
# ("Climb on", "Swim off"; `answer`, FIX.143 -- the user, live play 2026-10-11: toggling climb produced no
# message while turning swim on did, and every toggle was to confirm its resulting state the same way).
# MUME refusing the command, or never answering, says nothing there: the model's own line answers a
# refusal. Hidden is a state only: MUME has no command that leaves a hiding place but moving. What a
# cell is about is its hint (KeyHints, while Alt is held): "sneak"; Ride's carries the mount's moves, "ride ·
# mount tired".
#
# Before the command goes the action model is asked for it by its own name (`lead`, `ride`, `climb`, `swim`,
# `sneak`), as the fight band asks (TODO 8.13 step 2c; bind_actions()): a block the rules have checked holds the
# first click and says why on the line over the band (`ride` in a fight: "No way! You are fighting for your life!"),
# and the same click again within a second is sent; a useless or unchecked answer is sent with its words. A
# refusal MMapper reports for that command (MMapper.Char.Refused `ride`, `lead` or `dismount` for R) ends the
# letter's wait at once, with MUME's words on that line.

const AWAIT_SECONDS: float = 5.0
const REFRESH_SECONDS: float = 0.25
## Letter -> [Char.Vitals key, the command a click sends, the cell's word]. HUD v1 round 4 (the user, 2026-10-11:
## "Ride Climb Swim Sneak in 'prompt' should be written as in prompt. Just capital letters in the same order"): the
## cell's word is the prompt's capital letter, and the cells stand in the prompt's order. The letters are MUME's
## (help prompt: R riding, W swim, S sneak, C climb, H hiding place). The order is read from the user's logs, where
## prompts end "CRW>" (472,866 times), "CW>", "RW>", "CR>", "CSW>": C before R and S, both before W. R against S
## (no prompt with both was seen) and H's place (none seen) are not verified; H stays last, shown only while hidden.
const LETTERS: Dictionary = {
	"C": ["climb", "climb", "C"],
	"R": ["ride", "lead", "R"],
	"S": ["sneak", "sneak", "S"],
	"W": ["swim", "swim", "W"],
	"H": ["hidden", "", "H"],
}
## On, blocked, off, and unknown (or nothing to click): the state is the colour alone. The effects strip beside
## the switches speaks the same language (EffectsStrip): a spell that is on, a trouble, a spell that is off.
## The palette's tokens of the four (FIX.453): `good`, `partial`, `off`, `unknown`; read through colour(), so a palette
## change recolours them.
const STATE_TOKENS: Dictionary[String, StringName] = {"on": &"good", "partial": &"partial", "off": &"off", "": &"unknown"}
## How a cell is faded while it waits for MUME's answer to a click.
const WAITING_ALPHA: float = 0.45

## The colour of a switch's `state` ("on", "partial", "off", "" while unknown) as `control` sees the palette now.
static func colour(control: Control, state: String) -> Color:
	return HudStyle.ink(control, STATE_TOKENS.get(state, &"unknown"))

## A cell's modulate: faded while it waits for MUME's answer, else none.
static func waiting_fade(awaiting: bool) -> Color:
	return HudStyle.fade(WAITING_ALPHA if awaiting else 1.0)

var modes: CharModes
var send: Callable
var gate: SessionGate
## (words: String) -> void: one line on the line over the band (ActionNotice), said with the state MUME
## confirms for a click's toggle ("Climb on", "Swim off"). Empty while nobody says anything there.
var answer: Callable
## What the character can do now (bind_actions()); null for letters that ask nobody.
var model: ActionModel
## The actions whose refusal ends R's wait: whichever of them the click sent, MUME's answer is about the mount.
const RIDE_ACTIONS: PackedStringArray = ["ride", "lead", "dismount"]
## Letter -> its button.
var buttons: Dictionary = {}
## Letter -> the "·" before its cell (none before the first).
var dots: Dictionary = {}
## Key -> {"at": seconds, "serial": the key's serial when sent}.
var pending: Dictionary = {}
## Whether the character has ridden since it came into the game: there is a mount to take again.
var rode: bool = false
var _since: float = 0.0
var _looks: Dictionary = {}

func _init() -> void:
	name = "ModeLetters"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	for letter: String in LETTERS:
		if not buttons.is_empty():
			var dot: Label = HudStyle.status_dot()
			add_child(dot)
			dots[letter] = dot
		var button := Button.new()
		HudStyle.status_cell(button, str(LETTERS[letter][2]))
		# One letter in a HIT-wide cell (FIX.452): centred, so the dots between the letters stay even.
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.name = "Mode" + letter
		button.pressed.connect(func() -> void: press(letter))
		add_child(button)
		buttons[letter] = button
	fit()
	visible = false

## Gives every cell the width of its word, measured with its own font.
func fit() -> void:
	for letter: String in LETTERS:
		HudStyle.status_width(buttons[letter], PackedStringArray([str(LETTERS[letter][2])]))

## The letters stand on the command row's corner ground (HudCorners; FIX.453), which reads over a daylight scene.
func _notification(what: int) -> void:
	# The font is the theme's: measured again where that changes.
	if what == NOTIFICATION_THEME_CHANGED and not buttons.is_empty():
		fit()
		# The colours are the palette's: painted again.
		_looks.clear()
		refresh()

func bind(character_modes: CharModes, sender: Callable, session_gate: SessionGate, answered: Callable = Callable()) -> void:
	modes = character_modes
	send = sender
	gate = session_gate
	answer = answered
	refresh()

## The action model: every letter asks it before it sends, and a refusal MMapper reports ends a letter's wait.
func bind_actions(source: ActionModel) -> void:
	if model != null and model.refusal_heard.is_connected(on_refusal):
		model.refusal_heard.disconnect(on_refusal)
	model = source
	if model != null:
		model.refusal_heard.connect(on_refusal)

## MUME refused a command (MMapper.Char.Refused): where it is the one a letter sent, its wait is over now. The
## model puts MUME's words on the reason line where the refusal answers the click.
func on_refusal(event: Dictionary) -> void:
	var action: String = str(event.get("action", ""))
	for letter: String in LETTERS:
		var key: String = str(LETTERS[letter][0])
		var command: String = str(LETTERS[letter][1])
		if pending.has(key) and not action.is_empty() and (action == command or (letter == "R" and action in RIDE_ACTIONS)):
			pending.erase(key)
			refresh()

## A click on `letter`: its command, sent once; the letter waits for MUME's answer.
func press(letter: String) -> void:
	var key: String = str(LETTERS[letter][0])
	var command: String = command_of(letter)
	if command.is_empty() or waiting(key):
		return
	if not send.is_valid():
		return
	# The model's word first, as for a band button: a checked block holds the first click and says why.
	if model != null and not model.press(StringName(command)):
		ActionNotice.flash(buttons[letter])
		return
	var went: Variant = send.call(command)
	if went == null or bool(went):
		pending[key] = {"at": now(), "serial": modes.serial(key) if modes != null else 0}
		refresh()

func waiting(key: String) -> bool:
	return pending.has(key)

## The line over the band, with the state MUME confirmed for `key` (FIX.143): "Climb on", "Swim off",
## "Sneak blocked", "Ride off". Nothing where the state is not known, or nobody says anything there.
func say_answer(key: String) -> void:
	if not answer.is_valid():
		return
	var words: String = answer_words(key)
	if not words.is_empty():
		answer.call(words)

## The words a confirmed toggle is answered with: its mode's name and the state MUME confirmed ("Climb on",
## "Swim off", "Sneak blocked"). "Sneak blocked" for the prompt's small s (on, but not possible just now)
## and "Ride ridden" for the small r; "" while MUME has said nothing of the key.
func answer_words(key: String) -> String:
	for letter: String in LETTERS:
		if str(LETTERS[letter][0]) != key:
			continue
		# The cell shows the prompt's bare letter; the answer names the mode, as MUME's own lines do.
		match state(letter):
			"on": return "%s on" % key.capitalize()
			"off": return "%s off" % key.capitalize()
			"partial": return "%s blocked" % key.capitalize() if letter == "S" else "%s ridden" % key.capitalize()
	return ""

## What a click on `letter` sends now, or "" for nothing: its command; on R `lead` while riding, bare
## `ride` while not riding, and nothing while MUME has not said whether the character rides.
func command_of(letter: String) -> String:
	if letter != "R":
		return str(LETTERS[letter][1])
	match state("R"):
		"on": return "lead"
		# Always `ride` while not riding: a mount just led or bought is one the client has not heard of (the user,
		# 2026-12-04: "I cannot click on R (ride) right after leading a horse. It does workd to send just ride
		# though"); MUME answers where there is none.
		"off": return "ride"
	return ""

## Whether there is a mount to ride again, as far as MUME has said: one ridden since the character came
## into the game, or one whose moves Char.Vitals states.
func has_mount() -> bool:
	return rode or (modes != null and not modes.word("mount-moves").is_empty())

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.mode_letters")
	process_frame_work(delta)
	FrameBudget.end(&"hud.mode_letters")

func process_frame_work(delta: float) -> void:
	var show: bool = gate != null and gate.playing()
	if show != visible:
		visible = show
		if show:
			refresh()
	if not show:
		return
	_since += delta
	if _since >= REFRESH_SECONDS:
		refresh()

func refresh() -> void:
	_since = 0.0
	for key: String in pending.keys():
		var entry: Dictionary = pending[key]
		# The next Char.Vitals that carries the key answers the click; AWAIT_SECONDS gives up on it. Only an
		# answer says where the toggle went (FIX.143): nothing is said for a click MUME never confirmed.
		var answered: bool = modes != null and modes.serial(key) > int(entry["serial"])
		if answered or now() - float(entry["at"]) > AWAIT_SECONDS:
			pending.erase(key)
			if answered:
				say_answer(key)
	# Leaving the game forgets the modes (CharModes.clear()), and the mount with them.
	if modes == null or not modes.known("ride"):
		rode = false
	elif modes.flag("ride") == 1:
		rode = true
	for letter: String in LETTERS:
		var look: Array = letter_look(letter)
		var button: Button = buttons[letter]
		var key: String = str(LETTERS[letter][0])
		var awaiting: bool = waiting(key)
		var signature: String = "%s|%s|%s" % [look, awaiting, command_of(letter)]
		if str(_looks.get(letter, "")) == signature:
			continue
		_looks[letter] = signature
		button.text = str(look[0])
		for which: String in ["font_color", "font_disabled_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			button.add_theme_color_override(which, look[1])
		# What the cell is about, as its hint (KeyHints, shown while Alt is held): "climb", "sneak".
		KeyHints.set_hint(button, str(look[2]))
		button.disabled = awaiting or command_of(letter).is_empty()
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.modulate = waiting_fade(awaiting)
		# Hidden only while hidden, and last: it has nothing to click, and nothing stands after it to move.
		button.visible = letter != "H" or state("H") == "on"
		if dots.has(letter):
			(dots[letter] as Label).visible = button.visible

## "on", "partial" (s, c, r), "off" or "" while unknown.
func state(letter: String) -> String:
	if modes == null:
		return ""
	match letter:
		"S":
			match modes.sneak_state():
				"on": return "on"
				"blocked": return "partial"
				"off": return "off"
			return ""
		"C":
			match modes.climb_state():
				"on": return "on"
				"off": return "off"
			return ""
		"R":
			if modes.flag("ride") == 1:
				return "on"
			if modes.flag("ridden") == 1:
				return "partial"
			return "" if modes.flag("ride") < 0 and modes.flag("ridden") < 0 else "off"
	match modes.flag(str(LETTERS[letter][0])):
		1: return "on"
		0: return "off"
	return ""

## [the cell's text, its colour, its hint].
func letter_look(letter: String) -> Array:
	var said: String = state(letter)
	var word: String = str(LETTERS[letter][2])
	var hint: String = str(LETTERS[letter][0])
	var shade: String = said
	if letter == "R":
		# The mount's moves as MUME words them, for the rider to watch: "ride · mount tired".
		var moves: String = modes.word("mount-moves") if modes != null else ""
		if not moves.is_empty():
			hint = KeyHints.worded(hint, "mount %s" % moves)
		# Off with no mount known: nothing to ride, so dimmer than a switch that is merely off.
		if said == "off" and not has_mount():
			shade = ""
	return [word, colour(self, shade), hint]

func now() -> float:
	return Time.get_ticks_msec() / 1000.0
