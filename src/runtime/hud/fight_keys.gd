class_name FightKeys
extends Node

# The fight's cells (TODO 8.7, 8.11): which skill or spell stands in which slot, a bare `#slot N` pressing cell N
# (press_slot(); the shipped F1-F12 and 1-4 bind it, FEAT.365), and the ring on a slot whose cast is under way. The
# keys themselves are bindings (InputBindings, data/profiles/default/bindings.txt) that InputController runs; the
# guards a key had here stay as helpers it asks: nothing out of the game, under a window that shades the world
# (modal_open()), or for a key that would type a character while a line is being typed (line_busy()).
#
# Which entry stands in which slot (plan()): an entry of the lists saying `"slot": N` has that slot; the others
# are filled with the first two skills, the first two spells, then whatever is left, skills first. The lists are
# the character's own since 2026-10-02 (ActionButtons: the player's choice, else the defaults from the `prac`
# table), up to four of each, in the order the player put them; they state no `slot`, so the order decides, and a
# character with no spells has all four keys on its skills.
#
# The ring (TODO 8.3) on a slot: a slot that was used arms itself, and the player's own cast beginning within
# ARM_SECONDS (CombatFeed.own_cast `started`) is taken as that slot's. The ring steps, flashes and shatters with the
# same events as the one beside the character's name (CastRing), and ends as well when the fight says the cast is
# over (TargetState's release: the spell's hit line, Char.Vitals' waiting gone) or after its timeout.

const SLOTS: int = 12
## How many slots the plan before the twelve cells gave (positional off): the first two skills, the first two spells.
const LEGACY_SLOTS: int = 4
## How long after a slot was used a cast that begins is taken as that slot's.
const ARM_SECONDS: float = 3.0
var hud: Hud
## Whether the twelve cells are the slots one by one, in the block's order (HUD v1 round 3, F1-F12); off, the plan
## before them (four slots, skills and spells interleaved), which tests/fight_keys_smoke.gd keeps checking.
var positional: bool = true
var bindings: InputBindings
var target: TargetBar
var badges: ModeBadges
var rows: Array[ActionButtons] = []
var targets: TargetState
var gate: SessionGate
## The slot used last: which row, which entry, and when (seconds); empty once a cast took it.
var armed: Dictionary = {}
## The row whose slot carries the ring of the cast under way, or null.
var ring_row: ActionButtons
var _feed: CombatFeed
var _saw_casting: bool = false

func _init() -> void:
	name = "FightKeys"

## The command a key or a cell's corner names cell N by.
static func slot_command(number: int) -> String:
	return "#slot %d" % number

func bind(table: InputBindings, fight_line: TargetBar, mood_badges: ModeBadges, skills: ActionButtons, spells: ActionButtons,
		source: TargetState, session_gate: SessionGate) -> void:
	bindings = table
	target = fight_line
	badges = mood_badges
	targets = source
	gate = session_gate
	if target != null:
		target.bind_keys(bindings)
		target.moods = badges
	for row: ActionButtons in [skills, spells]:
		if row == null:
			continue
		row.bindings = bindings
		if not rows.has(row):
			rows.append(row)
			row.used.connect(func(entry_name: String) -> void: on_used(entry_name, row))
			row.entries_changed.connect(plan)
	plan()
	listen()

## The player's own casts, from the fight's feed, whenever the fight has one.
func listen() -> void:
	var feed: CombatFeed = targets.feed if targets != null else null
	if feed == _feed:
		return
	if _feed != null and is_instance_valid(_feed) and _feed.own_cast.is_connected(on_own_cast):
		_feed.own_cast.disconnect(on_own_cast)
		_feed.cast_refused.disconnect(on_cast_refused)
	_feed = feed
	if _feed != null:
		_feed.own_cast.connect(on_own_cast)
		_feed.cast_refused.connect(on_cast_refused)

# -- Which entry stands in which slot --------------------------------------------------------------

## Slot number -> [row, entry name], from the rows' lists (see the head of the file).
func slot_plan() -> Dictionary:
	# HUD v1's twelve cells: each cell is its own slot, in the block's order (ActionButtons.first_slot), so F1 is the
	# first cell whatever stands in it.
	if positional and not rows.is_empty() and rows.all(func(row: ActionButtons) -> bool: return row.cells):
		var placed: Dictionary = {}
		for row: ActionButtons in rows:
			for entry: Dictionary in row.entries:
				# The entry's own cell (FIX.238): an empty cell before it keeps its number.
				var number: int = row.first_slot + row.place_of(entry)
				if number >= 1 and number <= SLOTS:
					placed[number] = [row, str(entry["name"])]
		return placed
	var taken: Dictionary = {}
	var rest: Array = []
	var later: Array = []
	for row: ActionButtons in rows:
		var filled: int = 0
		for entry: Dictionary in row.entries:
			var wanted: int = int(CharVitals.number(entry.get("slot"), 0.0))
			if wanted >= 1 and wanted <= LEGACY_SLOTS and not taken.has(wanted):
				taken[wanted] = [row, str(entry["name"])]
			elif entry.has("slot"):
				continue
			elif filled < 2:
				filled += 1
				rest.append([row, str(entry["name"])])
			else:
				later.append([row, str(entry["name"])])
	rest.append_array(later)
	for number: int in range(1, LEGACY_SLOTS + 1):
		if not taken.has(number) and not rest.is_empty():
			taken[number] = rest.pop_front()
	return taken

## Tells each row which of its entries are slots.
func plan() -> void:
	var numbers: Dictionary = {}
	for row: ActionButtons in rows:
		numbers[row] = {}
	var all: Dictionary = slot_plan()
	for number: int in all:
		(numbers[all[number][0]] as Dictionary)[all[number][1]] = number
	for row: ActionButtons in rows:
		row.set_slots(numbers[row])

## The row and the entry in a slot: [row, entry], or [] for an empty slot.
func slot_entry(number: int) -> Array:
	for row: ActionButtons in rows:
		var entry: Dictionary = row.entry_in_slot(number)
		if not entry.is_empty():
			return [row, entry]
	return []

# -- Pressing a cell --------------------------------------------------------------------------------

## Cell `number` pressed, as its click does (`#slot N`); false for a number that is no slot. An empty cell does nothing.
func press_slot(number: int) -> bool:
	if number < 1 or number > SLOTS:
		return false
	var found: Array = slot_entry(number)
	if not found.is_empty():
		(found[0] as ActionButtons).use(found[1])
	return true

func playing() -> bool:
	return gate != null and gate.playing()

## Whether a window that shades the world is open (Hud.add_popup(..., true)): the keys are that window's.
func modal_open() -> bool:
	if hud == null or hud.popup_layer == null:
		return false
	for host: Node in hud.popup_layer.get_children():
		var control := host as Control
		if control != null and control.visible and control.mouse_filter == Control.MOUSE_FILTER_STOP \
				and String(control.name).ends_with("Host"):
			return true
	return false

## Whether a key, pressed in a text field, would be a character there: no Ctrl, Alt or Meta, and a key that prints.
static func types_a_character(key: InputEventKey) -> bool:
	if key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return false
	return key.unicode >= 32 or (key.keycode >= KEY_SPACE and key.keycode <= KEY_ASCIITILDE)

## Whether a line is being typed: a text field has the caret, or the command line holds text.
func line_busy() -> bool:
	var console: ConsolePanel = hud.console if hud != null else null
	if console != null and (console.is_typing() or not console.input.text.is_empty()):
		return true
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return focused is LineEdit or focused is TextEdit

# -- The ring on a slot -----------------------------------------------------------------------------

func on_used(entry_name: String, row: ActionButtons) -> void:
	armed = {"row": row, "name": entry_name, "at": now()}

func on_own_cast(phase: String, _spell: String, _event: Dictionary) -> void:
	match phase:
		"started":
			end_ring("fading")
			if armed.is_empty() or now() - float(armed["at"]) > ARM_SECONDS or not is_instance_valid(armed["row"]):
				armed = {}
				return
			ring_row = armed["row"]
			ring_row.start_ring(str(armed["name"]))
			armed = {}
			_saw_casting = false
			tell_rows()
		"step":
			if ring_row != null:
				ring_row.step_ring()
		"done", "broken":
			end_ring(phase)

func on_cast_refused(_reason: String, _event: Dictionary) -> void:
	armed = {}
	end_ring("fading")

func end_ring(how: String) -> void:
	if ring_row != null and is_instance_valid(ring_row):
		ring_row.end_ring(how)
	ring_row = null
	tell_rows()

## Every row knows whether a slot's cast is under way: the player is busy with it.
func tell_rows() -> void:
	for row: ActionButtons in rows:
		row.casting_slot = ring_row != null

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.fight_keys")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.fight_keys")

func process_frame_work(_delta: float) -> void:
	listen()
	if ring_row == null:
		return
	if not is_instance_valid(ring_row) or not ring_row.ring_holding():
		ring_row = null
		tell_rows()
		return
	if not playing():
		end_ring("fading")
		return
	# The fight ended the cast by another word than MMapper's `done`: the spell's hit line, or waiting gone.
	var actor: EntityView = targets.actor if targets != null else null
	if actor != null and is_instance_valid(actor):
		if actor.casting:
			_saw_casting = true
		elif _saw_casting:
			end_ring("done")
			return
	if ring_row.ring_quiet() > CastRing.CAST_TIMEOUT:
		end_ring("fading")

func now() -> float:
	return Time.get_ticks_msec() / 1000.0
