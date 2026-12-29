class_name ExaminePopup
extends Control

# FEAT.33, the user's decision of 2026-10-15: "I'd prefer the examine of another person to end with showing a small
# popup, which does not block hotkeys etc. Popup should show the condition and equipment, maybe also the short desc.
# Only if I trigger it, not capture mode. Log may skip this."
#
# FEAT.58 step 1 (the user, 2026-10-17): it is now the details dialog. A left click on a figure (FEAT.797;
# ThingCard.select_figure() -> examine_dialog()) sends the examine and opens it at once, at a fixed spot
# beside the room info panel (Hud.dialog_region(), never over the panel), one dialog reused for the next figure. Left:
# name, the condition as a word and a small health bar, the description, the equipment (each row with the
# inventory's item hover card) and, under it, what a thief's peek at the figure showed (MMapper.Char.Inventory
# peek:true). Right: the figure's verbs (ThingCard.figure_verbs()), each button doing what the room menu's item did
# (ThingCard.take_figure()), without Examine itself. It has no timer and no click-away: it stays until its close
# button, Escape (DialogStack, FIX.233: over the thing card it goes first), the body leaving the room.
#
# FEAT.58 step 2: Consider is a button of the action column (never sent by itself): it sends `consider <figure>` and the
# verdict MMapper reads (MMapper.Char.Consider; the client reads no terminal text for it)
# stands under the health. Give opens the inventory window in give mode, titled "Give to <name>" (Inventory.enter_give());
# pressed again it leaves it. The left side also shows what is known of the creature from data/mobs/mobs.json, the
# hover card's lines (HoverCard.describe()).
#
# FEAT.58 decision 8 (the user, 2026-10-17: "Add a button to see as a doll"): the equipment list stays the default; the
# Doll button over it shows the figure as the inventory's equipment doll instead (EquipmentDoll, view only: FEAT.33's
# view-only doll), its body as the world draws the figure (RoomOccupants.appearance_for()), the worn items in their
# slots with the same item card on hover; what no slot of the doll takes stays listed under it. The button, then
# reading "List", goes back. A new figure opens on the list again.
#
# Decision 9: on a mount (the mob database's `mount`, MobDatabase.is_mount()) the column offers Lead and Ride after the
# keeper verbs (SubjectVerbs.mount(), through ThingCard.figure_verbs()).
#
# It takes no keys: nothing in it can hold the focus, so hotkeys and the command line work as before.

const ItemTooltip = preload("res://src/runtime/hud/item_tooltip.gd")

## How long an examine waits for its reply before it is forgotten; the capture gives a look up after 6 s.
const WAIT_MS: int = 8000
const WIDTH: float = 460.0
const INFO_WIDTH: float = 360.0
const MARGIN: float = 12.0
const ICON: float = 14.0
const SLOT_WIDTH: float = 112.0
## The resolver's kind for a look at a player, whom no store files (MobDatabase leaves players out).
const KIND: String = "examined-figure"
## MUME's condition words, worst last matched first where one contains another, with the fraction of health each stands for.
const CONDITIONS: Array[Array] = [["excellent", 1.0], ["nasty", 0.45], ["a few scratches", 0.85], ["small wounds", 0.7],
	["quite a few wounds", 0.55], ["pretty hurt", 0.3], ["awful condition", 0.15], ["bleeding", 0.05]]

var ctx: Contexts = null
var card := PanelContainer.new()
var column := VBoxContainer.new()
var title := Label.new()
var close_button := Button.new()
var condition_line := Label.new()
var gear := VBoxContainer.new()
## Holds the equipment, scrolled by the wheel where the list is taller than the world's part of the screen allows.
var scroll := ScrollContainer.new()
## What the card shows: {name, short, condition, owner, items}; empty while it is down.
var shown: Dictionary = {}
var keeper_box := VBoxContainer.new()
func fill_stats() -> void:
	for child: Node in stats_box.get_children():
		stats_box.remove_child(child)
		child.queue_free()
	var chars: RoomChars = ctx.session.room_chars if ctx != null else null
	var mob: Dictionary = chars.occupants.get(figure, {}) if chars != null else {}
	if mob.is_empty() or RoomChars.is_player(mob) or thing_card == null or thing_card.occupants == null or thing_card.occupants.database == null:
		stats_box.visible = false
		return
	var entry: Dictionary = thing_card.occupants.database.entry(MobDatabase.key_of(str(mob.get("name", ""))))
	if entry.is_empty():
		stats_box.visible = false
		return
	var written: bool = thing_card.written_shown()
	var sources: Dictionary = entry.get("sources", {}) if written and entry.get("sources") is Dictionary else {}
	var rated: Array[String] = []
	for field: String in ["ob", "db", "pb"]:
		if not HoverCard.values_of(sources, field).is_empty():
			rated.append(field)
	if not rated.is_empty():
		var tiles := HBoxContainer.new()
		tiles.name = "Ratings"
		tiles.add_theme_constant_override("separation", HudStyle.GAP)
		tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stats_box.add_child(tiles)
		for field: String in rated:
			var given: PackedStringArray = HoverCard.values_of(sources, field)
			var tile: Control = HudStyle.tile(field.to_upper(), str(HoverCard.RATINGS.get(given[0], given[0])))
			tile.name = "Tile%s" % field.to_upper()
			tile.custom_minimum_size.x = 76.0
			tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
			(tile.get_node(^"Figure") as Label).add_theme_font_size_override("font_size", HudStyle.BODY_SIZE)
			tiles.add_child(tile)
	var levels: PackedStringArray = []
	for level: String in HoverCard.values_of(sources, "level"):
		if level.length() <= HoverCard.LEVEL_LIMIT:
			levels.append(level)
	var doing: PackedStringArray = []
	var position: String = str(mob.get("position", "")).strip_edges().to_lower()
	if not position.is_empty() and position != "standing":
		doing.append(position)
	var listed: Array = shown.get("items", []) if shown.get("items") is Array else []
	if listed.is_empty() and not RoomChars.weapon(mob).is_empty():
		doing.append("holds " + RoomChars.weapon(mob))
	var rows: Array = []
	for pair: Array in [["Level", " / ".join(levels)], ["Kind", ", ".join(HoverCard.values_of(sources, "kind"))],
			["Alignment", " / ".join(HoverCard.values_of(sources, "alignment"))], ["Doing", ", ".join(doing)],
			["Labels", ", ".join(HoverCard.merged(mob.get("labels"), entry.get("labels")))],
			["Flags", ", ".join(HoverCard.merged(mob.get("flags"), entry.get("flags")))],
			["Known for", ", ".join(HoverCard.values_of(sources, "flags"))],
			["Attacks", " / ".join(HoverCard.values_of(sources, "attacks"))],
			["Defences", " / ".join(HoverCard.values_of(sources, "defenses"))]]:
		if not str(pair[1]).is_empty():
			rows.append([pair[0], HoverCard.first_up(str(pair[1]))])
	if not rows.is_empty():
		var grid: GridContainer = HudStyle.fact_rows(rows)
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cells: Array[Node] = grid.get_children()
		for index: int in range(cells.size()):
			var label := cells[index] as Label
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if index % 2 == 0:
				label.autowrap_mode = TextServer.AUTOWRAP_OFF
				label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			else:
				label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
				label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				label.custom_minimum_size.x = INFO_WIDTH - 110.0
		stats_box.add_child(grid)
	for warning: String in HoverCard.values_of(sources, "warning"):
		var label := HudStyle.text(HoverCard.clipped(warning), HudStyle.SMALL_SIZE, &"warning")
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(INFO_WIDTH - 20.0, 0.0)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stats_box.add_child(label)
	stats_box.visible = stats_box.get_child_count() > 0

## The inventory feature, which gives (Inventory.enter_give()), or null.
func inventory_feature() -> Node:
	if ctx == null:
		return null
	for feature: Node in ctx.ui.features:
		if feature.has_method("enter_give"):
			return feature
	return null

## The Consider button: `consider <figure>`, sent only by this press; MUME's verdict stands under the health.
func consider() -> bool:
	if thing_card == null or figure < 0 or ctx == null:
		return false
	var word: String = thing_card.chars().exact_for(figure)
	if word.is_empty():
		return false
	var command: String = "consider " + word
	if not ctx.commands.send_to_mume(command):
		return false
	_considering = {"id": figure, "command": command, "at": Time.get_ticks_msec()}
	consider_line.text = "Consider: …"
	consider_line.visible = true
	card.reset_size()
	place()
	return true

## The Give button: the inventory window in give mode for the figure; pressed again, out of it.
func give() -> bool:
	var inventory: Node = inventory_feature()
	if inventory == null or figure < 0:
		return false
	if int(inventory.call("give_active")) == figure:
		(inventory.get("window") as Object).call("leave_give")
		return true
	return bool(inventory.call("enter_give", figure))

## The figure's verbs on the right, one button each (ThingCard.figure_verbs() less Examine).
var actions := HFlowContainer.new()
## The marks (friend, foe, ...), in a row of their own under everything (FEAT.437: "common verbs by the subject, the rest
## in a foot").
var foot := HFlowContainer.new()
var info := VBoxContainer.new()
## The card's columns side by side; the info bar and the action column go under the left one where the region is narrow (stack()).
var body := HBoxContainer.new()
## Whether the action column stands under the left one now.
var stacked: bool = false
## Over the equipment: "<Owner> is using:" and the button switching the list and the doll (decision 8).
var gear_head := HBoxContainer.new()
var gear_title := Label.new()
var doll_button := Button.new()
## The figure as a doll, view only; made the first time it is asked for.
var doll: EquipmentDoll = null
## Whether the equipment is shown as the doll rather than the list.
var as_doll: bool = false
var health := ProgressBar.new()
var description_line := Label.new()
## What is known of the creature from the mob database (the hover card's lines), under its line.
var stats_box := VBoxContainer.new()
## The verdict of a Consider, under the health.
var consider_line := Label.new()
## The Consider waiting for MUME's verdict: {id, command, at}; empty when none.
var _considering: Dictionary = {}
## What a peek at the figure showed, under the equipment.
var peek_box := VBoxContainer.new()
## The thing card whose verbs the buttons take (ThingCard.take_figure()).
var thing_card: ThingCard = null
## Whether the examine that opened the dialog was allowed (the model's verdict then).
var examine_allowed: bool = true
## The Room.Chars id of the figure the dialog is about, or -1.
var figure: int = -1

## One equipment row: its hover card is the inventory's item card, built when the pointer rests on it.
class TipRow extends HBoxContainer:
	var tip: Callable

	func _make_custom_tooltip(_for_text: String) -> Object:
		return tip.call() if tip.is_valid() else null

var _latest: Dictionary = {}
var _mine: Array[Dictionary] = []
var _sending: String = ""
var _quiet_examines: int = 0
var _gear: Dictionary = {}
var _room: String = ""
var _capture: ExamineCapture = null
var _link: MumeLink = null
## What players wrote down of items (data/items/item_stats.json), read the first time a row's card is built.
var _stats: ItemStats = null

func _init() -> void:
	name = "ExaminePopup"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	card.name = "Card"
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 8.0, true))
	card.custom_minimum_size = Vector2(WIDTH, 0.0)
	HudStyle.keep_keys_away(card)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 3)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("separation", 10)
	card.add_child(body)
	body.add_child(column)
	info.name = "Info"
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.custom_minimum_size = Vector2(INFO_WIDTH, 0.0)
	info.add_theme_constant_override("separation", 6)
	body.add_child(info)
	keeper_box.name = "Keeper"
	keeper_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keeper_box.add_theme_constant_override("separation", 0)
	info.add_child(keeper_box)
	actions.name = "Actions"
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_theme_constant_override("h_separation", 4)
	actions.add_theme_constant_override("v_separation", 3)
	info.add_child(actions)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_size_override("font_size", HudStyle.TITLE_SIZE)
	HudStyle.tint(title, &"title")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(WIDTH - 48.0, 0.0)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title)
	close_button.name = "Close"
	# The one "×", a HIT x HIT target round a small glyph (FIX.452; a card keeps its TITLE head, decided by Fable 2026-11-12).
	HudStyle.close_button(close_button)
	HudStyle.keep_keys_away(close_button)
	close_button.pressed.connect(close)
	head.add_child(close_button)
	column.add_child(head)
	health.name = "Health"
	health.show_percentage = false
	health.min_value = 0.0
	health.max_value = 1.0
	health.custom_minimum_size = Vector2(WIDTH - 20.0, 6.0)
	health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health.add_theme_stylebox_override("background", HudStyle.panel(HudStyle.ink(null, &"surface_dense").darkened(0.3), 2.0, false))
	stats_box.name = "Stats"
	stats_box.add_theme_constant_override("separation", 0)
	consider_line.name = "Consider"
	for line: Control in [condition_line, health, consider_line, stats_box, description_line]:
		if line is Label:
			(line as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.custom_minimum_size = Vector2(WIDTH - 20.0 if line == condition_line else INFO_WIDTH - 20.0, 0.0)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		(column if line == condition_line or line == health else info).add_child(line)
	condition_line.add_theme_font_size_override("font_size", HudStyle.BODY_SIZE)
	HudStyle.tint(condition_line, &"text")
	description_line.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.tint(description_line, &"text_dim")
	consider_line.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.tint(consider_line, &"accent")
	consider_line.visible = false
	gear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear.add_theme_constant_override("separation", 0)
	gear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.name = "Gear"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	HudStyle.keep_keys_away(scroll)
	scroll.get_v_scroll_bar().focus_mode = Control.FOCUS_NONE
	scroll.get_h_scroll_bar().focus_mode = Control.FOCUS_NONE
	scroll.add_child(gear)
	gear_head.name = "GearHead"
	gear_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear_title.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.tint(gear_title, &"accent")
	gear_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gear_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear_head.add_child(gear_title)
	doll_button.name = "DollToggle"
	HudStyle.bare_button(doll_button, "Doll", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(doll_button)
	doll_button.pressed.connect(toggle_doll)
	gear_head.add_child(doll_button)
	gear_head.visible = false
	column.add_child(gear_head)
	column.add_child(scroll)
	peek_box.name = "Peek"
	peek_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	peek_box.add_theme_constant_override("separation", 0)
	column.add_child(peek_box)
	foot.name = "Foot"
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_theme_constant_override("h_separation", 4)
	foot.add_theme_constant_override("v_separation", 3)
	column.add_child(foot)
	add_child(card)

func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts

func _ready() -> void:
	if ctx == null:
		return
	if ctx.session.link != null:
		listen(ctx.session.link)
	if ctx.session.collector != null:
		watch(ctx.session.collector.capture)

## The link's packages: MMapper.Char.Equipment of others.
func listen(link: MumeLink) -> void:
	if _link == link:
		return
	if _link != null:
		ctx.session.router(_link).off(on_package)
	_link = link
	ctx.session.router(link).on_each([Protocol.MMAPPER_CHAR_CONSIDER,
		Protocol.MMAPPER_CHAR_INVENTORY, Protocol.MMAPPER_CHAR_EQUIPMENT], on_package)

## The one reply capture every look goes through: its resolver knows the player's examine of a player (no store
## resolves one), and its replies close the player's examines.
func watch(capture: ExamineCapture) -> void:
	if _capture == capture:
		return
	_capture = capture
	capture.add_resolver(resolve_look)
	capture.replied.connect(on_replied)
	capture.given_up.connect(on_given_up)

func send_typed_examine(command: String, id: int, send: Callable) -> bool:
	var asked: Dictionary = figure_request(id)
	_sending = command.strip_edges()
	var went: bool = bool(send.call(command))
	_sending = ""
	if went and not asked.is_empty():
		expire()
		asked["command"] = command.strip_edges()
		asked["at"] = Time.get_ticks_msec()
		_latest = asked
		_mine.append(asked)
	return went

func figure_request(id: int) -> Dictionary:
	var chars: RoomChars = ctx.session.room_chars if ctx != null else null
	var mob: Dictionary = chars.occupants.get(id, {}) if chars != null else {}
	if mob.is_empty():
		return {}
	return {"id": id, "name": display_name(mob), "room": ctx.body.room()}

func request_examine(command: String, id: int) -> bool:
	var asked: Dictionary = figure_request(id)
	if asked.is_empty() or ctx.session.quiet == null:
		return false
	var mob_db: MobDatabase = ctx.session.mob_db
	var target: Dictionary = mob_db.resolve_look(command) if mob_db != null else {}
	_quiet_examines += 1
	if ctx.session.quiet.ask_dialog(command, on_quiet_examine.bind(asked, target)) == QuietRead.Way.QUIET:
		_latest = asked
		return true
	_quiet_examines -= 1
	return false

func on_quiet_examine(reply: Dictionary, asked: Dictionary, target: Dictionary) -> void:
	_quiet_examines -= 1
	if str(reply.get("status", "")) != "done":
		if waiting() == 0:
			_gear = {}
		return
	var lines: Array = reply.get("lines", [])
	var text: String = "\n".join(PackedStringArray(lines))
	var gear_now: Dictionary = _gear
	_gear = {}
	if text.is_empty() or ctx == null or str(asked["room"]) != ctx.body.room():
		return
	if ctx.session.mob_db != null:
		ctx.session.mob_db.on_replied(target, str(reply.get("text", "")), text)
	show_reply(asked, text, gear_now)

## The figure of the room a typed line examines (`exa melrandir`, `examine 2.orc`), or -1: a look at an object, at
## the room or in a direction, and every other line, is not one.
func typed_figure(line: String) -> int:
	var words: PackedStringArray = line.strip_edges().to_lower().split(" ", false)
	if words.size() < 2 or not words[0] in ["exa", "exam", "exami", "examin", "examine"]:
		return -1
	var target: Dictionary = ExamineCapture.examine_target(line)
	var chars: RoomChars = ctx.session.room_chars if ctx != null else null
	if target.is_empty() or chars == null:
		return -1
	return chars.nth_answering(str(target["word"]), int(target["index"]))

func resolve_look(command: String) -> Dictionary:
	if _sending.is_empty() or command.strip_edges() != _sending:
		return {}
	return {"kind": KIND, "key": _sending, "word": str(ExamineCapture.examine_target(command).get("word", ""))}

func on_package(package: String, payload: Variant) -> void:
	if package == Protocol.MMAPPER_CHAR_CONSIDER and payload is Dictionary:
		on_consider(str((payload as Dictionary).get("text", "")), str((payload as Dictionary).get("verdict", "")))
		return
	if package == Protocol.MMAPPER_CHAR_INVENTORY and payload is Dictionary and bool((payload as Dictionary).get("peek", false)):
		on_peek(AnsiText.strip(str((payload as Dictionary).get("owner", ""))).strip_edges(), (payload as Dictionary).get("items", []))
		return
	if package != Protocol.MMAPPER_CHAR_EQUIPMENT or not payload is Dictionary or waiting() == 0:
		return
	var owner: String = AnsiText.strip(str((payload as Dictionary).get("owner", ""))).strip_edges()
	if owner.is_empty() or GroupState.names_you(owner):
		return
	var items: Array = (payload as Dictionary).get("items", []) if (payload as Dictionary).get("items") is Array else []
	_gear[owner.to_lower()] = items

## A peek at someone's inventory (the owner may be empty: the reply did not name them): shown under the equipment when
## the dialog is up and it is that figure's, or no owner is known.
func on_peek(owner: String, items: Variant) -> void:
	if not up() or not items is Array:
		return
	var mine: String = str(shown.get("owner", shown.get("name", ""))).to_lower()
	if not owner.is_empty() and not mine.is_empty() and owner.to_lower() != mine and owner.to_lower() != str(shown.get("name", "")).to_lower():
		return
	for child: Node in peek_box.get_children():
		peek_box.remove_child(child)
		child.queue_free()
	if (items as Array).is_empty():
		return
	peek_box.add_child(HudStyle.text("Peeked:", HudStyle.SMALL_SIZE, &"accent"))
	for raw: Variant in items:
		if raw is Dictionary:
			var words: String = str((raw as Dictionary).get("name", ""))
			if int((raw as Dictionary).get("count", 1)) > 1:
				words = "%dx %s" % [int((raw as Dictionary)["count"]), words]
			peek_box.add_child(peek_row(raw, words))
	place()

## One line of what a peek showed, with the item card on hover as the equipment's rows.
func peek_row(item: Dictionary, words: String) -> Control:
	var row := TipRow.new()
	row.name = "PeekItem"
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	HudStyle.game_info(row, str(item.get("name", "item")))
	row.tip = func() -> Control: return item_card(item)
	var label := HudStyle.text(words, HudStyle.SMALL_SIZE, &"text")
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	return row

## MUME's verdict on the Consider that waits, as MMapper read it: shown under the health when the dialog is
## still about that figure. A verdict nobody asked for is not shown.
func on_consider(text: String, _verdict: String) -> void:
	if _considering.is_empty() or Time.get_ticks_msec() - int(_considering["at"]) > WAIT_MS:
		_considering = {}
		return
	var asked: Dictionary = _considering
	_considering = {}
	if not up() or int(asked["id"]) != figure or text.strip_edges().is_empty():
		return
	consider_line.text = "Consider: " + text.strip_edges()
	consider_line.visible = true
	card.reset_size()
	place()

func on_replied(_target: Dictionary, command: String, text: String) -> void:
	expire()
	var at: int = mine_at(command)
	if at < 0:
		return
	var asked: Dictionary = _mine[at]
	_mine.remove_at(at)
	var gear_now: Dictionary = _gear
	_gear = {}
	show_reply(asked, text, gear_now)

func show_reply(asked: Dictionary, text: String, gear_now: Dictionary) -> void:
	if not is_same(asked, _latest):
		return
	_latest = {}
	if not ExamineCapture.reply_kind(text).is_empty():
		return
	if ctx != null and str(asked["room"]) != ctx.body.room():
		return
	var lines: PackedStringArray = []
	for line: String in text.split("\n"):
		lines.append(line.strip_edges())
	var owner: String = ""
	var head: int = lines.size()
	for index: int in range(lines.size()):
		if lines[index].ends_with(" is using:"):
			owner = lines[index].trim_suffix(" is using:").strip_edges()
			head = index
			break
	var condition: String = ""
	var condition_at: int = -1
	for index: int in range(head - 1, -1, -1):
		if not lines[index].is_empty():
			condition = lines[index]
			condition_at = index
			break
	var described: PackedStringArray = []
	for index: int in range(maxi(condition_at, 0)):
		if not lines[index].is_empty():
			described.append(lines[index])
	var items: Array = gear_now.get(owner.to_lower(), []) if not owner.is_empty() else []
	if items.is_empty() and not owner.is_empty() and gear_now.size() == 1:
		items = gear_now.values()[0]
	show_examined({"id": asked["id"], "name": asked["name"], "condition": condition,
		"description": " ".join(described), "owner": owner, "items": items}, true)

func on_given_up(_target: Dictionary, command: String, _why: String) -> void:
	var at: int = mine_at(command)
	if at >= 0:
		_mine.remove_at(at)
	if waiting() == 0:
		_gear = {}

func mine_at(command: String) -> int:
	for index: int in range(_mine.size()):
		if str(_mine[index]["command"]) == command.strip_edges():
			return index
	return -1

func expire() -> void:
	var now: int = Time.get_ticks_msec()
	while not _mine.is_empty() and now - int(_mine[0]["at"]) > WAIT_MS:
		_mine.pop_front()
	if waiting() == 0:
		_gear = {}

func waiting() -> int:
	return _mine.size() + _quiet_examines

func open_figure(id: int) -> void:
	var asked: Dictionary = figure_request(id)
	if asked.is_empty():
		return
	if int(_latest.get("id", -1)) != id:
		_latest = {}
	show_examined(asked)

## The dialog up with `what`: {id, name, condition, description, owner, items (MMapper.Char.Equipment's)}.
func show_examined(what: Dictionary, reply: bool = false) -> void:
	var again: bool = int(what.get("id", -1)) == figure and up()
	shown = what.duplicate(true)
	figure = int(what.get("id", -1))
	title.text = str(what.get("name", ""))
	if not again:
		if thing_card != null:
			thing_card.disarm()
		as_doll = false
		consider_line.visible = false
		consider_line.text = ""
		_considering = {}
	fill_stats()
	condition_line.text = str(what.get("condition", ""))
	condition_line.visible = not condition_line.text.is_empty()
	var fraction: float = condition_fraction(condition_line.text)
	health.visible = fraction >= 0.0
	health.value = maxf(fraction, 0.0)
	health.add_theme_stylebox_override("fill", HudStyle.panel(condition_colour(self, fraction), 2.0, false))
	description_line.text = str(what.get("description", ""))
	description_line.visible = not description_line.text.is_empty()
	if not again:
		for child: Node in peek_box.get_children():
			peek_box.remove_child(child)
			child.queue_free()
	fill_gear()
	build_actions()
	_room = ctx.body.room() if ctx != null else ""
	if not reply or not again:
		DialogStack.present(self)
	card.reset_size()
	place()

## The equipment as the list or as the doll (decision 8), from what the dialog shows. On the doll the list keeps only
## what no slot of the doll takes (EquipmentDoll.arrange()'s `other`), so nothing MUME listed is lost.
func fill_gear() -> void:
	for child: Node in gear.get_children():
		gear.remove_child(child)
		child.queue_free()
	var items: Array = shown.get("items", []) if shown.get("items") is Array else []
	var owner: String = str(shown.get("owner", ""))
	gear_head.visible = not items.is_empty()
	gear_title.text = "%s is using:" % owner if not owner.is_empty() else "Using:"
	doll_button.text = "List" if as_doll else "Doll"
	var listed: Array[int] = []
	if as_doll and not items.is_empty():
		var figure_doll: EquipmentDoll = make_doll()
		figure_doll.show_items(items)
		figure_doll.set_body(body_model())
		figure_doll.visible = true
		listed.assign(figure_doll.arrangement.get("other", []))
	else:
		if doll != null:
			doll.visible = false
		listed.assign(range(items.size()))
	for index: int in listed:
		if items[index] is Dictionary:
			gear.add_child(item_row(items[index]))

## The doll, made once: view only (no drag, no drop, no menu), its cards the inventory's item card.
func make_doll() -> EquipmentDoll:
	if doll == null:
		doll = EquipmentDoll.new(ctx.session.readers.classifier())
		doll.name = "Doll"
		doll.attach(null, true)
		doll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_child(doll)
		column.move_child(doll, scroll.get_index())
	doll.item_stats = item_stats()
	doll.item_database = ctx.session.collector.items if ctx != null and ctx.session.collector != null else null
	return doll

## The button over the equipment: the doll, or back to the list.
func toggle_doll() -> void:
	as_doll = not as_doll
	fill_gear()
	card.reset_size()
	place()

## The body the world draws the figure with (RoomOccupants.appearance_for()), for the doll; "" where none is known.
func body_model() -> String:
	var chars: RoomChars = ctx.session.room_chars if ctx != null else null
	var mob: Dictionary = chars.occupants.get(figure, {}) if chars != null else {}
	if mob.is_empty() or thing_card == null or thing_card.occupants == null:
		return ""
	return str(RoomOccupantsBodies.appearance_for(thing_card.occupants, mob).get("model", ""))

func build_actions() -> void:
	for holder: Container in [keeper_box, actions, foot]:
		for child: Node in holder.get_children():
			holder.remove_child(child)
			child.queue_free()
	if thing_card == null or figure < 0:
		return
	for line: Dictionary in thing_card.keeper_lines(figure):
		var said := HudStyle.label(str(line["text"]), int(line["size"]), line["colour"])
		said.mouse_filter = Control.MOUSE_FILTER_IGNORE
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		said.custom_minimum_size.x = INFO_WIDTH - 20.0
		keeper_box.add_child(said)
	keeper_box.visible = keeper_box.get_child_count() > 0
	var consider_added: bool = false
	var give_added: bool = false
	for verb: Dictionary in thing_card.figure_verbs(figure):
		if verb["id"] == &"examine":
			continue
		var own: bool = verb["kind"] == SubjectVerbs.MARK or str(verb["id"]) in ["ask", "tell", "say", "follow", "protect", "abandon", "group"]
		if own and not consider_added:
			consider_added = true
			actions.add_child(special_button("consider", "Consider", "asks MUME how the fight would go; the verdict stands under the health", consider))
		if (verb["kind"] == SubjectVerbs.MARK or str(verb["id"]) in ["say", "tell", "follow", "protect", "abandon", "group"]) and not give_added:
			give_added = true
			actions.add_child(special_button("give", "Give", "opens your inventory to give something to them", give))
		var button := Button.new()
		button.name = str(verb["id"])
		button.text = str(verb["text"])
		button.disabled = not bool(verb["enabled"])
		KeyHints.set_hint(button, str(verb.get("hint", "")))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(button)
		button.pressed.connect(take.bind(verb))
		(foot if verb["kind"] == SubjectVerbs.MARK else actions).add_child(button)
	if not consider_added:
		actions.add_child(special_button("consider", "Consider", "asks MUME how the fight would go; the verdict stands under the health", consider))
	if not give_added:
		actions.add_child(special_button("give", "Give", "opens your inventory to give something to them", give))

## A button of the column that is not one of the figure's verbs.
func special_button(id: String, text: String, hint: String, press: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.text = text
	button.disabled = not examine_allowed
	KeyHints.set_hint(button, hint)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(button)
	button.pressed.connect(func() -> void: press.call())
	return button

func marks_started() -> bool:
	return foot.get_child_count() > 0

## The action column beside the left one, or under it where the region is narrower than both (FEAT.437, "stack when
## narrow").
func stack(narrow: bool) -> void:
	if narrow == stacked and info.get_parent() != null:
		return
	stacked = narrow
	if info.get_parent() != null:
		info.get_parent().remove_child(info)
	if narrow:
		column.add_child(info)
		column.move_child(info, health.get_index() + 1)
		info.custom_minimum_size = Vector2.ZERO
	else:
		body.add_child(info)
		info.custom_minimum_size = Vector2(INFO_WIDTH, 0.0)

## A verb's button pressed: what the room menu's item did. The row of buttons is made again from the figure's state.
func take(verb: Dictionary) -> void:
	if thing_card == null or figure < 0:
		return
	thing_card.take_figure(figure, verb)
	if up():
		build_actions()
		place()

## How much of its health a creature's condition line leaves it, 0..1, by MUME's words; -1 for none known.
static func condition_fraction(text: String) -> float:
	var words: String = text.to_lower()
	for entry: Array in CONDITIONS:
		if words.contains(str(entry[0])):
			return float(entry[1])
	return -1.0

## The bar's colour: the palette's three steps, `good` when well, `partial`, then `danger` (FIX.453), as `control`
## sees the palette.
static func condition_colour(control: Control, fraction: float) -> Color:
	return HudStyle.ink(control, &"good" if fraction >= 0.67 else &"partial" if fraction >= 0.34 else &"danger")

## One line of the equipment: the slot as MUME wrote it, the item's art where there is some, its name, its condition.
func item_row(item: Dictionary) -> Control:
	var row := TipRow.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	HudStyle.game_info(row, str(item.get("name", "item")))
	row.tip = func() -> Control: return item_card(item)
	row.add_theme_constant_override("separation", 4)
	var slot := HudStyle.text(str(item.get("label", item.get("slot", ""))), HudStyle.SMALL_SIZE, &"text_dim")
	slot.custom_minimum_size = Vector2(SLOT_WIDTH, 0.0)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(slot)
	var picture := TextureRect.new()
	picture.custom_minimum_size = Vector2(ICON, ICON)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.texture = art(str(item.get("name", "")))
	row.add_child(picture)
	var words: String = str(item.get("name", ""))
	if item.get("condition") != null and not str(item.get("condition")).is_empty():
		words += " (%s)" % str(item["condition"])
	var named := HudStyle.text(words, HudStyle.SMALL_SIZE, &"text")
	named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	named.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	named.custom_minimum_size = Vector2(WIDTH - SLOT_WIDTH - ICON - 36.0, 0.0)
	named.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(named)
	return row

## The inventory's hover card for an item the figure uses or a peek showed: the one item card (ItemTooltip.for_item(),
## FIX.234), with what players wrote down of it and what examining it showed.
func item_card(item: Dictionary) -> Control:
	var database: ItemDatabase = null
	if ctx != null and ctx.session.collector != null:
		database = ctx.session.collector.items
	return ItemTooltip.for_item(item, ctx.session.readers.classifier(), item_stats(), database)

## What players wrote down of items, read once.
func item_stats() -> ItemStats:
	if _stats == null:
		_stats = ctx.session.readers.stats() if ctx != null and ctx.session.readers != null else ItemStats.loaded()
	return _stats

## The item's picture, as the inventory's cards find it (ItemClassifier.item_texture()), or null.
func art(item_name: String) -> Texture2D:
	return ctx.session.readers.classifier().item_texture(item_name)

## The dialog at the fixed spot beside the room info panel, never over the panel. FIX.236 (the user, 2026-10-17: "only
## like 2-3 lines of equipment fit into the dialog. It can be considerably more"): its height is the full dialog region's
## (Hud.full_dialog_region(), FEAT.57's: from under the menu down to the lower panels), not the character sheet's
## smaller one, so a fully dressed figure's twenty-odd rows show without scrolling on a normal window; the equipment
## list scrolls only where even that is too short.
func place() -> void:
	var board: Hud = ctx.ui.hud if ctx != null else null
	var bounds: Rect2 = Rect2(Vector2.ZERO, Vector2(1280, 800))
	if is_inside_tree():
		bounds = get_viewport().get_visible_rect()
	if board != null:
		var region: Rect2 = board.full_dialog_region()
		if not region.has_area():
			region = board.dialog_region(Vector2(WIDTH + INFO_WIDTH + 40.0, 0.0))
		if region.has_area():
			bounds = region
	stack(bounds.size.x < WIDTH + INFO_WIDTH + 30.0 + 2.0 * MARGIN)
	scroll.custom_minimum_size = Vector2.ZERO
	var on_doll: bool = doll != null and doll.visible
	if on_doll:
		doll.custom_minimum_size = Vector2(WIDTH - 20.0, 0.0)
	# What the left column holds besides the list, and the card's own frame round the taller of its two columns: the
	# action column beside the list does not take the list's room.
	var column_rest: float = column.get_combined_minimum_size().y
	var frame: float = card.get_combined_minimum_size().y - maxf(column_rest, info.get_combined_minimum_size().y if not stacked else 0.0)
	var room_left: float = maxf(80.0, bounds.size.y - 2.0 * MARGIN - frame - column_rest)
	if on_doll:
		# The doll as tall as its shape at the column's width, or what the region leaves after a few rows of what it
		# does not take; the rest of the room to those rows.
		var rows: float = minf(gear.get_combined_minimum_size().y, 80.0) if gear.get_child_count() > 0 else 0.0
		var tall: float = (WIDTH - 20.0) * EquipmentDoll.DESIGN.y / EquipmentDoll.DESIGN.x
		var doll_tall: float = clampf(room_left - rows, minf(240.0, tall), tall)
		doll.custom_minimum_size = Vector2(WIDTH - 20.0, doll_tall)
		room_left = maxf(40.0, room_left - doll_tall)
	scroll.custom_minimum_size = Vector2(0.0, minf(gear.get_combined_minimum_size().y, room_left))
	scroll.visible = gear.get_child_count() > 0
	var wanted: Vector2 = card.get_combined_minimum_size()
	card.size = wanted
	card.position = Vector2(bounds.position.x + MARGIN, maxf(MARGIN, bounds.position.y + MARGIN))

func up() -> bool:
	return visible and not shown.is_empty()

func forget() -> void:
	close()
	_mine.clear()
	_gear = {}

func close() -> void:
	_latest = {}
	_considering = {}
	shown = {}
	figure = -1
	visible = false
	if thing_card != null:
		thing_card.disarm()

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.examine_popup")
	process_frame_work(delta)
	FrameBudget.end(&"hud.examine_popup")

func process_frame_work(delta: float) -> void:
	step(delta)

## One frame's work: the dialog goes when the body left its room.
func step(_delta: float) -> void:
	if up() and ctx != null and ctx.body.room() != _room:
		close()

## The name over the card: as Room.Chars gives it, without a player's asterisks, its first letter up.
static func display_name(mob: Dictionary) -> String:
	var given: String = bare_name(mob)
	return given.left(1).to_upper() + given.substr(1)

## The name as Room.Chars gives it, without a player's asterisks ("a little girl", "Melrandir").
static func bare_name(mob: Dictionary) -> String:
	var given: String = str(mob.get("name", "")).strip_edges()
	while given.begins_with("*") and given.ends_with("*") and given.length() > 2:
		given = given.substr(1, given.length() - 2).strip_edges()
	return given
