class_name ActionButtons
extends HBoxContainer

# Small pills for skills (left of the fight line) or spells (right of it) (TODO 11.7 second
# pass, 8.11). The user, 2026-09-30: "On the left side of the fight bar place some skills buttons, on
# the right side place some spells buttons. This will be extended later."
#
# The list is the character's own (the user, 2026-10-02: "send and parse output of prac command for each char"):
#
#   - the player's choice for this character, where he made one (the slots' menu, below), kept in the profile;
#   - else, once the `prac` table has come (KnownSkills, MMapper.Char.Skills), up to PLACES of what the character
#     knows, by the preference order of data/ui/skills.json (`defaults`): passive skills never, a name that file
#     does not know never;
#   - before any table, with no choice saved: no buttons at all.
#
# What a name is -- skill or spell, its short word, whom it is aimed at, what it sends -- is data/ui/skills.json;
# a row of the table that file does not know is a spell where MUME gives it mana, else a skill, with a word made
# from its name (short_of()) and no target. A chosen name that is not in a table that came whole is shown dim and
# still takes the press: MUME answers. data/ui/dummy_skills.json, the placeholder list these buttons showed until
# 2026-10-02, is read by nothing in the game any more: read_dummy() is for the tests and the capture tools, which
# give it with load_entries(). A row no table was bound to (bind_skills()) shows whatever it is given that way.
#
# Each button is a short word in a pill as wide as the word, of the fight line's own look (Flee, Hit), so that
# the two read as one family: "Bash", "Kick", "Missile", "Armour". They were two-letter glyphs in circles ("Ba",
# "Ki"); the user, 2026-10-02: "I also do not like the Ba Ki Bla bubbles. Skills may be short, but expressive."
# No tooltip (play mode has none): the button's hint (KeyHints, shown while Alt is held) says its key, what a
# click sends now, MUME's word for how well it is known and the mana MUME's table gives (describe()); what the
# table does not say is left out. A click sends MUME's own command through the explorer's send_to_mume: a
# skill its word, a spell `cast '<name>'`, each followed by the target's word ("bash 2.orc", "cast
# 'magic missile' 2.orc") where the entry takes a target and there is one, else bare (MUME then uses
# the opponent, or asks). An entry that helps (`aim` ally: rescue, the cures) names the one picked only where it
# is a friend, and goes bare otherwise, so that a cure with an orc picked is cast on the character. Sending is as
# safe as typing it: MUME answers a skill or spell the character lacks with a refusal.
#
# The slots' menu. A right click on a button opens a menu upward from it: the usable skills (or spells) the
# character knows that stand in no place yet, in the table's order, each with MUME's word ("Kick · Fair"),
# "Empty this slot", and at its end "Refresh skills", the player's own way to have the table asked for again (one
# quiet `prac`, KnownSkills.request(); dim while one is still unanswered). A menu longer than the room over the
# band is as high as that room and scrolls. While the group has a free place and something to put there, a faint
# "+" stands at its outer end; a click on it opens the same menu and adds. Until 2026-10-02 a right click on a
# button did nothing. The choice is written to the profile at once, by character:
#
#     <profile folder>/profile.json
#     "slots": {"<Character>": {"skills": ["bash", "kick"], "spells": ["lightning bolt", "cure light"]}}
#
# With no profile open it lasts for the run. An emptied group stays empty (its "+" brings it back).
#
# Slots (TODO 8.7; FightKeys, src/runtime/hud/fight_keys.gd). Some of the buttons are slots, 1 to 4, each with a key
# of the key table ("slot.1" ...): the key does what the click does (use()), and the key is the button's hint
# (KeyHints, shown while Alt is held), from InputBindings.hint() of `#slot N`, so a rebinding shows; a cell also shows it small in its
# corner (8.11). The keys are Bindings (FEAT.365): `#bind F5=#slot 3`, the Keys and aliases window. Which entries are slots is given
# from outside (set_slots()); a row alone has none.
#
# A button that was used lights up for a moment. Where the action is a delayed one -- the player's own cast
# began right after it (FightKeys) -- the button carries the delayed action's progress (TODO 8.3, the "ring",
# which went round the circle) for as long as the action runs, as a thin line along the pill's bottom edge
# filling from the left: the same curve as the ring beside the character's name (CastRing.stepped(),
# .indeterminate()), a pale flash as it goes off, red and in pieces when it is interrupted.
#
# What the character can do now is the action model's to say (TODO 8.13 step 2, docs/current/session-and-protocol.md, "Action rules";
# bind_actions()), one answer for each button's own action: a skill by its name ("bash", "kick"), a spell as a
# cast, each about the figure it would be aimed at (ActionFacts.about()), with what the table says: `known` false
# for a name a whole table lacks, `mana_cost` for a spell. A button is dimmed while a checked rule
# blocks its action now (bashed, asleep, a delayed command running, "Bash whom?"), lighter while it would be
# useless or the rule is unchecked (stunned, dying), and it still takes the click. Asleep or resting, the first
# press sends nothing and the reason stands on the line over the band (ActionNotice), a second within a second
# sends anyway. Bashed, or behind a delayed command, the press is sent: MUME holds it and runs it when the state
# ends, and the line says so. A useless or unchecked rule only says why. A slot's key gets the same answer, since
# it calls use() too. The word lists this
# file had for it (cannot_act(): the helpless positions and poses) are gone; a row with no model asks nobody.
#
# The one wait that stays here is the slot's own (busy()): while a slot's delayed action is under way (FightKeys
# says, casting_slot) every button is dimmed and disabled, but for the one whose ring runs, which stays lit.
# tests/skill_slots_smoke.gd, tests/action_buttons_smoke.gd, tests/fight_keys_smoke.gd, tests/action_cutover_smoke.gd.
#
# One bar for any command (FEAT.60, the user, 2026-10-17). A cell holds a skill, a spell, or a COMMAND: a label and a
# command line (an alias, `#window map`, `rest`, anything the command line takes), kept in the same list as the
# names, as {"label": "Rest", "command": "rest"} (+ "icon", an AliasButtons.ICONS name). A command cell sends its line
# through the command runner (`run`: aliases, variables, `;`, as a Binding does) on a click, also out of the game for
# a client command, and is neither dimmed by the action model nor by a cast under way; it has the key of its slot when
# it has one (slots 1-12, F1-F12) and works by mouse alone where it has none. A third row, kind "extras" (the
# commands row, slots 13-24, no keys), takes what the twelve cannot hold. It stands only while it holds a cell: an
# empty one standing alone under the full twelve read as a thirteenth slot that did not fit (FIX.243, the user,
# 2026-10-17); it is started by `#slot 13` or a button moved from buttons.txt.
# The list is filled once: a character's first `prac` table fills the places from default_names() and the filled set
# is kept in the profile; after that only the player changes it (picker, `#slot`), and a later `prac` moves nothing.
# The Keys and aliases window's `#button` lines (buttons.txt; FEAT.46's alias row, which no longer stands) are moved
# into free cells once, label by label (ActionBar.migrate()), the labels done kept in the profile as "migrated".
# A command cell may ask for input (decision 6; the user, 2026-10-17: "it should be possible to set that alias or
# commands needs input or variable"): kept with "ask", the Prompted field's label ({"label": "Tell", "command":
# "tell $0", "ask": "tell:"}). Its click goes to the runner (`run_cell`), which fills the line's variables at the click,
# asks in the Prompted field for one that is unset, then for the input, and runs the line with it as $0, $1 ...

## An entry was used and its command went: the entry's name. FightKeys takes a cast that begins next as its.
signal used(entry_name: String)
## The list was replaced: the slots are to be given again.
signal entries_changed

## The placeholder list, for the tests and the capture tools only (read_dummy()).
const DUMMY_PATH: String = "res://data/ui/dummy_skills.json"
## What each of MUME's skills and spells is, and the order the defaults are taken in.
const TABLE_PATH: String = "res://data/ui/skills.json"
## The profile's field the choices are kept in, by character.
const SLOTS_FIELD: String = "slots"
## The kind of the third row, the commands row, and how many cells it has.
const EXTRAS: String = "extras"
const EXTRAS_PLACES: int = 12
## How many places a group has.
const PLACES: int = 4
## How dim a chosen entry is that a whole table does not have, and the "+" of a free place.
const MISSING_ALPHA: float = 0.45
const ADD_ALPHA: float = 0.6
const ADD_WORD: String = "+"
const EMPTY_WORDS: String = "Empty this slot"
const EMPTY_ID: int = 1000
const REFRESH_WORDS: String = "Refresh skills"
const REFRESH_ID: int = 1001
## How far from the window's top a long menu stays.
const MENU_MARGIN: float = 8.0
## What a right click on a slot does, as the hints say it.
const ADD_NOTE: String = "add a %s · right click a slot: change"
const CHANGE_NOTE: String = "right click: change"
## After a knowledge word a use has likely moved since the last `prac` table (MMapper.Char.Improved).
const IMPROVED_NOTE: String = ", improved since"
## How high the row is, as it was with the circles, so that the band does not grow; and how high a pill is in
## it: the fight line's own height, on whose bottom it stands like the line does, so that their words are level.
const HEIGHT: float = 26.0
const PILL_HEIGHT: float = 22.0
## The longest one-word name shown whole, and what a longer one is cut to (short_of()).
const WHOLE_LETTERS: int = 8
const CUT_LETTERS: int = 7
## How dim the buttons are while the player cannot act.
const DIM_ALPHA: float = 0.38
## How long a button stays lit after it was used.
const PRESS_SECONDS: float = 0.22

## What is drawn over a button: the light of a press and the line of its delayed action. Its key (hint) is drawn small
## in a cell's lower right corner (8.11, the user 2026-10-15: the slot's key shown on its cell), and is also the
## button's KeyHints hint.
class Face extends Control:
	const HINT_SIZE: int = HudStyle.TINY_SIZE
	const RING_WIDTH: float = 2.0
	## How far the line stays from the pill's ends, clear of its round corners.
	const INSET: float = 8.0
	var _light: StyleBoxFlat = HudStyle.soft_panel(HudStyle.fade(1.0), HudStyle.ROUND, 0.0, 0.0)
	var hint: String = ""
	## Whether the key is drawn in the corner: a cell's face, not a pill's.
	var corner: bool = false
	## How lit the button is from a press, 1 to 0.
	var lit: float = 0.0
	## The ring: "" for none, else holding, done, broken or fading; how full, and how far through its ending.
	var state: String = ""
	var progress: float = 0.0
	var finish: float = 0.0

	func _init() -> void:
		name = "Face"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		if lit > 0.0:
			_light.bg_color = Color(1.0, 0.96, 0.82, 0.3 * lit)
			draw_style_box(_light, Rect2(Vector2.ZERO, size))
		var from := Vector2(INSET, size.y - RING_WIDTH)
		var to := Vector2(maxf(size.x - INSET, INSET), size.y - RING_WIDTH)
		match state:
			"holding":
				draw_line(from, to, CastRing.TRACK, RING_WIDTH, true)
				draw_line(from, from.lerp(to, progress), CastRing.ARC, RING_WIDTH, true)
			"done":
				var flash: Color = CastRing.FLASH
				flash.a = 1.0 - finish * finish
				draw_line(from, to, flash, RING_WIDTH + finish * 2.5, true)
			"broken":
				var red: Color = CastRing.BROKEN
				red.a = 1.0 - finish
				for i: int in range(4):
					var start: Vector2 = from.lerp(to, (float(i) + 0.15) / 4.0) + Vector2(0.0, finish * 3.0 * (1.0 if i % 2 == 0 else -1.0))
					draw_line(start, start + Vector2((to.x - from.x) * 0.7 / 4.0, 0.0), red, RING_WIDTH, true)
			"fading":
				var faint: Color = CastRing.ARC
				faint.a *= 1.0 - finish
				draw_line(from, from.lerp(to, progress), faint, RING_WIDTH, true)
		# The slot's key, small and dim in the lower right corner, as the key table has it now (a rebinding shows).
		if corner and not hint.is_empty():
			var font: Font = get_theme_default_font()
			var width: float = font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE).x
			var at := Vector2(size.x - width - 3.0, size.y - 3.0)
			draw_string_outline(font, at, hint, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE, 3, Color(0.0, 0.0, 0.0, 0.6))
			draw_string(font, at, hint, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE, Color(HudStyle.ink(null, &"text_dim"), 0.85))

## "skills" or "spells".
var kind: String = "skills"
var entries: Array = []
var targets: TargetState
var send: Callable
## The character's fight, asked of the targets's vitals (the session's gate over them).
var gate: SessionGate
## Whether the block of cells stands out of the game too (HUD v1: the HUD sets it; the old rows did not).
var always_shown: bool = false:
	set(value):
		always_shown = value
		touched()
## Hidden by View › HUD panels (Hud.set_panels_shown()).
var held_back: bool = false:
	set(value):
		held_back = value
		touched()
## Entry name -> its button.
var buttons: Dictionary = {}
## Entry name -> what is drawn over its button.
var faces: Dictionary = {}
## Runs a command cell's line as a Binding does: Callable(command: String) (CommandRunner.run). Without it a command
## cell sends its line as it stands, in the game only.
var run: Callable = Callable()
## Runs a command cell's line with its input label ("" for none), where the runner gives it (FEAT.60 decision 6):
## Callable(command: String, ask: String). `run` is used where it is not given.
var run_cell: Callable = Callable()
## The player's aliases for the picker: Callable() -> Dictionary of name -> [body, layer] (CommandEngine.effective_aliases()).
var aliases_of: Callable = Callable()
## The key table, for the slots' hints; null for a row with no keys.
var bindings: InputBindings:
	set(value):
		bindings = value
		touched()
## Entry name -> its slot's number, for the entries that are slots (set_slots()).
var slots: Dictionary = {}
## Whether a slot's delayed action is under way, in this row or the other (FightKeys says).
var casting_slot: bool = false:
	set(value):
		casting_slot = value
		touched()
## Whether the row is dimmed now: a slot's cast is under way, or the model has no button's action available.
var dimmed: bool = false
## What the character can do now (bind_actions()); null for a row that asks nobody.
var model: ActionModel
## Entry name -> the model's answer for its action, as last asked; and what it was asked under.
var answers: Dictionary = {}
var _asked: String = ""
## The ring on one of the buttons: {"name", "state", "steps", "stepped", "age", "ending", "quiet"}; empty for none.
var ring: Dictionary = {}
## Entry name -> seconds its button stays lit.
var _lit: Dictionary = {}
## The character's table (bind_skills()); null for a row that shows what it is given.
var known: KnownSkills
## data/ui/skills.json: name -> what it is; and the steps the defaults of this kind are taken by.
var table: Dictionary = {}
var defaults: Array = []
## The profile the choice is kept in (open_profile()), the very dictionary its owner saves.
var store: ProfileStore = null
var profile: Dictionary = {}
## The choices kept while no profile is open, as the profile keeps them: character -> {kind -> names}.
var _unkept: Dictionary = {}
## Whose choice the row shows.
var _shown_for: String = ""
var inputs: HudInputs
## The "+" of a free place and the slots' menu, made once a table is bound.
var add: Button
var menu: PopupMenu
## The place the menu was opened on, and the names it offers, in its order.
var menu_place: int = -1
var menu_names: PackedStringArray = []

## HUD v1 (docs/specs/hud-v1.md §9, "Twelve skill slots"): `cells` draws each entry as a square icon cell
## (CELL_SIZE) with the generated library's picture (HudIcons, `icons`) and no word, and fills the row up to `places`
## with empty cells, a click on which opens the slots' menu to put an action there (the "+" is not shown). The
## skills' row and the spells' row stand side by side as one block of twelve (Hud), each with `places` 6. A right
## click on an occupied cell is the separate way to change it, so a combat click never opens a menu. The slot's key
## stands small in the cell's corner (8.11; until 2026-10-15 it was only the hint shown while Alt is held).
const CELL_SIZE: float = 42.0
const CELL_GAP: float = 6.0
var cells: bool = false
var places: int = PLACES
var icons: HudIcons
## The empty cells after the entries, in cells mode.
var empties: Array[Button] = []

## Puts the row in cells mode with `count` places, its pictures from `library`.
func use_cells(count: int, library: HudIcons) -> void:
	cells = true
	places = count
	icons = library
	add_theme_constant_override("separation", int(CELL_GAP))
	custom_minimum_size = Vector2(0.0, CELL_SIZE)
	load_entries(entries.duplicate())
	# The starters (see starter_names()) stand at once, before any character or table.
	rebuild()

## Back to the pills of a word each (the row before HUD v1), with PLACES places and the "+": what
## tests/skill_slots_smoke.gd checks the slots' menu, the defaults and the words with.
func use_pills() -> void:
	cells = false
	places = PLACES
	add_theme_constant_override("separation", 4)
	custom_minimum_size = Vector2(0.0, HEIGHT)
	load_entries(entries.duplicate())

## A cell's ground and edge, in the palette's tokens: dense charcoal with an aged-metal edge; an empty cell fainter.
func cell_style(button: Button, empty: bool) -> void:
	var ground := StyleBoxFlat.new()
	ground.bg_color = HudStyle.ink(button, &"surface_dense") if not empty else HudStyle.ink(button, &"surface_soft")
	ground.border_color = HudStyle.ink(button, &"outline") if not empty else Color(HudStyle.ink(button, &"outline"), 0.45)
	ground.set_border_width_all(1)
	ground.set_corner_radius_all(4)
	ground.set_content_margin_all(4.0)
	ground.anti_aliasing = true
	var hover: StyleBoxFlat = ground.duplicate()
	hover.border_color = HudStyle.ink(button, &"focus")
	var pressed: StyleBoxFlat = hover.duplicate()
	pressed.bg_color = HudStyle.ink(button, &"button_pressed")
	for pair: Array in [["normal", ground], ["disabled", ground], ["hover", hover], ["pressed", pressed], ["hover_pressed", pressed]]:
		button.add_theme_stylebox_override(pair[0], pair[1])
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

## Makes `button` a square cell for `entry`: its picture where the library has one, else its short word.
func make_cell(button: Button, entry: Dictionary) -> void:
	var picture: Texture2D = null
	if bool(entry.get("custom", false)):
		picture = AliasButtons.icon_texture(str(entry.get("icon", "")))
	elif icons != null:
		picture = icons.texture(str(entry.get("name", "")), "spell" if kind == "spells" else "skill")
	# A cell that asks for input reads "Tell…", as a Prompted binding's row does in the Keys window.
	button.text = "" if picture != null else short_of(entry) + ("…" if not str(entry.get("ask", "")).is_empty() else "")
	button.icon = picture
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	button.custom_minimum_size = Vector2(CELL_SIZE, CELL_SIZE)
	button.clip_text = true
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # a name wider than the cell wraps; the full name is the tooltip (FIX.348: "Bash dis" read "Bash d")
	button.tooltip_text = button.text if button.tooltip_text.is_empty() else button.tooltip_text
	cell_style(button, false)

## The empty cells, up to `places`: a click opens the slots' menu for that very cell (FIX.238: F6 must not drop into a free F5).
func place_empties() -> void:
	for empty: Button in empties:
		remove_child(empty)
		empty.queue_free()
	empties.clear()
	if not cells:
		return
	# The commands row shows one empty cell after its last, to add the next; the others show all they have.
	var until: int = mini(places, end_place() + 1) if kind == EXTRAS else places
	for index: int in range(until):
		if occupied(index):
			continue
		var empty := Button.new()
		empty.name = "Empty%d" % (index + 1)
		empty.set_meta(&"place", index)
		HudStyle.keep_keys_away(empty)
		empty.custom_minimum_size = Vector2(CELL_SIZE, CELL_SIZE)
		empty.size_flags_vertical = Control.SIZE_SHRINK_END
		empty.mouse_filter = Control.MOUSE_FILTER_STOP
		cell_style(empty, true)
		empty.pressed.connect(func() -> void: open_picker(index))
		KeyHints.set_hint(empty, ADD_NOTE % one())
		# Its slot's key in the corner, as an occupied cell's (8.11).
		var face := Face.new()
		face.corner = true
		empty.add_child(face)
		add_child(empty)
		empties.append(empty)

## The cell an entry stands in (FIX.238): its `place`, else its index in the row.
func place_of(entry: Dictionary) -> int:
	return int(entry.get("place", entries.find(entry)))

## Whether the cell `place` holds an entry.
func occupied(place: int) -> bool:
	return not entry_at(place).is_empty()

## The entry standing in the cell `place`, or an empty dictionary.
func entry_at(place: int) -> Dictionary:
	for entry: Dictionary in entries:
		if place_of(entry) == place:
			return entry
	return {}

## The first cell that holds nothing, or -1 for a full row.
func first_free() -> int:
	for place: int in range(places):
		if not occupied(place):
			return place
	return -1

## One past the last cell that holds an entry: 0 for an empty row.
func end_place() -> int:
	var end: int = 0
	for entry: Dictionary in entries:
		end = maxi(end, place_of(entry) + 1)
	return end

## The cells, occupied and empty, in their places' order.
func order_cells() -> void:
	if not cells:
		return
	var placed: Array = []
	for entry: Dictionary in entries:
		placed.append([place_of(entry), buttons[str(entry["name"])]])
	for empty: Button in empties:
		placed.append([int(empty.get_meta(&"place", 0)), empty])
	placed.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	var at: int = 0
	for pair: Array in placed:
		move_child(pair[1] as Node, at)
		at += 1

func repaint() -> void:
	if cells:
		for button: Button in buttons.values():
			cell_style(button, false)
		for empty: Button in empties:
			cell_style(empty, true)

func _init(which: String = "skills") -> void:
	HudStyle.on_theme(self, repaint)
	kind = which
	name = "Skills" if which == "skills" else "Commands" if which == EXTRAS else "Spells"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)
	custom_minimum_size = Vector2(0.0, HEIGHT)
	alignment = BoxContainer.ALIGNMENT_END if which == "skills" else BoxContainer.ALIGNMENT_BEGIN
	if which == EXTRAS:
		places = EXTRAS_PLACES
		first_slot = 1 + 2 * 6
	visible = false
	inputs = HudInputs.on(self, &"hud.action_buttons", update)
	inputs.follow_fight(func() -> Object: return targets)
	inputs.follow(func() -> Object: return model, ["changed"])
	inputs.follow(func() -> Object: return known, ["changed"])
	inputs.fact(playing)
	inputs.fact(character)
	inputs.fact(func() -> int: return model.revision if model != null else -1)
	inputs.fact(func() -> int: return bindings.laid if bindings != null else -1)
	load_table()

## Reads data/ui/skills.json: what each name is, and the steps the defaults of this kind are taken by. Read with
## or without a character's table: the effects strip asks the spells' row what a spell's command is (EffectsStrip).
func load_table() -> void:
	var read: Variant = JsonFile.read(TABLE_PATH)
	var data: Dictionary = read if read is Dictionary else {}
	table = data.get("entries", {}) if data.get("entries") is Dictionary else {}
	var steps: Variant = (data["defaults"] as Dictionary).get(kind) if data.get("defaults") is Dictionary else null
	defaults = steps if steps is Array else []
	starters = data.get("starters", {}) if data.get("starters") is Dictionary else {}

## HUD v1 round 3 (the user, 2026-10-10: "Load the user's basic skills for a mage or Ennor ... into the skills list"):
## in cells mode, with no choice saved and no `prac` table yet, the cells hold data/ui/skills.json's `starters`: the
## character's own list where it names him (Ennor, the user's mage: his powwow's spells, pow/ennor), else its
## `fallback` class's (a mage's). The table, once it comes, gives the defaults as before; a choice always wins.
var starters: Dictionary = {}

func starter_names() -> Array:
	var lists: Dictionary = starters.get("classes", {}) if starters.get("classes") is Dictionary else {}
	var people: Dictionary = starters.get("characters", {}) if starters.get("characters") is Dictionary else {}
	var who: String = character().to_lower()
	var own: Dictionary = people.get(who, {}) if people.get(who) is Dictionary else {}
	var of_class: String = str(own.get("class", starters.get("fallback", "")))
	var base: Dictionary = lists.get(of_class, {}) if lists.get(of_class) is Dictionary else {}
	var found: Variant = own.get(kind) if own.get(kind) is Array else base.get(kind)
	return (found as Array).slice(0, places) if found is Array else []

## The placeholder list for `which` from DUMMY_PATH, or [] if it cannot be read. For the tests and the capture
## tools, which give it with load_entries(); the game shows the character's own.
static func read_dummy(which: String) -> Array:
	var parsed: Variant = JsonFile.read(DUMMY_PATH)
	if parsed is Dictionary and (parsed as Dictionary).get(which) is Array:
		return (parsed as Dictionary)[which]
	return []

func load_entries(list: Array) -> void:
	# Taken out at once, not only freed at the frame's end: a second list given in the same frame must not stand
	# beside the first one's buttons, nor have its buttons renamed because the old names are still taken.
	for child: Node in get_children():
		if child == add or child == menu or child == picker:
			continue
		remove_child(child)
		child.queue_free()
	empties.clear()
	buttons.clear()
	faces.clear()
	slots = {}
	ring = {}
	_lit.clear()
	dimmed = false
	answers = {}
	_asked = ""
	entries = []
	for item: Variant in list:
		if not item is Dictionary or str((item as Dictionary).get("name", "")).is_empty():
			continue
		var entry: Dictionary = item
		entries.append(entry)
		var button := Button.new()
		# The fight line's own pill (TargetBar's Flee and Hit), as wide as its word; or, in cells mode, a square cell.
		HudStyle.soft_button(button, short_of(entry))
		button.name = str(entry["name"]).capitalize().replace(" ", "")
		button.custom_minimum_size = Vector2(0.0, PILL_HEIGHT)
		if cells:
			make_cell(button, entry)
		button.size_flags_vertical = Control.SIZE_SHRINK_END
		button.pressed.connect(func() -> void: use(entry))
		var place: int = place_of(entry)
		button.gui_input.connect(func(event: InputEvent) -> void: on_button_input(event, place))
		var face := Face.new()
		button.add_child(face)
		add_child(button)
		buttons[str(entry["name"])] = button
		faces[str(entry["name"])] = face
	place_add()
	place_empties()
	order_cells()
	touched()
	entries_changed.emit()

## The word on an entry's button: its `short` where the list gives one ("Missile" for magic missile), else made
## from its name: a one-word name whole up to WHOLE_LETTERS letters and cut to CUT_LETTERS past that, a name of
## several words by its first word, cut the same way. Capitalised, as a button's word is everywhere in the HUD.
static func short_of(entry: Dictionary) -> String:
	var given: String = str(entry.get("short", "")).strip_edges()
	if not given.is_empty():
		return given
	var words: PackedStringArray = str(entry.get("name", "")).strip_edges().split(" ", false)
	if words.is_empty():
		return ""
	var word: String = words[0]
	return (word if word.length() <= WHOLE_LETTERS else word.left(CUT_LETTERS)).capitalize()

func bind(source: TargetState, sender: Callable, session_gate: SessionGate) -> void:
	targets = source
	send = sender
	gate = session_gate
	if gate != null and not gate.vitals_source.is_valid():
		gate.vitals_source = func() -> CharVitals: return targets.vitals if targets != null else null

## The action model the buttons ask before they send, and are dimmed by (see the head of the file).
func bind_actions(source: ActionModel) -> void:
	if model != null and model.noticed.is_connected(on_noticed):
		model.noticed.disconnect(on_noticed)
	model = source
	if model != null:
		model.noticed.connect(on_noticed)
	_asked = ""

func touched() -> void:
	if inputs != null:
		inputs.touch()

func update() -> void:
	if known != null and character() != _shown_for:
		rebuild()
	var show: bool = not held_back and ((cells and always_shown) or (playing() and (cells or not entries.is_empty() or (add != null and add.visible))))
	if kind == EXTRAS:
		show = not held_back and cells and not entries.is_empty()
	if show != visible:
		visible = show
	refresh()

func animate_step(delta: float) -> bool:
	advance(delta)
	refresh()
	return not ring.is_empty() or not _lit.is_empty()

func light(entry_name: String) -> void:
	_lit[entry_name] = PRESS_SECONDS
	inputs.animate(animate_step)

func playing() -> bool:
	return gate != null and gate.playing()

# -- Slots ------------------------------------------------------------------------------------------

## Which entries are slots: entry name -> number. An entry not named is no slot.
func set_slots(numbers: Dictionary) -> void:
	slots = {}
	for key: Variant in numbers:
		if buttons.has(str(key)):
			slots[str(key)] = int(numbers[key])
	refresh()

## The number of the slot `entry_name` stands in on this row, or 0.
func slot_of(entry_name: String) -> int:
	var wanted: String = entry_name.to_lower()
	for entry: Dictionary in entries:
		if str(entry["name"]).to_lower() == wanted and not is_command(entry):
			return first_slot + place_of(entry)
	return 0

## The name of the entry in slot `number` of this row, or "".
func name_in_slot(number: int) -> String:
	for entry: Dictionary in entries:
		if first_slot + place_of(entry) == number:
			return str(entry["name"])
	return ""

## The entry in slot `number`, or an empty dictionary.
func entry_in_slot(number: int) -> Dictionary:
	for entry: Dictionary in entries:
		if int(slots.get(str(entry["name"]), 0)) == number:
			return entry
	return {}

## The key of an entry's button, its hint: its slot's first key, or "".
func hint_of(entry_name: String) -> String:
	var number: int = int(slots.get(entry_name, 0))
	return bindings.hint(FightKeys.slot_command(number)) if bindings != null and number > 0 else ""

# -- Whether the player can act ---------------------------------------------------------------------

## "busy" while a slot's delayed action is under way (the row's own wait), else "".
func busy() -> String:
	return "busy" if casting_slot else ""

## The action an entry is to the model: a skill its own name ("bash"), a spell its slot ("slot.armour", a cast).
func action_of(entry: Dictionary) -> StringName:
	if is_command(entry):
		return &""
	var entry_name: String = str(entry["name"])
	return StringName("slot." + entry_name) if is_spell(entry) else StringName(entry_name)

## The Room.Chars id of whoever the player fights: -1 for nobody, -2 where the fight's opponent is not found.
func opponent() -> int:
	if targets == null or gate == null or not gate.in_fight_self():
		return -1
	var id: int = targets.opponent_id()
	return id if id >= 0 else -2

## What an entry's action is about, for the model: the figure it would be aimed at (the one picked, else the
## opponent; nobody for an entry that takes no target), and which of the rules' actions it is.
func about(entry: Dictionary) -> Dictionary:
	var facts: Dictionary = {"kind": "none"}
	if targets != null and bool(entry.get("target", false)):
		var against: int = opponent()
		facts = ActionFacts.about(targets.chars, targets.group, targets.target_id(), against, targets.friends)
		# A spell that helps its target is no attack on a friend.
		if bool(entry.get("friendly", false)):
			facts["friend"] = false
			facts["anger"] = false
	facts["action"] = "cast" if is_spell(entry) else str(entry["name"])
	# What the character's table says: a name a whole table lacks is not learned; a spell costs its mana. That a
	# name IS in the table is left unsaid: the rules' "may fail" row would then answer before the rows after it.
	if lacking(entry):
		facts["known"] = false
	if kind == "spells" and known != null and entry.get("mana") is float:
		facts["mana_cost"] = entry["mana"]
	return facts

## Whether an entry is one a table that came whole does not have: chosen once, not known now.
func lacking(entry: Dictionary) -> bool:
	return known != null and not entry.is_empty() and not is_command(entry) and known.knows(str(entry["name"])) == ActionFacts.NO

## The model's answer for an entry's action now, or {} with no model.
func answer_of(entry_name: String) -> Dictionary:
	return answers.get(entry_name, {})

## Asks the model again where the facts, the pick or the opponent changed.
func ask() -> void:
	if model == null:
		if not answers.is_empty():
			answers = {}
		return
	var asked: String = "%d|%d|%d" % [model.revision, targets.target_id() if targets != null else -1, opponent()]
	if asked == _asked:
		return
	_asked = asked
	answers = {}
	for entry: Dictionary in entries:
		if is_command(entry):
			continue
		answers[str(entry["name"])] = model.state_of(action_of(entry), null, about(entry))

## A press the model stopped: the button of that action flashes.
func on_noticed(action: StringName, answer: Dictionary) -> void:
	if bool(answer.get("sent", false)):
		return
	for entry: Dictionary in entries:
		if not is_command(entry) and action_of(entry) == action:
			ActionNotice.flash(buttons[str(entry["name"])] as Button)

# -- The ring and the light of a press --------------------------------------------------------------

## A delayed action began from the button of `entry_name`: it carries the ring.
func start_ring(entry_name: String) -> void:
	if not buttons.has(entry_name):
		return
	ring = {"name": entry_name, "state": "holding", "steps": 0, "stepped": 0.0, "age": 0.0, "ending": 0.0, "quiet": 0.0}
	inputs.animate(animate_step)
	refresh()

## One step of MUME's spinner.
func step_ring() -> void:
	if not ring_holding():
		return
	if int(ring["steps"]) == 0:
		ring["stepped"] = CastRing.indeterminate(float(ring["age"]))
	ring["steps"] = int(ring["steps"]) + 1
	ring["stepped"] = maxf(float(ring["stepped"]), CastRing.stepped(int(ring["steps"])))
	ring["quiet"] = 0.0
	refresh()

## The action is over: `how` is done (the flash), broken (red, in pieces) or anything else to fade.
func end_ring(how: String) -> void:
	if not ring_holding():
		return
	ring["state"] = how if how in ["done", "broken"] else "fading"
	ring["ending"] = 0.0
	refresh()

func ring_holding() -> bool:
	return str(ring.get("state", "")) == "holding"

## "" for no ring on the button of `entry_name`, else holding, done, broken or fading.
func ring_state(entry_name: String) -> String:
	return str(ring.get("state", "")) if str(ring.get("name", "")) == entry_name else ""

## How full the ring is while its action runs.
func ring_progress() -> float:
	if ring.is_empty():
		return 0.0
	return float(ring["stepped"]) if int(ring["steps"]) > 0 else CastRing.indeterminate(float(ring["age"]))

## Seconds since the ring started or last stepped.
func ring_quiet() -> float:
	return float(ring.get("quiet", 0.0))

static func ending_seconds(state: String) -> float:
	match state:
		"done": return CastRing.FLASH_SECONDS
		"broken": return CastRing.SHATTER_SECONDS
	return CastRing.FADE_SECONDS

func advance(delta: float) -> void:
	for key: String in _lit.keys():
		_lit[key] = float(_lit[key]) - delta
		if float(_lit[key]) <= 0.0:
			_lit.erase(key)
	if ring.is_empty():
		return
	if ring_holding():
		ring["age"] = float(ring["age"]) + delta
		ring["quiet"] = float(ring["quiet"]) + delta
	else:
		ring["ending"] = float(ring["ending"]) + delta
		if float(ring["ending"]) >= ending_seconds(str(ring["state"])):
			ring = {}

## The buttons as they are now: their keys as hints, dimmed or not, lit, with the delayed action's line.
func refresh() -> void:
	ask()
	var held: bool = not busy().is_empty()
	dimmed = held or (not answers.is_empty() and answers.values().all(func(found: Dictionary) -> bool:
		return str(found["status"]) != ActionModel.AVAILABLE))
	for entry_name: String in buttons:
		var button: Button = buttons[entry_name]
		var face: Face = faces[entry_name]
		var state: String = ring_state(entry_name)
		# Disabled only by the row's own wait: a blocked button takes the click, the second one sends anyway. A command
		# cell is no slot's cast: it is not held (an alias that flees must work while a spell is cast).
		var command_cell: bool = is_command(entry_named(entry_name))
		var held_here: bool = held and not command_cell
		if button.disabled != held_here:
			button.disabled = held_here
		var alpha: float = 1.0
		if state.is_empty():
			alpha = DIM_ALPHA if held_here else ActionNotice.alpha_of(answer_of(entry_name))
			if not held_here and lacking(entry_named(entry_name)):
				alpha = minf(alpha, MISSING_ALPHA)
		if not is_equal_approx(button.modulate.a, alpha):
			button.modulate.a = alpha
		var hint: String = hint_of(entry_name)
		var lit: float = clampf(float(_lit.get(entry_name, 0.0)) / PRESS_SECONDS, 0.0, 1.0)
		var progress: float = ring_progress() if not state.is_empty() else 0.0
		var finish: float = 0.0
		if not state.is_empty() and state != "holding":
			finish = clampf(float(ring["ending"]) / ending_seconds(state), 0.0, 1.0)
		KeyHints.set_hint(button, describe(entry_named(entry_name)))
		face.corner = cells
		if face.hint != hint or face.lit != lit or face.state != state or face.progress != progress or face.finish != finish:
			face.hint = hint
			face.lit = lit
			face.state = state
			face.progress = progress
			face.finish = finish
			face.queue_redraw()
	# An empty cell dims with the row: as the dimmest of its occupied cells while the row is dimmed.
	var least: float = 1.0
	for button: Button in buttons.values():
		least = minf(least, button.modulate.a)
	for index: int in range(empties.size()):
		var empty: Button = empties[index]
		var face: Face = empty.get_node_or_null("Face") as Face
		var key: String = bindings.hint(FightKeys.slot_command(first_slot + int(empty.get_meta(&"place", entries.size() + index)))) if bindings != null else ""
		if face != null and face.hint != key:
			face.hint = key
			face.queue_redraw()
		var alpha: float = least if dimmed else 1.0
		if not is_equal_approx(empty.modulate.a, alpha):
			empty.modulate.a = alpha

## The entry of a name, or an empty dictionary.
func entry_named(entry_name: String) -> Dictionary:
	for entry: Dictionary in entries:
		if str(entry["name"]) == entry_name:
			return entry
	return {}

## An entry's hint, shown while Alt is held: its slot's first key, what a click sends now, how well it is known and
## what it costs -- "1 · bash 2.orc · Fair", "3 · cast 'lightning bolt' · Good · 11 mana" -- each part only where it
## is said. The knowledge is MUME's word from the character's table; a list given by hand may state a percentage (a
## teacher's) and moves. Where the group is full and has no "+" to say it, the outermost button says what a right click does.
func describe(entry: Dictionary) -> String:
	if entry.is_empty():
		return ""
	var parts: PackedStringArray = []
	var key: String = hint_of(str(entry["name"]))
	if not key.is_empty():
		parts.append(key)
	parts.append(command_for(entry, aim_of(entry)))
	if not str(entry.get("ask", "")).is_empty():
		parts.append("asks " + str(entry["ask"]))
	var how: Variant = entry.get("knowledge")
	if how is String and not (how as String).is_empty():
		parts.append(how)
	elif how is int or how is float:
		parts.append("%d%%" % int(how))
	if entry.get("mana") is int or entry.get("mana") is float:
		parts.append("%d mana" % int(entry["mana"]))
	if entry.get("moves") is int or entry.get("moves") is float:
		parts.append("%d moves" % int(entry["moves"]))
	if known != null and not add.visible and entry == entries[0 if kind == "skills" else entries.size() - 1]:
		parts.append(CHANGE_NOTE)
	return " · ".join(parts)

## The word of whoever an entry's command names now: the one picked, for an entry that takes a target; "" for one
## that takes none, with nobody picked, and for an entry that helps (`aim` ally) while the one picked is no friend.
func aim_of(entry: Dictionary) -> String:
	if targets == null or not bool(entry.get("target", false)):
		return ""
	if str(entry.get("aim", "")) == "ally" and not friend_picked():
		return ""
	return targets.target_word()

## Whether the one picked is of the player's own: a member of the group, a follower, or one the friends' rules name.
func friend_picked() -> bool:
	var facts: Dictionary = ActionFacts.about(targets.chars, targets.group, targets.target_id(), opponent(), targets.friends)
	return bool(facts.get("friend", false)) or str(facts.get("kind", "")) in ["ally", "follower", "self"]

## What a click sends: "bash 2.orc", "cast 'magic missile' 2.orc", "cast 'armour'".
func command_for(entry: Dictionary, aim: String) -> String:
	var verb: String = "cast '%s'" % str(entry["name"]) if is_spell(entry) else str(entry["name"])
	if not str(entry.get("command", "")).is_empty():
		verb = str(entry["command"])
	return verb if aim.is_empty() else "%s %s" % [verb, aim]

## Whether an entry is cast: what data/ui/skills.json says it is (a picker may put a spell in the skills' cells),
## else this row's kind.
func is_spell(entry: Dictionary) -> bool:
	if is_command(entry):
		return false
	var what: String = str((table.get(str(entry.get("name", "")), {}) as Dictionary).get("kind", ""))
	return what == "spell" if not what.is_empty() else kind == "spells"

## A click on an entry's button, or its slot's key: its command goes, once, unless no character is in the game, a
## slot's cast is under way, or the model stops the press (a checked block, the first time). The button lights up,
## and FightKeys hears of it for the ring.
func use(entry: Dictionary) -> void:
	if is_command(entry):
		use_command(entry)
		return
	if not send.is_valid() or not playing() or not busy().is_empty():
		return
	# A passive skill (data/ui/skills.json `usable` false: the weapon skills, parry, dodge ...) has no command: a press
	# says so on the reason line rather than sending a word MUME answers with "Huh?!" (round 4; the user put
	# "slashing weapons" in a cell).
	if not bool((table.get(str(entry.get("name", "")), {}) as Dictionary).get("usable", true)):
		var hud: Hud = hud_of()
		if hud != null:
			hud.notice().say("%s is passive: nothing to use" % str(entry["name"]).capitalize())
		if buttons.has(str(entry["name"])):
			ActionNotice.flash(buttons[str(entry["name"])])
		return
	# A slot that names the target sends nothing while the player's own pick is gone or the room has just changed
	# under the target (TargetState.aim_held(), which says why); a friend is the model's to stop.
	if targets != null and bool(entry.get("target", false)) and targets.aim_held():
		return
	if model != null and not model.press(action_of(entry), about(entry)):
		return
	var went: Variant = send.call(command_for(entry, aim_of(entry)))
	if went == null or bool(went):
		if known != null:
			known.note_used(str(entry["name"]))
		light(str(entry["name"]))
		used.emit(str(entry["name"]))
		refresh()

## Whether an entry is a command cell (a label and a command line), not a skill or a spell.
static func is_command(entry: Dictionary) -> bool:
	return bool(entry.get("custom", false))

## A click on a command cell, or its slot's key: its line goes through the command runner, as a Binding's does, and
## the cell lights up. No model, no knowledge word, no cast under way to wait for.
func use_command(entry: Dictionary) -> void:
	var line: String = str(entry.get("command", ""))
	if line.is_empty():
		return
	if run_cell.is_valid():
		run_cell.call(line, str(entry.get("ask", "")))
	elif run.is_valid():
		run.call(line)
	elif send.is_valid() and playing():
		send.call(line)
	else:
		return
	light(str(entry["name"]))
	refresh()

# -- The character's own list -----------------------------------------------------------------------

## The character's table: from now on the row shows the player's choice, else the defaults from the table, and
## offers the slots' menu.
func bind_skills(source: KnownSkills) -> void:
	if known != null and known.changed.is_connected(rebuild):
		known.changed.disconnect(rebuild)
	known = source
	if known == null:
		return
	known.changed.connect(rebuild)
	if add == null:
		add = Button.new()
		HudStyle.soft_button(add, ADD_WORD)
		add.name = "Add"
		add.custom_minimum_size = Vector2(0.0, PILL_HEIGHT)
		add.size_flags_vertical = Control.SIZE_SHRINK_END
		add.modulate.a = ADD_ALPHA
		add.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
		add.pressed.connect(func() -> void: open_menu(entries.size()))
		KeyHints.set_hint(add, ADD_NOTE % one())
		add_child(add)
		menu = PopupMenu.new()
		menu.name = "SlotMenu"
		menu.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		menu.id_pressed.connect(choose)
		add_child(menu)
	rebuild()

## The profile the choices are kept in, saved through `with`.
func open_profile(with: ProfileStore, chosen: Dictionary) -> void:
	store = with
	profile = chosen
	rebuild()

## "skill" or "spell": what the row holds one of.
func one() -> String:
	return "spell" if kind == "spells" else "skill"

## Whether the table fills this row: the skills' and the spells' do, the commands row never.
func filled_by_table() -> bool:
	return kind != EXTRAS

## The character played, as the profile names it; "" while MUME has not said.
func character() -> String:
	return ProfileStore.tidy_name(targets.vitals.character) if targets != null and targets.vitals != null else ""

## This character's record in the profile's "slots": {"skills": [...], "spells": [...], "extras": [...], "migrated": [...]}.
## `create` makes it (and the profile's field) where there is none; without it a missing record is {}.
func record(create: bool) -> Dictionary:
	var kept: bool = profile.has("slug")
	var all: Variant = profile.get(SLOTS_FIELD) if kept else _unkept
	if not all is Dictionary:
		if not create:
			return {}
		all = {}
		if kept:
			ProfileStore.put_field(profile, SLOTS_FIELD, all)
	var mine: Variant = (all as Dictionary).get(character())
	if not mine is Dictionary:
		if not create:
			return {}
		mine = {}
		(all as Dictionary)[character()] = mine
	return mine

## The player's choice for this character's group, or null where there is none: names of skills and spells, and
## {"label", "command"} for a command cell.
func choice() -> Variant:
	var names: Variant = record(false).get(kind)
	return names if names is Array else null

## Writes the profile now, where one is open.
func save_record() -> void:
	if profile.has("slug") and store != null:
		store.set_field_now(profile, SLOTS_FIELD, ProfileStore.get_field(profile, SLOTS_FIELD, {}))

## Keeps the items as this character's choice, writes the profile at once, and shows them.
func set_choice(names: Array) -> void:
	record(true)[kind] = trimmed(names.duplicate(true))
	save_record()
	rebuild()

## What else the character's record holds under `key` (the labels moved from buttons.txt, "migrated"), or `fallback`.
func extra(key: String, fallback: Variant = null) -> Variant:
	return record(false).get(key, fallback)

func set_extra(key: String, value: Variant) -> void:
	record(true)[key] = value
	save_record()

## Whether a name of the table is one of this row's kind: by data/ui/skills.json, else by what a teacher's table
## said, else a spell where MUME gives it mana.
func is_kind(skill: String) -> bool:
	var what: String = str((table.get(skill, {}) as Dictionary).get("kind", ""))
	if what.is_empty() and known != null and known.rows.has(skill):
		what = str((known.rows[skill] as Dictionary).get("kind", ""))
		if what.is_empty():
			what = "spell" if known.mana(skill) >= 0.0 else "skill"
	return what == one()

## The usable ones of this kind the character knows, in the table's order: what a place can hold. A name the data
## does not know counts as usable; a passive one never does.
func usable_known() -> PackedStringArray:
	var found: PackedStringArray = []
	if known == null:
		return found
	for skill: String in known.rows:
		if is_kind(skill) and bool((table.get(skill, {}) as Dictionary).get("usable", true)):
			found.append(skill)
	return found

## The names the places hold with no choice made (see `defaults` in data/ui/skills.json).
func default_names() -> Array:
	var can: PackedStringArray = usable_known()
	var found: Array = []
	var passed: Array = []
	for step: Variant in defaults:
		if not step is Dictionary:
			continue
		var take: int = int((step as Dictionary).get("take", places))
		for skill: Variant in (step as Dictionary).get("names", []):
			if not str(skill) in can or str(skill) in found:
				continue
			if take > 0 and found.size() < places:
				found.append(str(skill))
				take -= 1
			else:
				passed.append(str(skill))
	for skill: String in can:
		var info: Dictionary = table.get(skill, {})
		if not skill in passed and bool(info.get("usable", false)) and bool(info.get("fight", false)):
			passed.append(skill)
	for skill: String in passed:
		if found.size() < places and not skill in found:
			found.append(skill)
	return found

## The entry of a name: what data/ui/skills.json says it is, and what the character's table says of it.
func entry_of(skill: String) -> Dictionary:
	var info: Dictionary = table.get(skill, {})
	var aim: String = str(info.get("target", "none"))
	var entry: Dictionary = {"name": skill, "target": aim != "none", "aim": aim, "friendly": aim in ["ally", "any"]}
	for field: String in ["short", "command"]:
		if not str(info.get(field, "")).is_empty():
			entry[field] = str(info[field])
	if known != null and known.rows.has(skill):
		if not known.knowledge(skill).is_empty():
			# A word a use has likely moved since the table says so (MMapper.Char.Improved).
			entry["knowledge"] = known.knowledge(skill) + (IMPROVED_NOTE if known.improved_since(skill) else "")
		if known.mana(skill) >= 0.0:
			entry["mana"] = known.mana(skill)
	return entry

## The entry of a saved item: a name, or {"label", "command"[, "icon"][, "ask"]} for a command cell; {} for anything
## else.
func entry_of_item(item: Variant) -> Dictionary:
	if item is Dictionary:
		var label: String = str((item as Dictionary).get("label", "")).strip_edges()
		var command: String = str((item as Dictionary).get("command", "")).strip_edges()
		if command.is_empty():
			return {}
		if label.is_empty():
			label = command_label(command)
		var entry: Dictionary = {"name": label, "custom": true, "command": command, "short": label, "target": false, "aim": "none", "friendly": false}
		if not str((item as Dictionary).get("icon", "")).is_empty():
			entry["icon"] = str((item as Dictionary)["icon"])
		if not str((item as Dictionary).get("ask", "")).strip_edges().is_empty():
			entry["ask"] = str((item as Dictionary)["ask"]).strip_edges()
		return entry
	return entry_of(str(item)) if not str(item).is_empty() else {}

## What an entry is kept as: its name, or its label, command, icon and input label.
static func saved_of(entry: Dictionary) -> Variant:
	if not is_command(entry):
		return str(entry["name"])
	var item: Dictionary = {"label": str(entry["name"]), "command": str(entry["command"])}
	if not str(entry.get("icon", "")).is_empty():
		item["icon"] = str(entry["icon"])
	if not str(entry.get("ask", "")).is_empty():
		item["ask"] = str(entry["ask"])
	return item

## The cells as they are kept now, in order; an empty cell before the last held one is "" (FIX.238).
func saved_items() -> Array:
	var items: Array = []
	items.resize(end_place())
	items.fill("")
	for entry: Dictionary in entries:
		items[place_of(entry)] = saved_of(entry)
	return items

## `names` without the empty cells after its last held one.
static func trimmed(names: Array) -> Array:
	var kept: Array = names.duplicate()
	while not kept.is_empty() and kept[-1] is String and str(kept[-1]).is_empty():
		kept.pop_back()
	return kept

## A label for a command given without one: its first word, capitalised ("rest", "#window map" -> "Window").
static func command_label(command: String) -> String:
	var words: PackedStringArray = command.strip_edges().trim_prefix("#").split(" ", false)
	return "" if words.is_empty() else (words[0] if words[0].length() <= WHOLE_LETTERS else words[0].left(CUT_LETTERS)).capitalize()

## `label` as no other cell of the row has it (the cell at `place` may keep its own): "Rest", "Rest 2".
func unique_label(label: String, place: int) -> String:
	var taken: Array = []
	for entry: Dictionary in entries:
		if place_of(entry) != place:
			taken.append(str(entry["name"]))
	var found: String = label
	var number: int = 2
	while found in taken:
		found = "%s %d" % [label, number]
		number += 1
	return found

## Shows the character's list as it is now: the choice, else the defaults once a table came, else nothing. The
## buttons are left alone where the list is what they show already (a ring or a light on one is not lost).
func rebuild() -> void:
	if known == null and not cells:
		return
	_shown_for = character()
	var chosen: Variant = choice()
	var names: Array = []
	if chosen is Array:
		names = chosen
	elif known != null and known.known and filled_by_table():
		names = default_names()
		# Filled once (FEAT.60): the first table fills the places and the filled set is kept; a later `prac` moves
		# nothing. Not before the character is named, and not for the commands row, which no table fills.
		if not character().is_empty():
			set_choice(names)
			return
	elif cells:
		names = starter_names()
	var list: Array = []
	var cut: Array = names.slice(0, places)
	for index: int in range(cut.size()):
		var entry: Dictionary = entry_of_item(cut[index])
		if not entry.is_empty():
			# FIX.238: the cell it stands in; an empty item before it ("") is an empty cell, not taken up.
			entry["place"] = index if cells else list.size()
			list.append(entry)
	if JSON.stringify(list) != JSON.stringify(entries):
		load_entries(list)
	else:
		# The same buttons, of a table that may say something else of them: the model is asked again.
		_asked = ""
		place_add()

## The names a place may be given: the usable ones known that stand in no place.
func offered() -> PackedStringArray:
	var found: PackedStringArray = []
	for skill: String in usable_known():
		if not buttons.has(skill):
			found.append(skill)
	return found

## The "+" stands at the group's outer end while a table is known, a place is free and there is something to put
## in it.
func place_add() -> void:
	if add == null:
		return
	add.visible = not cells and known != null and known.known and entries.size() < places and not offered().is_empty()
	move_child(add, 0 if kind == "skills" else get_child_count() - 1)
	touched()

func on_button_input(event: InputEvent, place: int) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_RIGHT:
		if cells:
			open_picker(place)
		else:
			open_menu(place)

## The slots' menu, upward from the button of `place` (the "+" for the place after the last): what may stand
## there, each with MUME's word, "Empty this slot" for a place that holds something, and "Refresh skills".
func open_menu(place: int) -> void:
	if menu == null or known == null:
		return
	menu_place = place
	menu_names = offered()
	menu.clear()
	for index: int in range(menu_names.size()):
		var how: String = known.knowledge(menu_names[index])
		if not how.is_empty() and known.improved_since(menu_names[index]):
			how += IMPROVED_NOTE
		# The name as `prac` writes it: "Breath of briskness".
		var written: String = menu_names[index].left(1).to_upper() + menu_names[index].substr(1)
		menu.add_item(written if how.is_empty() else "%s · %s" % [written, how], index)
	if place < entries.size():
		if not menu_names.is_empty():
			menu.add_separator()
		menu.add_item(EMPTY_WORDS, EMPTY_ID)
	if menu.item_count > 0:
		menu.add_separator()
	menu.add_item(REFRESH_WORDS, REFRESH_ID)
	# One request at a time: while the last one waits for its table the entry is dim.
	menu.set_item_disabled(menu.get_item_index(REFRESH_ID), known.outstanding())
	if not is_inside_tree():
		return
	var over: Control = buttons[str(entries[place]["name"])] if place < entries.size() else (empties[0] if cells and not empties.is_empty() else add)
	# A menu embedded in the game's window (Godot's default) is placed and sized in the HUD's own coordinates; one
	# that is a window of its own, in the screen's pixels.
	var top: Vector2 = over.get_global_rect().position
	var scale: float = 1.0
	if not menu.is_embedded():
		scale = get_viewport().get_final_transform().get_scale().y
		top = get_viewport().get_final_transform() * top + Vector2(get_window().position)
	# No higher than the room over the button: a caster's menu is long, and scrolls past that.
	var room: float = maxf((over.get_global_rect().position.y - MENU_MARGIN - 4.0) * scale, 60.0)
	menu.max_size = Vector2i(16384, int(room))
	menu.reset_size()
	var height: float = minf(float(menu.get_contents_minimum_size().y), room)
	menu.popup(Rect2i(Vector2i(top - Vector2(0.0, height + 4.0 * scale)), Vector2i.ZERO))

## The menu's words, in its order, without its separator.
func menu_words() -> PackedStringArray:
	var found: PackedStringArray = []
	for index: int in range(menu.item_count if menu != null else 0):
		if not menu.is_item_separator(index):
			found.append(menu.get_item_text(index))
	return found

## A line of the menu was taken: the place holds that name now, or nothing, and the choice is kept; or the table
## is asked for again.
func choose(id: int) -> void:
	if id == REFRESH_ID:
		if known != null:
			known.request()
		return
	var names: Array = saved_items()
	if id == EMPTY_ID:
		if menu_place >= 0 and menu_place < names.size():
			names.remove_at(menu_place)
	elif id >= 0 and id < menu_names.size():
		if menu_place >= 0 and menu_place < names.size():
			names[menu_place] = menu_names[id]
		elif names.size() < places:
			names.append(menu_names[id])
	set_choice(names)

# -- The picker (HUD v1 round 3) ---------------------------------------------------------------------------------

## The picture picker (SkillPicker), made on the first asking, and the place it was opened for.
var picker: SkillPicker
var picker_place: int = -1
## The first slot number of this row's cells: 1 for the skills' six, 7 for the spells' (FightKeys).
var first_slot: int = 1

## Opens the picker for `place` (a right click on a cell, a click on an empty one): every skill and spell picture.
func open_picker(place: int) -> void:
	if not cells:
		open_menu(place)
		return
	if picker == null:
		picker = SkillPicker.new()
		picker.picked.connect(func(entry_name: String) -> void: put(picker_place, entry_name))
		picker.emptied.connect(func() -> void: put(picker_place, ""))
		picker.commanded.connect(func(label: String, command: String, ask: String) -> void: put_command(picker_place, label, command, "", ask))
		add_child(picker)
	picker_place = place
	# The character's own first: its `prac` table where it came, else its profile's guild (round 4).
	var own := PackedStringArray()
	if known != null and known.known:
		for skill: String in known.rows:
			own.append(skill)
	var passive := PackedStringArray()
	for skill: String in table:
		if not bool((table[skill] as Dictionary).get("usable", true)):
			passive.append(skill)
	picker.fill(icons, own, picker_guild(), passive)
	picker.list_aliases(aliases_of.call() if aliases_of.is_valid() else {})
	if is_inside_tree():
		picker.open_for(first_slot + place, occupied(place), get_viewport().get_visible_rect().size)

## Puts `entry_name` in the cell `place`, or empties it for "", and keeps the choice. In cells the place is that very
## cell, whatever cells before it are free (FIX.238); in pills a place past the last is the next. A name that stood in
## another place of the row moves (the two swap).
func put(place: int, entry_name: String) -> void:
	var names: Array = saved_items()
	if entry_name.is_empty():
		if place >= 0 and place < names.size():
			if cells:
				names[place] = ""
			else:
				names.remove_at(place)
		set_choice(names)
		return
	var was: int = -1
	for entry: Dictionary in entries:
		if str(entry["name"]) == entry_name and not is_command(entry):
			was = place_of(entry)
	var at: int = target_place(place, names)
	if at < 0:
		return
	if was >= 0:
		if was == at:
			return
		# Already in the row: the two places swap (an empty one takes it, leaving its old cell empty).
		while names.size() <= at:
			names.append("")
		var other: Variant = names[at]
		names[at] = names[was]
		names[was] = other
	else:
		while names.size() <= at:
			names.append("")
		names[at] = entry_name
	set_choice(names)

## Where a choice made for `place` goes in `names`: that cell in cells mode (FIX.238), else the place or the next after
## the last; -1 where the row is full.
func target_place(place: int, names: Array) -> int:
	if cells:
		return place if place >= 0 and place < places else -1
	if place >= 0 and place < names.size():
		return place
	return names.size() if names.size() < places else -1

## Puts a command cell in `place` (after the last one where `place` is past them): `label` (made from the command
## where empty) and a command line, with an icon of AliasButtons.ICONS where given. False where the row is full or
## the command empty. `ask`, where given, makes the cell ask for input in the Prompted field under that label (FEAT.60
## decision 6).
func put_command(place: int, label: String, command: String, icon: String = "", ask: String = "") -> bool:
	if command.strip_edges().is_empty():
		return false
	var names: Array = saved_items()
	var at: int = target_place(place, names)
	if at < 0 or at >= places:
		return false
	var item: Dictionary = {"label": unique_label(label.strip_edges() if not label.strip_edges().is_empty() else command_label(command), at),
		"command": command.strip_edges()}
	if not icon.is_empty():
		item["icon"] = icon
	if not ask.strip_edges().is_empty():
		item["ask"] = ask.strip_edges()
	while names.size() <= at:
		names.append("")
	names[at] = item
	set_choice(names)
	return true

## The HUD this row stands in, or null.
func hud_of() -> Hud:
	var at: Node = get_parent()
	while at != null and not at is Hud:
		at = at.get_parent()
	return at as Hud

## The guild the picker puts first with no `prac` table: what data/ui/skills.json's `starters` say of the character
## (Ennor is a mage, whatever his profile's class), else the profile's class.
func picker_guild() -> String:
	var people: Dictionary = starters.get("characters", {}) if starters.get("characters") is Dictionary else {}
	var own: Variant = people.get(character().to_lower())
	if own is Dictionary and (own as Dictionary).has("class"):
		return str((own as Dictionary)["class"])
	return str(SkillPicker.GUILD_OF_PROFILE.get(str(profile.get("class", "")).to_lower(), ""))
