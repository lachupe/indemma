class_name ModeLetters
extends HBoxContainer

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

## The colour of a switch's `state` ("on", "partial", "off", "" while unknown) as `control` sees the palette now.
static func colour(control: Control, state: String) -> Color:
	return HudStyle.ink(control, STATE_TOKENS.get(state, &"unknown"))

var modes: CharModes
var send: Callable
var gate: SessionGate
## (words: String) -> void: one line on the line over the band (ActionNotice), said with the state MUME
## confirms for a click's toggle ("Climb on", "Swim off"). Empty while nobody says anything there.
var answer: Callable
## What the character can do now (bind_actions()); null for letters that ask nobody.
var model: ActionModel
var buttons: Dictionary = {}
var _unsaid: Dictionary[String, int] = {}
## Whether the character has ridden since it came into the game: there is a mount to take again.
var rode: bool = false
var _since: float = 0.0
var _looks: Dictionary = {}

func _init() -> void:
	name = "ModeLetters"
	HudStyle.on_theme(self, repaint)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	for letter: String in LETTERS:
		var button := Button.new()
		HudStyle.prompt_letter_cell(button, str(LETTERS[letter][2]))
		button.name = "Mode" + letter
		button.pressed.connect(func() -> void: press(letter))
		add_child(button)
		buttons[letter] = button
	fit()
	visible = false

func fit() -> void:
	for letter: String in LETTERS:
		HudStyle.prompt_letter_width(buttons[letter], PackedStringArray([str(LETTERS[letter][2])]))

func repaint() -> void:
	if not buttons.is_empty():
		fit()
		_looks.clear()
		refresh()

func bind(character_modes: CharModes, sender: Callable, session_gate: SessionGate, answered: Callable = Callable()) -> void:
	modes = character_modes
	send = sender
	gate = session_gate
	answer = answered
	refresh()

func bind_actions(source: ActionModel) -> void:
	model = source

## A click on `letter`: its command, sent once; the letter waits for MUME's answer.
func press(letter: String) -> void:
	var command: String = command_of(letter)
	if command.is_empty() or waiting(letter):
		return
	if not send.is_valid():
		return
	# The model's word first, as for a band button: a checked block holds the first click and says why.
	if model != null and not model.press(StringName(command)):
		ActionNotice.flash(buttons[letter])
		return
	if CommandButton.send(buttons[letter], send.bind(command)):
		_unsaid[letter] = serial(letter)
		refresh()

func serial(letter: String) -> int:
	return modes.serial(str(LETTERS[letter][0])) if modes != null else 0

func waiting(letter: String) -> bool:
	return CommandButton.awaits(buttons[letter])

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
	for letter: String in _unsaid.keys():
		var changed: bool = serial(letter) > _unsaid[letter]
		if changed or CommandButton.joined(buttons[letter]).press.failed():
			_unsaid.erase(letter)
		if changed:
			say_answer(str(LETTERS[letter][0]))
	# Leaving the game forgets the modes (CharModes.clear()), and the mount with them.
	if modes == null or not modes.known("ride"):
		rode = false
	elif modes.flag("ride") == 1:
		rode = true
	for letter: String in LETTERS:
		var look: Array = letter_look(letter)
		var button: Button = buttons[letter]
		var awaiting: bool = waiting(letter)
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
		button.modulate = HudStyle.fade(HudStyle.HELD_ALPHA if awaiting else 1.0)
		# Hidden only while hidden, and last: it has nothing to click, and nothing stands after it to move.
		button.visible = letter != "H" or state("H") == "on"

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
