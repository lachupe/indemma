extends Node

# The character sheet (TODO 10.4): what MUME's `stat`, `score` and `info` said of the character,
# with the live figures, in a window of its own (character_sheet_window.gd). P, or Game > Character
# sheet, opens and closes it; while it is open Escape closes it, and the other letters stay off the
# world, as with the inventory (inventory.gd). P is a letter taken from play because the user
# chose it (2026-09-30); typed into the command line it is still only typed, since a field that
# takes a key keeps it from the hotkeys.
#
# Each opening asks MUME for the Info sheet once, quietly (FEAT.30): `info` through QuietRead, the
# reply kept out of the terminal where MMapper has the quiet command; until it comes the sheet shows
# what the last replies said, each part with a dot for how fresh that is. Refresh asks again, quietly;
# the practice row asks for the sessions left through KnownSkills.request(), the one sender of `prac`
# (quiet; FEAT.503); Change language is sent as typed. The sheet follows when MMapper's package arrives (CharSheet.changed). One dialog at a
# time: opening the sheet closes the inventory, and the inventory closes the sheet (the group
# DIALOGS). In the first-person view it leaves the pointer to the eyes: Escape frees it for the
# buttons first (TODO 9.11), and closes the sheet on the next press.
#
# It keeps CharSheet honest in between: a piece of gear worn, wielded, held or removed
# (MMapper.Char.Item) puts the fighting figures in doubt, a new mood (Char.Vitals) puts OB, DB and
# PB in doubt, and something picked up, dropped, given or received the burden; those parts' dots
# turn red until MUME states them again (CharSheet.mark_stale()).
#
# It joins the explorer as a feature (add_feature) and reads the explorer through the typed contexts:
# the character sheet, the vitals, the modes, the profile, the link, the HUD, the first-person view
# and the explorer's pickers.

const WindowScript = preload("res://src/runtime/hud/character_sheet_window.gd")

## MMapper.Char.Item actions that change what is worn, and the figures they put in doubt.
const GEAR_ACTIONS: PackedStringArray = ["wear", "wield", "hold", "remove"]
const GEAR_KEYS: PackedStringArray = ["ob", "db", "pb", "armour", "abilities", "affects", "effects"]
## Actions that change what is carried, which put the burden in doubt.
const CARRY_ACTIONS: PackedStringArray = ["get", "drop", "give", "receive"]
## The figures a new mood changes.
const MOOD_KEYS: PackedStringArray = ["ob", "db", "pb"]
## How often an open sheet is drawn again, for its dots to age, in seconds.
const REDRAW_S: float = 1.0
## The windows of which only one is open at a time: the sheet and the inventory (the user, 2026-10-16:
## "one dialog at a time", wanted, not yet a rule for every dialog).
const DIALOGS: StringName = &"one_dialog"
## The commands asked quietly, and how their Log line names each (FIX.213's "(auto: character sheet)").
const QUIET_SAID: Dictionary = {"info": "info"}

## What is read of the explorer, typed; set by its add_feature() through bind_contexts(), before
## _ready(). Null for a sheet standing on its own, which then shows nothing and sends nothing.
var ctx: Contexts = null
## The key table: the HUD's, or the defaults where there is no HUD (a test's bare explorer).
var bindings: InputBindings = InputBindings.as_shipped()
var window := WindowScript.new()
var sheet: CharSheet = null
var vitals: CharVitals = null
## What the buttons sent since the explorer started, for the tests.
var sent: Array[String] = []
var _mood: String = ""
var _since_redraw: float = 0.0

func _init() -> void:
	name = "CharacterSheet"
	add_to_group(DIALOGS)
	window.closed.connect(close)
	window.command_requested.connect(ask)
	set_process(false)

func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts

func _ready() -> void:
	if ctx == null:
		return
	sheet = ctx.session.char_sheet
	vitals = ctx.session.vitals
	if sheet != null:
		sheet.changed.connect(func(section: String) -> void:
			# A reply came: the "Sent" line and the buttons' pending look have done their work.
			if section in ["stat", "score", "burden"] and sheet.age(section) < 0.5:
				window.say("")
				window.answered()
			refresh_if_open())
	if vitals != null:
		_mood = vitals.mood()
		vitals.vitals_changed.connect(on_vitals)
		vitals.status_changed.connect(refresh_if_open)
	var skills: KnownSkills = ctx.session.skills
	if skills != null:
		# The practice table came, or MUME said the read is over: the practice row stops waiting.
		skills.changed.connect(func() -> void:
			if not skills.outstanding():
				for button: Button in window.buttons.get(WindowScript.PRACTICE, []):
					HudStyle.pending(button, false)
			refresh_if_open())
	var link: MumeLink = ctx.session.link
	if link != null:
		ctx.session.router().on(Protocol.MMAPPER_CHAR_ITEM, on_package)
	var hud: Hud = ctx.ui.hud
	if hud != null:
		bindings = hud.bindings
		# The first tab of the one sheet (P7, FEAT.25), beside the inventory's.
		hud.add_sheet_page("Character", window, open, 10)
		# Escape is Close dialog's, in the order of every dialog's opening (FIX.233): back(), as below.
		DialogStack.join(window, back)
		window.set_meta(DialogStack.KEEPS_LOOK, true)
		hud.menu.registry.add_check(&"character.sheet", "Character", "Character sheet", toggle, is_open, 10, "#window sheet")
	if "--character-sheet" in OS.get_cmdline_user_args():
		call_deferred("open")

# -- Opening and closing ------------------------------------------------------------------------------

func is_open() -> bool:
	return window.visible

func toggle() -> void:
	if is_open():
		close()
	else:
		open()

## Shows the sheet as it stands and asks MUME for the Info sheet once, quietly. Closes the other dialog
## of DIALOGS, and leaves the pointer where it is.
func open() -> void:
	if is_inside_tree():
		for other: Node in get_tree().get_nodes_in_group(DIALOGS):
			if other != self and other.has_method("is_open") and other.call("is_open"):
				other.call("close")
	window.visible = true
	refresh()
	_since_redraw = 0.0
	set_process(true)
	ask(WindowScript.REFRESH, false)

func close() -> void:
	window.visible = false
	set_process(false)

## Escape on the open sheet: frees the pointer when it is held for looking (MouseLook), else closes.
func back() -> void:
	var look: MouseLook = ctx.body.look if ctx != null else null
	if look != null and look.looking:
		look.set_looking(false)
	else:
		close()

func refresh() -> void:
	var profile: Dictionary = ctx.session.profile() if ctx != null else {}
	var modes: CharModes = ctx.session.char_modes if ctx != null else null
	var skills: KnownSkills = ctx.session.skills if ctx != null else null
	window.show_sheet(sheet, vitals, profile, modes, skills)

func refresh_if_open() -> void:
	if window.visible:
		refresh()

## The dots age while nothing arrives.
func _process(delta: float) -> void:
	_since_redraw += delta
	if _since_redraw >= REDRAW_S:
		_since_redraw = 0.0
		refresh()

# -- What makes the figures doubtful --------------------------------------------------------------

func on_package(_package: String, payload: Variant) -> void:
	if not payload is Dictionary or sheet == null:
		return
	var action: String = str((payload as Dictionary).get("action", ""))
	if action in GEAR_ACTIONS:
		sheet.mark_stale("", GEAR_KEYS)
	elif action in CARRY_ACTIONS:
		sheet.mark_stale("burden")

func on_vitals() -> void:
	var mood: String = vitals.mood()
	if not mood.is_empty() and not _mood.is_empty() and mood != _mood and sheet != null:
		sheet.mark_stale("", MOOD_KEYS)
	_mood = mood
	refresh_if_open()

# -- Speaking to MUME -----------------------------------------------------------------------------

## A button's command, or the opening's `info`: the reads of QUIET_SAID quietly (QuietRead), only while
## this client drives the session and no trade runs; anything else echoed like one typed. Says in the
## status line when it did not go. `by_player`: a button the player pressed for it; the opening's own `info` is the
## window's (it waits for the session's gate, FIX.714).
func ask(command: String, by_player: bool = true) -> void:
	if command == WindowScript.PRACTICE:
		ask_practice()
		return
	if not QUIET_SAID.has(command):
		sent.append(command)
		window.say("Sent `%s`; the sheet follows MUME's reply." % command)
		window.waiting(command)
		if ctx != null:
			ctx.commands.send_to_mume(command, true)
		return
	var reader: QuietRead = ctx.session.quiet if ctx != null else null
	var way: QuietRead.Way = QuietRead.Way.NONE
	if reader != null:
		way = reader.ask(command, Callable(), AutoCommands.SOURCE_CHARACTER_SHEET, QUIET_SAID[command], by_player)
	if way == QuietRead.Way.NONE:
		window.say("Not asked: MUME is not connected here, or this client does not drive the session.")
		return
	sent.append(command)
	window.waiting(command)
	if way == QuietRead.Way.HELD:
		window.say("`%s` is asked once the fight is over and the room is quiet." % QUIET_SAID[command])
		return
	window.say("Asked MUME for `%s`; the sheet follows its reply." % QUIET_SAID[command])

## The practice row's click: MUME's `prac`, quietly, through KnownSkills.request() (the one sender of it, which asks
## only while this client drives and none is outstanding); the row waits until the table or the read's end comes.
func ask_practice() -> void:
	var skills: KnownSkills = ctx.session.skills if ctx != null else null
	if skills == null or not skills.request():
		window.say("Not asked: MUME is not connected here, this client does not drive the session, or `prac` is out.")
		return
	sent.append(WindowScript.PRACTICE)
	window.waiting(WindowScript.PRACTICE)

# -- Keys -----------------------------------------------------------------------------------------------

## P opens and closes the sheet; while it is open Escape frees the pointer in the first-person view
## (when the eyes have it) or else closes the sheet, and the other letters stay off the world. I is
## let through, for the inventory beside it. The keypad is the explorer's, read before this.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or ctx == null:
		return
	if ctx.ui.pickers_open():
		return
	if ctx.ui.profile_open():
		return
	if bindings.is_bound_to(key, "#window sheet"):
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not is_open():
		return
	if bindings.is_bound_to(key, "#back"):
		back()
		get_viewport().set_input_as_handled()
		return
	if bindings.is_bound_to(key, "#window inventory"):
		return
	if DialogStack.swallows_letters(key):
		get_viewport().set_input_as_handled()
