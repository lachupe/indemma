class_name HoverCard
extends Control

# The small card that says what is known of a figure the pointer rests on in the 3D view (TODO 12.7, the user,
# 2026-10-01: "Show mobs' stats that we know, when pointed at the mob with the mouse. As a tooltip sort of.").
# With the item card of the inventory (ItemTooltip) it is the one kind of hover text play has.
#
# For a creature it shows the name as MUME wrote it; what it is doing now, from Room.Chars (fighting, lying
# down, what it holds, MUME's labels and flags); what players wrote down about it in data/mobs/mobs.json (level,
# kind, alignment, the attack, dodge and parry ratings, the damage types, flags such as `sanc` and `bash`, a
# warning, a note), left out in Discovery mode as the Mobs panel leaves it out; what examining it showed; where
# and since when this client has met it; and, small, whose words those are. For a player it shows the name, how
# MUME classes them and what the session knows: what they are doing and, for one of the group, the words of
# their pools. A field nobody knows is left out, never shown blank, so the card of a creature nobody wrote about
# is its name and when it was met.
#
# It is on the HUD's popup layer (Hud.add_overlay()), over the world and under every window, and takes no call
# from anyone. The
# card comes up once the pointer has rested REST_SECONDS on one figure, beside the pointer and inside the window,
# and is put away at once when the pointer leaves the figure, a mouse button goes down, the pointer is over a
# control of the interface, a window or a menu is open, the pointer is taken (looking out of the character's eyes
# with the crosshair), or the camera moves: the camera's place and lens are compared from frame to frame, which
# covers a turn, a pan, the wheel, the walk's following and the pace's zoom alike, and the card waits
# SETTLE_SECONDS after the last change. It never takes the pointer: every control in it ignores the mouse. While a
# figure is under the pointer the label naming the prop behind it (PropTooltip) is put away, so that there is one
# hover text at a time.
#
# The figures and the group are the explorer's (bind()); a card nobody bound finds them beside the Hud it stands
# in (adopt()). step() is the frame's work with the time given, so that a test drives it without waiting.

## How long the pointer rests on a figure before its card comes up, in seconds.
const REST_SECONDS: float = 0.35
## How long after the camera last moved a card may come up again.
const SETTLE_SECONDS: float = 0.25
## How far the pointer may drift and still be resting, in pixels.
const REST_SLACK: float = 1.5
const OFFSET := Vector2(16.0, 18.0)
const EDGE: float = 4.0
const WIDTH: float = 230.0
## The most of a note or a description a line shows.
const NOTE_LIMIT: int = 120
## A level longer than this is a sentence (a super mob's "Legend buffer and a legend mage"), shown as a note.
const LEVEL_LIMIT: int = 8
## What the wiki's two-letter ratings stand for (tools/import_mobs.py, RATINGS: the readings are the project's).
const RATINGS: Dictionary[String, String] = {
	"NO": "none", "AW": "awful", "VB": "very bad", "BA": "bad", "PO": "poor",
	"AV": "average", "FA": "fair", "GO": "good", "VG": "very good", "SP": "superb",
}
## How a player's `type` reads.
const PLAYER_WORDS: Dictionary[String, String] = {
	RoomChars.TYPE_ALLY: "Player, an ally", RoomChars.TYPE_ENEMY: "Player, an enemy", RoomChars.TYPE_NEUTRAL: "Player",
}
## How an imported source is named; the sources under one name ("wiki:charmies") go by the name before the colon.
const SOURCE_NAMES: Dictionary[String, String] = {"wiki": "MUME wiki", "mobs.yml": "mobs.yml", "mumedb": "MumeDB"}
## The same in a player's words, with the developer options off: no file names (FIX.454, decided by Fable 2026-11-12,
## user asleep).
const PLAYER_SOURCE_NAMES: Dictionary[String, String] = {"wiki": "MUME wiki", "mobs.yml": "a players' mob list", "mumedb": "MumeDB"}
## The fields of a written record that are notes: shown one to a line, cut short.
const NOTE_FIELDS: PackedStringArray = ["comments", "notes", "note"]
## The fields of a written record the card shows; a source is named when it gave one of them.
const SHOWN_FIELDS: PackedStringArray = ["level", "kind", "ob", "db", "pb", "alignment", "attacks", "defenses", "flags",
	"warning", "comments", "notes", "note", "loads"]
## How often the lines of a card that is up are made again, in seconds: what a figure is doing changes under it.
const REFRESH_SECONDS: float = 0.25

## The room's figures, whose pick and whose Room.Chars and mob database the card reads.
var occupants: RoomOccupants = null
## The player's group, for the pools of a member; null where there is none.
var group: GroupState = null
var takes := Callable()
var card := PanelContainer.new()
var column := VBoxContainer.new()
## The figure whose card is up (its Room.Chars id), or -1.
var shown_id: int = -1
## The figure the pointer is on, shown or not yet, and for how long it has rested there.
var _candidate: int = -1
var _rest: float = 0.0
var _settle: float = 0.0
var _last_pointer := Vector2(-1.0, -1.0)
## The camera, its place and its lens when the view last moved (view_moved()).
var _last_camera: Camera3D = null
var _last_place := Transform3D()
var _last_lens := Vector4.ZERO
var _refresh: float = 0.0
## What the card's lines were made from, to make them again only when it changes.
var _shown_from: int = 0
var _adopt_wait: float = 0.0
var _resting := RestingPick.new()
var _found: int = -1

func _init() -> void:
	name = "HoverCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	card.name = "Card"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 6.0, true))
	card.visible = false
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 1)
	card.add_child(column)
	add_child(card)

## Takes in the figures and the group. Without it the card looks for both beside the Hud (adopt()).
func bind(figures: RoomOccupants, party: GroupState = null) -> void:
	occupants = figures
	group = party

## Finds the figures and the group where the explorer keeps them: beside the Hud this card stands in.
func adopt() -> void:
	var hud: Hud = hud_of()
	if hud == null or hud.get_parent() == null:
		return
	for child: Node in hud.get_parent().get_children():
		if child is RoomOccupants:
			occupants = child
		elif child is GroupState:
			group = child

## The Hud the card stands in, or null for a card on its own.
func hud_of() -> Hud:
	var node: Node = get_parent()
	while node != null:
		if node is Hud:
			return node
		node = node.get_parent()
	return null

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.hover_card")
	process_frame_work(delta)
	FrameBudget.end(&"hud.hover_card")

func process_frame_work(delta: float) -> void:
	step(delta)

func _input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed:
		_resting.drop()
		put_away()

func step(delta: float) -> void:
	var viewport: Viewport = get_viewport() if is_inside_tree() else null
	var camera: Camera3D = viewport.get_camera_3d() if viewport != null and not viewport.disable_3d else null
	if occupants == null or not is_instance_valid(occupants):
		occupants = null
		_adopt_wait -= delta
		if _adopt_wait <= 0.0:
			_adopt_wait = 1.0
			adopt()
	if camera == null or occupants == null or not occupants.visible:
		_resting.drop()
		put_away()
		return
	if view_moved(camera):
		_settle = SETTLE_SECONDS
	else:
		_settle = maxf(_settle - delta, 0.0)
	var at: Vector2 = viewport.get_mouse_position()
	var moved: bool = at.distance_to(_last_pointer) > REST_SLACK
	if moved:
		_last_pointer = at
	var id: int = -1
	if _settle > 0.0:
		_resting.drop()
	else:
		id = figure_under(viewport, at, camera)
	if id < 0 or occupants.mob_of(id).is_empty():
		put_away()
		return
	if blocked(viewport, at):
		_resting.drop()
		put_away()
		return
	quiet_props()
	if id != _candidate:
		put_away()
		_candidate = id
		return
	if shown_id == id:
		_refresh -= delta
		if _refresh <= 0.0:
			_refresh = REFRESH_SECONDS
			fill(id)
		place(at, viewport.get_visible_rect())
		return
	_rest = 0.0 if moved else _rest + delta
	if _rest >= REST_SECONDS:
		shown_id = id
		_shown_from = 0
		_refresh = REFRESH_SECONDS
		fill(id)
		card.visible = true
		place(at, viewport.get_visible_rect())

func figure_under(viewport: Viewport, at: Vector2, camera: Camera3D) -> int:
	if not _resting.stands(at, viewport, occupants.anchor):
		_found = occupants.figure_at(at, camera)
		if _found >= 0 and takes.is_valid() and not takes.call(_found, at):
			_found = -1
		_resting.keep()
	return _found

## Whether the view moved since it last did: another camera, or the camera's place or lens (field of view, size,
## offsets) changed by more than rounding. What it is compared with is kept from the last move, not from the last
## frame, so that a slow drift adds up and is seen.
func view_moved(camera: Camera3D) -> bool:
	var place: Transform3D = camera.global_transform
	var lens := Vector4(camera.fov, camera.size, camera.h_offset, camera.v_offset)
	if camera == _last_camera and place.is_equal_approx(_last_place) and lens.is_equal_approx(_last_lens):
		return false
	_last_camera = camera
	_last_place = place
	_last_lens = lens
	return true

## Whether no card may be up with the pointer at `at`: the pointer is taken or off the window, a mouse button is
## down, an interface control is under it, or a window or a menu is open.
func blocked(viewport: Viewport, at: Vector2) -> bool:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.get_mouse_button_mask() != 0:
		return true
	if not viewport.get_visible_rect().has_point(at):
		return true
	if WorldPointer.covered(viewport):
		return true
	return window_open(viewport)

## Whether a window of the interface or a menu is open: one of the Hud's windows, which stand on the card's own
## layer (the inventory, the character sheet, a shop, the profile screen, the loading panel), or a drop-down of
## the menu, a context menu or a dialog, which are windows of the viewport's.
func window_open(viewport: Viewport) -> bool:
	for window: Window in viewport.get_embedded_subwindows():
		if window.visible:
			return true
	var layer: Node = get_parent()
	if layer is CanvasLayer:
		for child: Node in layer.get_children():
			var other := child as Control
			if other != null and other != self and other.visible:
				return true
	return false

## Puts away the label that names the prop under the pointer (PropTooltip, the map window's): with a figure under
## the pointer it is the figure that is pointed at, and one hover text is enough. The window is looked for each
## time, since a load replaces it; it has done its frame's pick by now, standing before the Hud in the tree.
func quiet_props() -> void:
	var hud: Hud = hud_of()
	if hud == null or hud.get_parent() == null:
		return
	for child: Node in hud.get_parent().get_children():
		var window := child as MapWindow
		if window != null and window.tooltip != null:
			window.tooltip.panel.visible = false

## Hides the card and forgets what the pointer was resting on.
func put_away() -> void:
	card.visible = false
	shown_id = -1
	_candidate = -1
	_rest = 0.0

## Puts the card beside the pointer: below and to the right, on the other side where that would leave the
## window, and inside the window in any case.
func place(at: Vector2, bounds: Rect2) -> void:
	card.reset_size()
	var extent: Vector2 = card.get_combined_minimum_size()
	var corner: Vector2 = at + OFFSET
	if corner.x + extent.x > bounds.end.x - EDGE:
		corner.x = at.x - OFFSET.x - extent.x
	if corner.y + extent.y > bounds.end.y - EDGE:
		corner.y = at.y - OFFSET.y - extent.y
	corner.x = clampf(corner.x, bounds.position.x + EDGE, maxf(bounds.position.x + EDGE, bounds.end.x - EDGE - extent.x))
	corner.y = clampf(corner.y, bounds.position.y + EDGE, maxf(bounds.position.y + EDGE, bounds.end.y - EDGE - extent.y))
	card.position = corner
	card.size = extent

## Writes the card's lines for the figure `id`, when what they are made from has changed.
func fill(id: int) -> void:
	var mob: Dictionary = occupants.mob_of(id)
	var chars: RoomChars = occupants.chars
	var player: bool = RoomChars.is_player(mob)
	var entry: Dictionary = {}
	if not player and occupants.database != null:
		entry = occupants.database.entry(MobDatabase.key_of(str(mob.get("name", ""))))
	var member: Dictionary = {}
	if group != null and chars != null:
		member = group.member_of(group.whose_figure(chars, id))
	var from: int = [mob, entry, member, written_shown()].hash()
	if from == _shown_from:
		return
	_shown_from = from
	var fighting: String = fighting_words(mob, chars)
	var lines: Array[Dictionary] = describe(mob, entry, member, fighting, written_shown(), developer_on(hud_of()))
	for child: Node in column.get_children():
		column.remove_child(child)
		child.queue_free()
	for line: Dictionary in lines:
		var label := HudStyle.label(str(line["text"]), int(line["size"]), line["colour"])
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# A short card is as narrow as its longest line; only a line longer than WIDTH wraps.
		var font: Font = label.get_theme_font("font")
		if font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(line["size"])).x > WIDTH:
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.custom_minimum_size.x = WIDTH
		column.add_child(label)

## What the card says, its lines one under the other; "" while it is put away.
func text() -> String:
	if not card.visible:
		return ""
	var lines: PackedStringArray = []
	for child: Node in column.get_children():
		if child is Label and not child.is_queued_for_deletion():
			lines.append((child as Label).text)
	return "\n".join(lines)

## Whether the developer options of `hud` are on: a source goes by its file name then (FIX.454).
static func developer_on(hud: Hud) -> bool:
	return hud != null and hud.menu != null and hud.menu.registry != null and hud.menu.registry.developer

## Whether what players wrote down is shown: not in Discovery mode, where the Mobs panel leaves it out too.
func written_shown() -> bool:
	var hud: Hud = hud_of()
	if hud == null:
		return true
	for panel: Control in hud.side:
		if panel is MobPanel:
			return not (panel as MobPanel).discovery_mode
	return true

## Whom a character fights, in words: "Fighting you", "Fighting a black wolf", or "" for nobody.
static func fighting_words(mob: Dictionary, chars: RoomChars) -> String:
	if RoomChars.fights_you(mob):
		return "Fighting you"
	if not RoomChars.in_combat(mob):
		return ""
	var target: Variant = mob.get("fighting")
	if target is String:
		return "Fighting " + (target as String)
	var other: Dictionary = chars.occupants.get(int(target), {}) if chars != null else {}
	var named: String = str(other.get("name", "")).strip_edges()
	return "Fighting" if named.is_empty() else "Fighting " + named

## The card's lines for a character, each {text, size, colour}: `mob` as Room.Chars has it, `entry` what
## MobDatabase.entry() knows (empty for a player), `member` the group's member it is (or empty), `fighting` whom
## it fights (fighting_words()), and `written` whether what players wrote down is shown.
static func describe(mob: Dictionary, entry: Dictionary, member: Dictionary, fighting: String = "",
		written: bool = true, developer: bool = false) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var player: bool = RoomChars.is_player(mob)
	var given: String = RoomChars.bare_name(mob) if player else str(mob.get("name", "")).strip_edges()
	add(lines, first_up(given), HudStyle.BODY_SIZE, &"title")
	if player:
		add(lines, str(PLAYER_WORDS.get(RoomChars.kind(mob), "Player")), HudStyle.TINY_SIZE, &"text_dim")
	# Now, as the session has it.
	var fights_you: bool = RoomChars.fights_you(mob)
	add(lines, fighting, HudStyle.SMALL_SIZE, &"danger" if fights_you else &"warning")
	var now: PackedStringArray = []
	var position: String = str(mob.get("position", "")).strip_edges().to_lower()
	if not position.is_empty() and position != "standing" and (position != "fighting" or fighting.is_empty()):
		now.append(position)
	if not RoomChars.weapon(mob).is_empty():
		now.append("holds " + RoomChars.weapon(mob))
	add(lines, first_up(", ".join(now)), HudStyle.SMALL_SIZE, &"text")
	add(lines, listed("Labels", merged(mob.get("labels"), entry.get("labels"))), HudStyle.SMALL_SIZE, &"text")
	add(lines, listed("Flags", merged(mob.get("flags"), entry.get("flags"))), HudStyle.SMALL_SIZE, &"text")
	if not member.is_empty():
		var pools: PackedStringArray = []
		for pool: String in GroupState.POOLS:
			var word: String = GroupState.pool_word(member, pool)
			if not word.is_empty():
				pools.append("%s %s" % [GroupState.POOLS[pool], word])
		var label: String = GroupState.label_word(member)
		add(lines, "In your group" + ("" if label.is_empty() else ", labelled \"%s\"" % label), HudStyle.SMALL_SIZE,
			&"text")
		add(lines, first_up(" · ".join(pools)), HudStyle.SMALL_SIZE, &"text")
	# What players wrote down.
	var sources: Dictionary = entry.get("sources", {}) if written and entry.get("sources") is Dictionary else {}
	var named: PackedStringArray = []
	if not sources.is_empty():
		var head: PackedStringArray = []
		var long_levels: PackedStringArray = []
		var levels: PackedStringArray = []
		for level: String in values_of(sources, "level"):
			if level.length() <= LEVEL_LIMIT:
				levels.append(level)
			else:
				long_levels.append(level)
		if not levels.is_empty():
			head.append("Level " + " / ".join(levels))
		head.append_array(values_of(sources, "kind"))
		add(lines, first_up(" · ".join(head)), HudStyle.SMALL_SIZE, &"text")
		var ratings: PackedStringArray = []
		for field: String in ["ob", "db", "pb"]:
			var given_ratings: PackedStringArray = values_of(sources, field)
			if not given_ratings.is_empty():
				ratings.append("%s %s" % [field.to_upper(), str(RATINGS.get(given_ratings[0], given_ratings[0]))])
		add(lines, " · ".join(ratings), HudStyle.SMALL_SIZE, &"text")
		add(lines, listed("Alignment", values_of(sources, "alignment"), " / "), HudStyle.SMALL_SIZE, &"text")
		add(lines, listed("Attacks", values_of(sources, "attacks"), " / "), HudStyle.TINY_SIZE, &"text_dim")
		add(lines, listed("Defences", values_of(sources, "defenses"), " / "), HudStyle.TINY_SIZE, &"text_dim")
		add(lines, listed("Known for", values_of(sources, "flags")), HudStyle.SMALL_SIZE, &"text")
		for warning: String in values_of(sources, "warning"):
			add(lines, clipped(warning), HudStyle.SMALL_SIZE, &"warning")
		for level: String in long_levels:
			add(lines, "Needs: " + clipped(level), HudStyle.TINY_SIZE, &"text")
		for field: String in NOTE_FIELDS:
			for note: String in values_of(sources, field):
				add(lines, clipped(first_up(note)), HudStyle.TINY_SIZE, &"text")
		for loads: String in values_of(sources, "loads"):
			add(lines, "Loads: " + clipped(loads), HudStyle.TINY_SIZE, &"text")
		# Only the sources that gave something shown here are named.
		for source: Variant in sources:
			var source_name: String = str(source).get_slice(":", 0)
			source_name = str((SOURCE_NAMES if developer else PLAYER_SOURCE_NAMES).get(source_name, source_name))
			if says_something(sources[source]) and not source_name in named:
				named.append(source_name)
	# What this client saw of it; before it has examined the creature, what a player's examine showed (MumeDB).
	var described: PackedStringArray = values_of(sources, "description")
	if entry.has("description"):
		add(lines, clipped(first_sentence(str(entry["description"]))), HudStyle.TINY_SIZE, &"text_dim")
	elif not described.is_empty():
		add(lines, clipped(first_sentence(described[0])), HudStyle.TINY_SIZE, &"text_dim")
	if bool(entry.get("met", false)) and entry.get("rooms") is Array:
		var rooms: int = (entry["rooms"] as Array).size()
		var met: String = "Met in %d room%s" % [rooms, "" if rooms == 1 else "s"]
		if entry.has("first_seen"):
			met += ", first on %s" % str(entry["first_seen"])
		add(lines, met, HudStyle.TINY_SIZE, &"text_dim")
	if not named.is_empty():
		add(lines, "Written down in " + ", ".join(named), HudStyle.TINY_SIZE, &"text_dim")
	return lines

static func add(lines: Array[Dictionary], text: String, size: int, colour: Variant) -> void:
	if not text.strip_edges().is_empty():
		lines.append({"text": text, "size": size, "colour": colour})

## "Flags: opponent, hidden", or "" for no values.
static func listed(title: String, values: PackedStringArray, between: String = ", ") -> String:
	return "" if values.is_empty() else "%s: %s" % [title, between.join(values)]

## The words of two lists, each once, in the order they come; either may be anything but a list.
static func merged(first: Variant, second: Variant) -> PackedStringArray:
	var found: PackedStringArray = []
	for values: Variant in [first, second]:
		if values is Array or values is PackedStringArray:
			for value: Variant in values:
				if not str(value).is_empty() and not str(value) in found:
					found.append(str(value))
	return found

## Every different value the written records give `field`, in the sources' order; a list's values one by one.
static func values_of(sources: Dictionary, field: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for source: Variant in sources:
		if not sources[source] is Array:
			continue
		for record: Variant in sources[source]:
			if not record is Dictionary or not (record as Dictionary).has(field):
				continue
			var value: Variant = (record as Dictionary)[field]
			var values: Array = value if value is Array else [value]
			for one: Variant in values:
				var said: String = str(one).strip_edges()
				if not said.is_empty() and said != "?" and not said in found:
					found.append(said)
	return found

## Whether a source's records hold a field the card shows (SHOWN_FIELDS).
static func says_something(records: Variant) -> bool:
	if not records is Array:
		return false
	for record: Variant in records:
		if record is Dictionary:
			for field: Variant in record:
				if str(field) in SHOWN_FIELDS:
					return true
	return false

static func first_up(text: String) -> String:
	return text if text.is_empty() else text.left(1).to_upper() + text.substr(1)

## A description's first sentence, on one line.
static func first_sentence(description: String) -> String:
	var flat: String = " ".join(description.strip_edges().split("\n", false)).strip_edges()
	var stop: int = flat.find(". ")
	return flat if stop < 0 else flat.left(stop + 1)

## A note cut at a word where it is longer than NOTE_LIMIT.
static func clipped(note: String) -> String:
	var flat: String = " ".join(note.strip_edges().split("\n", false))
	if flat.length() <= NOTE_LIMIT:
		return flat
	var cut: int = flat.rfind(" ", NOTE_LIMIT)
	return flat.left(cut if cut > NOTE_LIMIT / 2 else NOTE_LIMIT) + "…"
