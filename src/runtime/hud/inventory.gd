extends Node

# The inventory: what the character wears and carries, in a window of its own -- the character with its slots around it,
# a short account of who they are, what they carry, and what is in each container they wear or carry -- where items are
# dragged to be worn, removed, put away, taken out or dropped. I, Character > Inventory in the menu, or the system strip's
# Inventory opens it; I, Escape or its Close button closes it (F5 did too until 2026-10-01: the F keys are for play). I is
# a letter taken from play because the user asked for it, as MUME players type "i" for their inventory; typed into the
# command line it is still only typed, since a field that takes a key keeps it from the hotkeys.
#
# It joins the explorer as a feature (add_feature) and reads what MMapper publishes in the MMapper.Char package through
# src/runtime/session/char_items.gd, which it registers as a feature of its own when nobody has yet. The window draws;
# inventory_model.gd keeps what it shows and turns a drag into a MUME command; this sends the commands, and only while this
# client drives the session. While it observes another client's session the window says so in one small line and sends nothing.
#
# No move is forbidden in advance (decision 5): what the player asks is sent and MUME's Refusal is shown. A reply MMapper
# cannot read yet (an `unknown` outcome with the game's lines) is shown as the game line that followed the command, and kept
# in `unread_lines` and in user://unread_item_lines.txt, the lines to teach MMapper (decision 15).
#
# While the window is open the letters do not walk the character (a key pressed over it is not meant for the world); the
# keypad still moves, flees and escapes, since a fight does not wait for the inventory to be closed.

const RoomContentsScript = preload("res://src/runtime/session/room_contents.gd")
const CharItemsScript = preload("res://src/runtime/session/char_items.gd")
const Operations = preload("res://src/runtime/hud/inventory_operations.gd")
const Model = preload("res://src/runtime/hud/inventory_model.gd")
const ItemExamine = preload("res://src/runtime/hud/item_examine.gd")
const InventoryWindowScript = preload("res://src/runtime/hud/inventory_window.gd")
const AvatarCatalogueScript = preload("res://src/runtime/profile/avatar_catalogue.gd")
## Where the replies MMapper could not read are kept, one per line: the command, a tab, the game's line.
const UNREAD_PATH: String = UnreadLines.PATH
## The most of them kept in memory.
const UNREAD_KEPT: int = 50

const STALE_MS: int = 5000
const IDLE_PAUSE_MS: int = 300000
## How long after a drag's command the listings are asked for, so that several drags in a row
## are answered by one pair of listings.
const REFRESH_DELAY_MS: int = 1200
## The least time between two requests for the same listing.
const ASK_GAP_MS: int = 3000
const REFRESH_KEPT_MS: int = 10000
const OBSERVING: String = "Observing: another client drives this session, so nothing is moved from here."
const OFFLINE: String = "Not connected to MMapper."

## What is read of the explorer, typed; set by its add_feature() through bind_contexts(), before
## _ready(). Null for a window standing on its own, which then wires nothing.
var ctx: Contexts = null
## The key table: the HUD's, or the defaults where there is no HUD (a test's bare explorer).
var bindings: InputBindings:
	get:
		if bindings == null:
			bindings = InputBindings.as_shipped()
		return bindings
var char_items: CharItemsScript
var _carried_cut: bool = false
var room_contents: RoomContentsScript
## What stays where it is: no row of the Ground list (FIX.349). One reader for the session, never one an update.
var _fixed := FixedObjects.new()
var operations := Operations.new()
var confirmed_mode: bool = false
var separate_room_queries: bool = false
var tracked_use: bool = false
var item_actions: bool = false
var pour_actions: bool = false
## MMapper tracks `empty`, `recite` and `whet` too (itemCommands 7): the rest of 9.2's actions.
var more_actions: bool = false
var _external_item_commands: Dictionary = {}
var _delayed_action: bool = false
var _inspect_action: bool = false
var _operation_echo: bool = false
var _operation_pressed: bool = false
var _operation_mutates: bool = false
var _ground_operation: bool = false
var _queued_move: Dictionary = {}
var _giving: Dictionary = {}
var _looking_tab: String = ""
var _queued_look: String = ""
## Who asked for the queued look: AutoCommands.SOURCE_INVENTORY where the window did by itself, "" for Look in.
var _queued_look_source: String = ""
var _external_ground_pending: bool = false
var _recovery_commands: Array[String] = []
var _recovery_command: String = ""
var refresh_round: int = 0
var _recovery_retry_ms: int = 0
var _read_failures: int = 0
var _recovery_result: String = ""
var _get_carried: int = -1
var _carried_sought: bool = false
var _opening_read: bool = false
var _trace_from: int = -1
var _trace_head: String = ""
var _trace_reads: Dictionary = {}
var _pressed: Array[String] = []
var _press_waits: bool = false
var _automatic_refresh_failed: bool = false
var _read_command: String = ""
var _room_key: String = ""
## The targets of the room's containers opened as tabs in this room ("2.corpse", FIX.819): by the Ground drawer's Look
## in or Get all, or by any look into them (the room menu's); forgotten when the character moves.
var _room_targets: Dictionary[String, Dictionary] = {}
var _ground_press: CommandPress = null
var classifier: ItemClassifier = SessionReaders.bare_classifier()
var model := Model.new(classifier)
var window := InventoryWindowScript.new(classifier, model)
var _people_rows := LayoutOnce.new(window.refresh_people, "inventory people")
## Examining a set of lock picks on pointing (FEAT.56): one quiet examine per listed row, its words on the row's card.
var examine := ItemExamine.new()
## The bag in the skills bar.
var bag := Button.new()
## What was sent since the explorer started, commands and requests alike, for the tests.
var sent: Array[String] = []
## The game lines that followed a command and that MMapper could not read, newest last: {command, text} (decision 15).
var unread_lines: Array[Dictionary] = []
## Whether unread lines are also written to UNREAD_PATH; the tests turn it off.
var keep_unread_file: bool = true
var _avatars: AvatarCatalogueScript = null
var _last_command_ms: int = -1000000
var _refresh_due_ms: int = 0
var _asked_equipment_ms: int = -1000000
var _asked_inventory_ms: int = -1000000
var _asked_ground_ms: int = -1000000
var _ground_ms: int = -1000000
var _ground_dirty: bool = true
## Containers a put or get went into or out of, to be looked into again with the listings.
var _checking_tab: String = ""
var _marked_look: Dictionary = {}
var _unverified_tabs: bool = false
var _relook: Array[String] = []
var _equipment_dirty: bool = true
## The sale this window asked TradeState for, by its id, until it ends; "" for none.
var _selling: String = ""

func _init() -> void:
	HeldNodes.own(self)
	name = "Inventory"
	add_to_group(&"one_dialog")
	window.controller = self
	window.closed.connect(close)
	examine.may_speak = func() -> bool: return ctx != null and may_speak() and not operations.active and not choosing_items()
	examine.ask = ask_quietly
	examine.changed.connect(func(_key: String) -> void: window.refresh_own_card())
	operations.command_requested.connect(func(command: String) -> void:
		if not may_send():
			operations.cancel("Session cannot accept inventory commands now.")
			return
		if _operation_mutates and command.get_slice(" ", 0) in ["wear", "wield", "hold", "remove"]:
			_equipment_dirty = true
		operations.follow(CommandPress.during(send.bind(command, _operation_echo), "inventory"), func() -> bool: return window.visible))
	operations.completed.connect(func(status: String, message: String) -> void:
		_marked_look = {}
		_looking_tab = ""
		window.update_storage_note()
		if _operation_mutates:
			if status == "observed":
				model.settle()
			else:
				model.revert()
				for tab_id: String in _relook:
					invalidate_tab(tab_id)
			refresh_if_open()
		elif status != "observed" and not _queued_move.is_empty():
			model.revert()
			refresh_if_open()
		gift_settled(status, message)
		if status == "observed":
			_read_failures = 0
		if status != "observed":
			drop_queued("Not sent: the window could not finish reading.")
		if status == "unknown" and _operation_mutates and operations.last_lines.size() > 0:
			note_unread(operations.last_command, str(operations.last_lines.back()))
		if status != "unknown" and _operation_mutates:
			_get_carried = -1
		if _operation_mutates and _get_carried >= 0 and window.visible:
			window.say("Checking what arrived…")
		elif _operation_mutates or status != "observed":
			window.say(message, HudStyle.ink(null, &"warning") if status != "observed" else HudStyle.ink(null, &"text"))
		if _recovery_command == "@containers":
			var confirmed: bool = status == "observed" and model.contents_complete(_checking_tab)
			_unverified_tabs = _unverified_tabs or not confirmed
			_relook.erase(_checking_tab)
			_checking_tab = ""
			_recovery_command = ""
			_recovery_retry_ms = Time.get_ticks_msec()
			if _relook.is_empty():
				finish_container_checks()
		elif not _recovery_command.is_empty() and _read_command == _recovery_command:
			if status == "observed" and not _recovery_commands.is_empty() and _recovery_commands[0] == _recovery_command:
				_recovery_commands.pop_front()
				if _recovery_commands.is_empty() and not _unverified_tabs:
					say_refreshed()
			else:
				read_again(_recovery_command, message)
			_recovery_command = ""
			if status == "observed":
				_recovery_retry_ms = Time.get_ticks_msec()
		elif _delayed_action and status != "observed":
			_automatic_refresh_failed = true
			_refresh_due_ms = 0
			window.say(message + " Automatic refresh paused; reopen Inventory when the action finishes.", HudStyle.ink(null, &"warning"))
		elif _operation_mutates:
			schedule_recovery(message, _ground_operation)
		elif status != "observed" and not _inspect_action and not _operation_echo and not _read_command.is_empty():
			read_again(_read_command, message)
		_read_command = ""
		_inspect_action = false
		_delayed_action = false
		_operation_mutates = false
		_ground_operation = false
		press_waiting())

var world_press: Callable = Callable()

func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts
	if ctx != null and ctx.ui != null and ctx.ui.combat != null:
		window.bind_targets(ctx.ui.combat.targets)

func use_classifier(shared: ItemClassifier) -> void: # the session's one table in place of the bare window's own
	classifier = shared
	model.classifier = shared
	window.classifier = shared
	window.doll.classifier = shared

func drop_for_question() -> void:
	var asked_for: bool = not _queued_move.is_empty() or (not _queued_look.is_empty() and _queued_look_source.is_empty())
	if not _queued_move.is_empty():
		drop_queued("Not sent: MUME asks a question.")
		model.revert()
		refresh_if_open()
	_queued_look = ""
	if asked_for:
		window.say("Not sent: MUME asks a question. Answer it, then try again.", HudStyle.ink(null, &"warning"))
	if operations.has_more():
		operations.cancel("MUME asks a question: remaining commands cancelled.")

func _ready() -> void:
	if ctx == null:
		return
	if ctx.session.readers != null:
		window.item_stats = ctx.session.readers.stats()
		use_classifier(ctx.session.readers.classifier())
	ctx.session.gate.question_asked.connect(drop_for_question)
	char_items = ctx.session.readers.char_items
	# The registry made it; it joins the explorer's features here (a host without add_feature() gets it as a plain child).
	if char_items.get_parent() == null:
		if ctx.ui.can_add_feature():
			ctx.ui.add_feature(char_items)
		else:
			add_child(char_items)
	if ctx.session.link != null:
		char_items.listen(ctx.session.link)
	char_items.ask_through(ctx.session.quiet, ctx.sink())
	char_items.asking_waits = func() -> bool: return is_inside_tree() and window.visible and choosing_items()
	bind(char_items)
	bind_room()
	# What examining an item showed is on its card in the window (ItemTooltip).
	if ctx.session.collector != null:
		window.item_database = ctx.session.collector.items
	ctx.session.router().on_session_state(func(state: Dictionary) -> void:
		confirmed_mode = int(state.get("itemCommands", 0)) >= 2
		separate_room_queries = int(state.get("itemCommands", 0)) >= 3
		tracked_use = int(state.get("itemCommands", 0)) >= 4
		item_actions = int(state.get("itemCommands", 0)) >= 5
		pour_actions = int(state.get("itemCommands", 0)) >= 6
		more_actions = int(state.get("itemCommands", 0)) >= 7
		if not ctx.session.gate.driving():
			operations.cancel("Session control changed; remaining commands cancelled."))
	if "--inventory" in OS.get_cmdline_user_args():
		call_deferred("open")
	var hud: Hud = ctx.ui.hud
	if hud != null:
		bindings = hud.bindings
		hud.add_popup(window)
		DialogStack.join(window, close)
		hud.menu.windows.add("inventory", "Inventory", open, close, is_open)
		hud.menu.registry.add_check(&"character.inventory", "Character", "Inventory", hud.menu.windows.toggle.bind("inventory"), hud.menu.windows.is_open.bind("inventory"), 20, "#window inventory")
		# Round 4 (the user, 2026-10-11: "remove the inventory button near the log window"): the bag is built but no
		# longer put in the bar beside the log; the inventory opens by I, Character › Inventory or the system strip.
		# It stays the node's child, hidden, for what still reads it.
		build_bag()
		add_child(bag)
## The normal window uses the same observed room and group data as the world view.
func bind_room() -> void:
	room_contents = ctx.session.readers.room_contents
	room_contents.contents_changed.connect(refresh_room_ground)
	room_contents.container_event.connect(func(_event: Dictionary) -> void: refresh_room_tabs())
	refresh_room_ground(room_contents.server_id, room_contents.objects)
	var chars: RoomChars = ctx.session.room_chars
	chars.people_changed.connect(refresh_room_people)
	var group: GroupState = ctx.session.group
	group.group_reset.connect(refresh_room_people)
	group.member_joined.connect(func(_id: int, _member: Dictionary) -> void: refresh_room_people())
	group.member_left.connect(func(_id: int, _member: Dictionary) -> void: refresh_room_people())
	group.member_updated.connect(func(_id: int, _member: Dictionary, _changed: PackedStringArray) -> void: refresh_room_people())
	ctx.session.router().on_position(func(position: Dictionary) -> void:
		var key: String = MumeLink.room_token(position)
		if key != _room_key:
			operations.cancel("Room changed; remaining inventory commands cancelled.")
			_room_key = key
			_room_targets.clear()
			refresh_room_tabs()
			_ground_press = null
			_ground_dirty = true
			_asked_ground_ms = Time.get_ticks_msec() # Allow the move’s own room display to arrive.
			window.ground_items.clear()
			window.ground_note.text = "Waiting for this room’s ground…"
			window.refresh_ground())
	refresh_room_people()

## The Ground list, made again from RoomContents' objects whenever they change: a listing, or a get or drop MUME
## confirmed (RoomContents.apply_item_event(), FIX.845). Only a listing counts as the room looked at.
func refresh_room_ground(_server_id: int, objects: Array) -> void:
	if room_contents == null or not room_contents.from_event:
		_ground_ms = Time.get_ticks_msec()
		_ground_dirty = false
	window.ground_items.clear()
	if room_contents != null and room_contents.seen:
		for object: Dictionary in _fixed.without(objects):
			var item: Dictionary = object.duplicate(true)
			var label: Variant = item.get("name")
			item["name"] = str(label) if label != null and not str(label).is_empty() else str(item.get("line", "Unknown item"))
			item["text"] = str(item.get("line", item.name))
			# MUME's own name, or none: what LootRows.plain_target() names the row by (the shown name may be a room line).
			item["object_name"] = label
			# An XML object name is usable as keyword evidence; a whole room sentence is not.
			item["pickup_keyword"] = classifier.keyword(str(label), int(item.get("count", 1))) if label != null and not str(label).is_empty() else str(item.get("keyword", "") if item.get("keyword") != null else "")
			window.ground_items.append(item)
		window.ground_note.text = "Pick up to Inventory · drop carried items here" if not objects.is_empty() else "Nothing observed on the ground · drop carried items here"
	else:
		window.ground_note.text = "Ground is not visible"
	window.refresh_ground()
	refresh_room_tabs()

func press_ground(source: Dictionary, press: InputEventMouseButton) -> void:
	var index: int = int(source.get("index", -1))
	if world_press.is_valid() and index >= 0 and index < window.ground_items.size():
		world_press.call(int(window.ground_items[index].get("index", -1)), press)

func follow_room_tabs() -> void:
	var was: Dictionary[String, Dictionary] = _room_targets.duplicate()
	var renamed: Dictionary[String, String] = {}
	_room_targets.clear()
	for word: String in was:
		var place: int = room_contents.place_of(was[word])
		var target: String = room_target(place) if place >= 0 else ""
		if target.is_empty():
			continue
		_room_targets[target] = was[word]
		if target != word:
			renamed["room|" + word] = "room|" + target
	if not renamed.is_empty():
		window.rename_tabs(renamed)

func refresh_room_tabs() -> void:
	if room_contents != null and room_contents.from_event:
		follow_room_tabs()
	var found: Array[Dictionary] = []
	if room_contents != null:
		for object: Dictionary in room_contents.containers():
			var index: int = int(object.get("index", -1))
			var target: String = room_target(index)
			var looked: Dictionary = room_contents.looked_into(index)
			if target.is_empty() or (looked.is_empty() and not _room_targets.has(target)):
				continue
			_room_targets[target] = object
			var named: String = GroundItems.shown_name(object)
			var word: Variant = object.get("keyword")
			found.append({"target": target, "index": index, "name": named, "looked": looked,
				"keyword": str(word) if word is String and not (word as String).is_empty() else classifier.keyword(named)})
	model.set_room_containers(found)
	refresh_if_open()

## What a command names the room's object at `index` by (LootRows.plain_target(), the room menu's rule): "2.corpse".
func room_target(index: int) -> String:
	return LootRows.plain_target(room_contents.objects, index, classifier) if room_contents != null else ""

## The Ground drawer's Look in and Get all on a corpse or a container lying here (FIX.819): its tab opens, its look goes
## out (the window's tab look) or every thing in it comes out (`get all 2.corpse`).
func open_ground_container(source: Dictionary, take_all: bool = false) -> bool:
	var index: int = int(source.get("index", -1))
	if index < 0 or index >= window.ground_items.size():
		return false
	var place: int = int(window.ground_items[index].get("index", -1))
	var target: String = room_target(place)
	if target.is_empty():
		window.say("No sure word for it. Type look in with its keyword.")
		return false
	_room_targets[target] = room_contents.object_at(place)
	refresh_room_tabs()
	var tab_id: String = "room|" + target
	if take_all:
		return get_all(tab_id)
	window.show_tab(tab_id)
	return look_in(tab_id)
func refresh_room_people() -> void:
	window.people.clear()
	var chars: RoomChars = ctx.session.room_chars
	var group: GroupState = ctx.session.group
	var member_names: Array[String] = []
	for member: Dictionary in group.members.values():
		member_names.append(RoomChars.bare_name(member).to_lower())
	for id: int in chars.order:
		var mob: Dictionary = chars.occupants.get(id, {})
		if mob.is_empty() or RoomChars.bare_name(mob).to_lower() == chars.own_name.to_lower():
			continue
		window.people.append({"id": str(id), "name": str(mob.get("name", "Someone")), "present": true,
			"group": RoomChars.bare_name(mob).to_lower() in member_names,
			"kind": "mob" if RoomChars.kind(mob) == RoomChars.TYPE_NPC else "player"})
	if window.visible:
		_people_rows.request()

## The lines of the card of one of the room's people, by Room.Chars id, as the 3D hover card has them
## (HoverCard.describe()): name, what they are doing or fighting, what mobs.json says (not in Discovery mode),
## when met; a group member's pools. Empty when the person is not known.
func person_lines(id: String) -> Array[Dictionary]:
	var chars: RoomChars = ctx.session.room_chars if ctx != null else null
	if chars == null or not id.is_valid_int() or not chars.occupants.has(int(id)):
		return []
	var key: int = int(id)
	var mob: Dictionary = chars.occupants[key]
	var entry: Dictionary = {}
	var figures: RoomOccupants = ctx.session.occupants
	if not RoomChars.is_player(mob) and figures != null and figures.database != null:
		entry = figures.database.entry(MobDatabase.key_of(str(mob.get("name", ""))))
	var group: GroupState = ctx.session.group
	var member: Dictionary = group.member_of(group.whose_figure(chars, key)) if group != null else {}
	return HoverCard.describe(mob, entry, member, HoverCard.fighting_words(mob, chars), written_shown())

## Whether what players wrote down goes on a person's card: not in Discovery mode, as on the hover card.
func written_shown() -> bool:
	var hud: Hud = ctx.ui.hud if ctx != null else null
	if hud == null:
		return true
	for panel: Control in hud.side:
		if panel is MobPanel:
			return not (panel as MobPanel).discovery_mode
	return true

## Listens to what MMapper says the character wears and carries, starting from what is known.
func bind(items: CharItemsScript) -> void:
	char_items = items
	if items.classifier == null:
		items.classifier = classifier
	model.char_items = items
	items.carried_doubt_changed.connect(func() -> void:
		if window.visible:
			window.update_storage_note())
	items.equipment_changed.connect(func(listed: Array) -> void:
		model.set_equipment(listed)
		_equipment_dirty = false
		refresh_if_open()
		equipment_listed())
	items.inventory_cut.connect(func() -> void: _carried_cut = true)
	items.item_used_up.connect(func(named: String) -> void:
		model.confirm({"action": "eat", "item": named})
		refresh_if_open())
	items.inventory_changed.connect(func(listed: Array) -> void:
		_carried_cut = false
		model.set_inventory(listed)
		refresh_if_open()
		carried_listed())
	items.container_changed.connect(func(_key: String, listing: Dictionary) -> void:
		if not _marked_look.is_empty() and listing.get("target") == _marked_look.target:
			_marked_look.listed = listing.get("complete") == true or listing.get("closed") == true
		if str(listing.get("where", "")) == "here":
			# A corpse's or a chest's: RoomContents keeps it (it may hear the package after this), its tab follows.
			refresh_room_tabs.call_deferred()
			return
		var tab_id: String = model.set_container(listing)
		if bool(listing.get("closed", false)) and not tab_id.is_empty():
			report_closed(tab_id)
		refresh_if_open())
	items.item_event.connect(on_item_event)
	items.command_observed.connect(on_command_observed)
	window.feedback.can_open = func() -> bool: return confirmed_mode and not operations.active
	if not window.feedback.open_requested.is_connected(open_closed_container):
		window.feedback.open_requested.connect(open_closed_container)
	if items.equipment_known:
		model.set_equipment(items.equipment)
		_equipment_dirty = false
	if items.inventory_known:
		model.set_inventory(items.inventory)
	for key: Variant in items.containers:
		model.set_container(items.containers[key])

func build_bag() -> void:
	bag.name = "InventoryBag"
	bag.flat = true
	bag.icon = classifier.icon_texture("Bag")
	bag.expand_icon = true
	bag.custom_minimum_size = Vector2(26, 26)
	if bag.icon == null:
		bag.text = "Bag"
		bag.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(bag)
	bag.pressed.connect(func() -> void: ctx.ui.hud.menu.windows.toggle("inventory"))
	# Shown while a game is attached or something is known of what the character carries, so that
	# the skills bar takes no room over the transcript while there is nothing to open.
	bag.visible = false
	bag.set_process(false)

# -- Opening and closing ------------------------------------------------------------------------------

func is_open() -> bool:
	return window.visible

func open() -> void:
	_automatic_refresh_failed = false
	_read_failures = 0
	if not confirmed_mode and char_items != null:
		char_items.resume_carried()
	if is_inside_tree():
		for other: Node in get_tree().get_nodes_in_group(&"one_dialog"):
			if other != self and other.has_method("is_open") and other.call("is_open"):
				other.call("close")
	if ctx != null:
		if ctx.body.look != null and ctx.body.look.looking:
			ctx.body.look.set_looking(false)
		ctx.ui.end_peek()
	DialogStack.present(window)
	show_body()
	window.refresh()
	refresh_status()
	ask_what_moved()
	if confirmed_mode:
		start_trace()
		_press_waits = true
		press_waiting()
	else:
		request_fresh(true)
	load_shown_tab()

func press_waiting() -> void:
	if not _press_waits or operations.active or not _external_item_commands.is_empty() or not window.visible:
		return
	_press_waits = false
	schedule_recovery("Inventory opened.", false, true)
	_recovery_retry_ms = 0
	request_recovery()
	ask_pressed_rest()

func drop_recovery() -> void:
	_recovery_commands.clear()
	_pressed.clear()

func ask_pressed_rest() -> void:
	var reader: QuietRead = ctx.session.quiet if ctx != null else null
	if reader == null or reader.quiet < 4 or operations.active or not may_press() or choosing_items() \
			or not _external_item_commands.is_empty():
		return
	for command: String in _recovery_commands.slice(1):
		if command == "inventory":
			recover_carried()
		elif command != "@containers":
			read(command, true)

func equipment_listed() -> void:
	if not _opening_read or _recovery_command == "equipment" or "equipment" not in _recovery_commands:
		return
	_recovery_commands.erase("equipment")
	_pressed.erase("equipment")
	_recovery_retry_ms = Time.get_ticks_msec()
	if _recovery_commands.is_empty():
		say_refreshed()

func start_trace() -> void:
	end_trace("reopened")
	var reader: QuietRead = ctx.session.quiet if ctx != null else null
	if reader == null:
		return
	if not reader.traced.is_connected(trace_read):
		reader.traced.connect(trace_read)
	var now: int = Time.get_ticks_msec()
	var gate_reason: String = "" if reader.gate == null else reader.gate.read_wait(false, true)
	_trace_reads.clear()
	_trace_from = now
	_trace_head = "equipment=%s inventory=%s ground=%s gate=%s" % [known_age(model.equipment_ms, now),
		known_age(model.inventory_ms, now), known_age(_ground_ms, now), gate_reason if not gate_reason.is_empty() else "open"]

static func known_age(at: int, now: int) -> String:
	return "unknown" if at < 0 else "%dms" % (now - at)

func trace_read(stage: String, text: String, outcome: String) -> void:
	if _trace_from < 0 or (text != "equipment" and text != "inventory" and text != room_query()):
		return
	var named: String = "ground" if text == room_query() else text
	var read_trace: Dictionary = _trace_reads.get_or_add(named, {})
	read_trace[stage] = Time.get_ticks_msec() - _trace_from
	if stage == "replied":
		read_trace["outcome"] = outcome

func trace_filled() -> void:
	if _trace_from < 0 or "equipment" in _recovery_commands or "inventory" in _recovery_commands \
			or room_query() in _recovery_commands:
		return
	for read_trace: Dictionary in _trace_reads.values():
		if not read_trace.has("replied"):
			return
	end_trace("filled")

func end_trace(how: String) -> void:
	if _trace_from < 0:
		return
	IoQueue.log_line("inventory opening: %s reads=%s %s after %dms" % [_trace_head, JSON.stringify(_trace_reads), how,
		Time.get_ticks_msec() - _trace_from])
	_trace_from = -1

## Give mode for the figure `id` of the room (FEAT.58, the details dialog's Give): the window opens titled "Give to
## <name>", a click on a carried item sends `give <item> <name>`, coins ask for an amount; Escape or Give again leaves
## it (give_active(), leave_give()). Says whether it began.
func enter_give(id: int) -> bool:
	var mob: Dictionary = ctx.session.room_chars.occupants.get(id, {}) if ctx != null else {}
	if mob.is_empty():
		return false
	var word: String = ctx.session.room_chars.exact_for(id)
	if word.is_empty():
		return false
	if not window.visible:
		open()
	var purse: Dictionary = {}
	if ctx.session.char_sheet != null:
		for coin: String in window.COINS:
			purse[coin] = int(ctx.session.char_sheet.value(coin) if ctx.session.char_sheet.value(coin) != null else 0)
	window.enter_give({"id": id, "name": ExaminePopup.display_name(mob), "word": word}, purse)
	if not window.give_item.is_connected(give_item):
		window.give_item.connect(give_item)
		window.give_coins.connect(give_coins)
	return true

func can_give_to(person: String) -> bool:
	if ctx == null or not person.is_valid_int() or not may_send() or operations.active or not _queued_move.is_empty() or window.give_receipt.is_pending():
		return false
	return not ctx.session.room_chars.exact_for(int(person)).is_empty() and ctx.session.room_chars.occupants.has(int(person))

func begin_give(person: String) -> bool:
	return can_give_to(person) and enter_give(int(person))

## Whether give mode is on, and for whom: the figure's id, or -1.
func give_active() -> int:
	return int(window.give_to.get("id", -1)) if window.give_mode() else -1

func give_item(source: Dictionary) -> bool:
	if not window.give_mode():
		return false
	var commands: Array[String] = commands_for(source, {"role": "give"}, source.get("members", []), int(source.get("amount", 1 << 20)))
	if commands.is_empty():
		say_unnamed("Cannot tell which one to give; use `give` on the command line.", source)
		return false
	window.say(commands[0] + ("" if commands.size() == 1 else " (×%d)" % commands.size()))
	var what: String = str(source.get("name", "it"))
	var person: Dictionary = window.give_to.duplicate()
	return began_giving(perform_all(commands, source, {"role": "give", "to": person}), what, commands, person)

func give_coins(coin: String, amount: int) -> bool:
	if not window.give_mode() or amount <= 0:
		return false
	var command: String = "give %d %s %s" % [amount, coin, str(window.give_to["word"])]
	window.say(command)
	var reading: bool = operations.active and not _operation_mutates
	var went: bool = perform(command)
	if reading and not went:
		var words: String = "Not sent: the window is still reading. Try again in a moment."
		window.say(words, HudStyle.ink(null, &"warning"))
		window.give_receipt.dropped(words)
	return began_giving(went, "%d %s" % [amount, coin], [command], window.give_to)

func began_giving(went: bool, what: String, commands: Array, person: Dictionary) -> bool:
	if not went:
		return false
	var to: String = str(person.get("name", ""))
	var giving: String = "Giving %s to %s…" % [what, to]
	if not _queued_move.is_empty():
		window.give_receipt.pending(giving)
	elif confirmed_mode and operations.active:
		_giving = {"what": what, "to": to, "copies": commands.size()}
		window.give_receipt.pending(giving)
	else:
		window.give_receipt.sent("Sent: %s" % ("; ".join(PackedStringArray(commands)) if commands.size() <= 2 else "%s (×%d)" % [commands[0], commands.size()]))
	return true

func present_word(person: Dictionary) -> String:
	var id: int = int(person.get("id", -1))
	if ctx == null or not ctx.session.room_chars.occupants.has(id):
		return ""
	return ctx.session.room_chars.exact_for(id)

func drop_queued(words: String) -> void:
	if str(_queued_move.get("target", {}).get("role", "")) == "give":
		window.give_receipt.dropped(words)
	_queued_move.clear()

func gift_settled(status: String, message: String) -> void:
	if _giving.is_empty():
		return
	var gift: Dictionary = _giving
	_giving = {}
	var copies: int = int(gift["copies"])
	var given: int = mini(operations.steps_done, copies)
	if status == "observed":
		window.give_receipt.done(("Gave %s%s to %s. %s" % [gift["what"], (" ×%d" % copies) if copies > 1 else "", gift["to"], str(gift.get("back", ""))]).strip_edges())
	elif given > 0:
		window.give_receipt.partial("Gave %d of %d %s to %s — %s" % [given, copies, gift["what"], gift["to"], message])
	else:
		window.give_receipt.refused(message)

# -- The lantern and its oil (FEAT.31) -------------------------------------------------------------------

## The oil flask dropped on a lantern, or chosen in the chooser: `fill <N.lantern> <flask>`, both numbered as MUME
## counts things worn and then carried (InventoryModel.worn_then_carried()), the lantern always with its number. MUME's
## reply is not known yet: an outcome MMapper cannot read is shown as the game's line and kept to teach it (decision
## 15). `lantern` is the chooser's entry (InventoryModel.lanterns()) or {role, index} of the lantern's row.
func fill_lantern(flask: Dictionary, lantern: Dictionary) -> bool:
	if not item_actions or not may_send() or operations.active:
		window.say("Wait for the current command; filling requires the updated MMapper bridge.", HudStyle.ink(null, &"warning"))
		return false
	var into: String = ""
	var from: String = ""
	if model.is_still(lantern) and model.is_still(flask):
		into = model.worn_then_carried(str(lantern.get("role", "")), int(lantern.get("index", -1)), int(lantern.get("copy", 0)))
		from = model.worn_then_carried(str(flask.get("role", "")), int(flask.get("index", -1)))
	from = from.trim_prefix("1.")
	if into.is_empty() or from.is_empty():
		say_unnamed("Cannot tell which lantern or flask; use `fill` on the command line.", flask, lantern)
		return false
	_recovery_commands.clear()
	_queued_look = ""
	window.say("fill %s %s" % [into, from])
	return dispatch("fill %s %s" % [into, from], true, true)

## The grip of the weapon wielded: `wield 2` takes it in both hands, `wield 1` in one (MUME's help, wield.txt;
## FEAT.25 decision 29). MUME decides whether the weapon allows it.
func grip(hands: int) -> bool:
	if hands not in [1, 2]:
		return false
	return perform("wield %d" % hands, {"role": "equipment"}, {"role": "equipment", "slot": "wielded"})

# -- Offer and sell in a shop (FEAT.32) ---------------------------------------------------------------

## The trading windows' feature (TradeWindows), if any; untyped, or its scripts and this one would wait on each other.
func trade_windows() -> Node:
	if ctx == null:
		return null
	for feature: Node in ctx.ui.features:
		if feature.has_method("sell_carried") and feature.has_method("offer"):
			return feature
	return null

## Whether the character stands in a shop (the room's MMapper flags): only there do carried things get Offer and Sell.
func in_shop() -> bool:
	var trade: Node = trade_windows()
	return trade != null and bool(trade.call("in_shop"))

func keeper_here() -> String:
	var trade: Node = trade_windows()
	return "" if trade == null else str(trade.call("keeper_here"))

## Offer, Mend or Resize of a carried thing: MMapper's shop.value, .mend, .resize (TradeWindows.ask_for_item(), FEAT.188);
## carried_target() is its selector, "" for what is in a container or worn.
func ask_keeper(verb: String, source: Dictionary) -> bool:
	var what: String = carried_target(source)
	if what.is_empty():
		say_unnamed("The item changed. Select it again.", source)
		return false
	window.say(verb + " " + what)
	return trade_windows() != null and bool(trade_windows().call("ask_for_item", "shop." + verb, what, func(line: String) -> void:
		window.say(line)
		window.refresh_storage()))

## The keeper's verbs here for a carried thing: "mend", "resize" or none (TradeWindows.repair_verbs_of()).
func repair_verbs(source: Dictionary) -> Array:
	return trade_windows().call("repair_verbs_of", int(source.get("index", -1))) if trade_windows() != null and not carried_target(source).is_empty() else []

func carried_target(source: Dictionary) -> String:
	return model.carried_word(int(source.get("index", -1))) if str(source.get("role", "")) == "inventory" and model.is_still(source) else ""

## What the keeper would give for the carried thing at `index`, as MMapper read the money of its last Offer, or "".
func offer_line(index: int) -> String:
	var copper: int = int(trade_windows().call("offer_copper", carried_target({"role": "inventory", "index": index}))) if trade_windows() != null else -1
	return TradeState.money(copper) if copper >= 0 else ""

## Sell: `sell <item>` for each copy, through MMapper's shop.sell (TradeWindows.sell_carried(), which the shop window's
## Sell uses), last first; a stack's whole by a drag, `amount` of it where Shift asked, one from the menu.
func sell_item(source: Dictionary) -> bool:
	var trade: Node = trade_windows()
	if trade == null or str(source.get("role", "")) != "inventory":
		return false
	var selectors: Array[String] = []
	for copy: Dictionary in copies(source, source.get("members", []), int(source.get("amount", 1))):
		selectors.append(str(copy["what"]))
	if selectors.is_empty():
		say_unnamed("The item changed. Select it again.", source)
		return false
	var trade_state: Node = trade.get("state")
	if not trade_state.is_connected("operation_changed", on_trade_operation):
		trade_state.connect("operation_changed", on_trade_operation)
	var id: String = str(trade.call("sell_carried", selectors))
	if id.is_empty():
		var why: String = str(trade_state.get("last_refusal"))
		window.say(why if not why.is_empty() else "The shop cannot be asked now.", HudStyle.ink(null, &"warning"))
		return false
	window.say("sell " + selectors[0] + ("" if selectors.size() == 1 else " (×%d)" % selectors.size()))
	_selling = id
	return true

func on_trade_operation(op: Dictionary) -> void:
	var status: String = str(op.get("status", ""))
	if _selling.is_empty() or str(op.get("id", "")) != _selling or status not in TradeState.FINISHED:
		return
	if not TradeState.may_have_gone_through(op):
		_selling = ""
	var outcome: String = "Sold."
	if TradeState.may_have_gone_through(op):
		outcome = TradeState.unclear_words(op)
		window.say(outcome, HudStyle.ink(null, &"partial"))
	elif status != "done":
		var why: String = TradeState.why(op)
		var went: String = TradeState.partial_words(op)
		if not went.is_empty():
			why = went
		outcome = "Sell: %s" % (why if not why.is_empty() else status)
		window.say(outcome, HudStyle.ink(null, &"warning"))
	else:
		window.say(outcome)
	_last_command_ms = Time.get_ticks_msec()
	_refresh_due_ms = _last_command_ms + REFRESH_DELAY_MS
	schedule_recovery(outcome)

func close() -> void:
	end_trace("closed")
	window.visible = false
	_press_waits = false
	if ctx != null and ctx.session.quiet != null:
		ctx.session.quiet.cancel_pending(self)
	operations.cancel("Inventory closed; remaining commands cancelled.")
	_recovery_commands.clear()
	_recovery_command = ""
	drop_queued("Not sent: the window was closed.")
	_relook.clear()
	_queued_look = ""
	_refresh_due_ms = 0

func show_body() -> void:
	window.doll.set_body(body_model(ctx.session.profile() if ctx != null else {}))

func body_model(profile: Dictionary) -> String:
	if _avatars == null:
		_avatars = AvatarCatalogueScript.new()
	var body: String = _avatars.body_for(profile)
	return body if not body.is_empty() else _avatars.stand_in_body()

func refresh_if_open() -> void:
	if window.visible:
		window.refresh()

## The link dropped: nothing observed outlives it.
func forget() -> void:
	_press_waits = false
	operations.cancel("Disconnected; remaining commands cancelled.")
	confirmed_mode = false
	separate_room_queries = false
	tracked_use = false
	pour_actions = false
	more_actions = false
	_external_item_commands.clear()
	item_actions = false
	_delayed_action = false
	_ground_operation = false
	_automatic_refresh_failed = false
	_queued_look = ""
	drop_queued("Not sent: the connection dropped.")
	_external_ground_pending = false
	_recovery_commands.clear()
	_recovery_command = ""
	_equipment_dirty = true
	model.forget()
	examine.forget()
	window.ground_items.clear()
	window.people.clear()
	window.ground_note.text = "Waiting for room observations…"
	_room_key = ""
	_ground_dirty = true
	_ground_press = null
	_room_targets.clear()
	_ground_ms = -1000000
	_asked_ground_ms = -1000000
	_relook.clear()
	_refresh_due_ms = 0
	window.shown_tab = ""
	window.say("")
	window.feedback.clear()
	refresh_if_open()

# -- Speaking to MUME ---------------------------------------------------------------------------------

## Whether this client drives the session (the window's controller API: InventoryWindow asks it).
func driving() -> bool:
	return ctx != null and ctx.session.gate.driving()

func may_speak() -> bool:
	return ctx != null and ctx.session.gate.auto_wait().is_empty()

func may_press() -> bool:
	return ctx != null and ctx.session.gate.read_wait(false, true).is_empty()

func pressed(command: String) -> bool:
	return command in _pressed and command in _recovery_commands

func may_recover() -> bool:
	if not _recovery_commands.is_empty() and pressed(_recovery_commands[0]):
		return may_press()
	return may_speak()

func may_send() -> bool:
	return ctx != null and ctx.session.gate.why_not(SessionGate.SEND).is_empty()

## The card's words of what examining this very row said (ItemTooltip's `own`, FEAT.56), or {} for an item not
## examined on pointing. With `pointed`, the pointer has just come to rest on it: its examine is sent if it may go.
func own_examine(cell: Control, pointed: bool) -> Dictionary:
	var role: String = str(cell.role)
	if role not in ["inventory", "equipment", "container"] or not ItemExamine.wanted(cell.info):
		return {}
	if not ItemExamine.worth_asking(role):
		return {"where": "container"}
	var row: Dictionary = cell.source()
	var items: Array = model._list_of(row)
	var index: int = int(cell.index)
	if index < 0 or index >= items.size():
		return {}
	var item: Dictionary = items[index]
	var key: String = ItemExamine.row_key(role, items, index)
	var count: int = maxi(int(item.get("count", 1)), 1)
	if pointed:
		var word: String = classifier.keyword(str(item.get("name", "")), count)
		var nth: int = classifier.nth_in(items, index, word)
		examine.point(key, count, func(copy: int) -> String:
			return "" if model.selector_of(row).is_empty() else "examine %s.%s" % [role, ItemClassifier.target(word, nth + copy)])
	return {"copies": examine.known(key), "count": count, "asking": examine.asking(key), "bonus": examine.pick_bonus}

## One of the window's quiet reads (QuietRead, MMapper.Input.Quiet), said in the Log; whether it went as one. Never
## the old typed way: its reply would print and never come back.
func ask_quietly(text: String, on_reply: Callable) -> bool:
	var reader: QuietRead = ctx.session.quiet if ctx != null else null
	if reader == null or reader.quiet < 1:
		return false
	return reader.ask_dialog(text, on_reply, AutoCommands.SOURCE_INVENTORY, false, self) == QuietRead.Way.QUIET

## Ground has its own source list; the personal inventory model does not contain it.
func preview_command_for(source: Dictionary, target: Dictionary) -> String:
	return command_for(source, target, true)

func command_for(source: Dictionary, target: Dictionary, preview: bool = false) -> String:
	if not preview and ((operations.active and _operation_mutates) or not _queued_move.is_empty()):
		return ""
	if target.get("role") == "container" and model.contents_of(str(target.get("tab", ""))).get("complete") == false:
		return ""
	if target.get("role") == "give":
		var word: String = present_word(target.get("to", {}))
		var what: String = model.selector_of(source)
		return "give %s %s" % [what, word] if not word.is_empty() and not what.is_empty() else ""
	if source.get("role") != "ground":
		if confirmed_mode and source.get("role") in ["container", "equipment"] and target.get("role") in ["container", "equipment"]:
			if source.get("role") == target.get("role") and source.get("tab", "") == target.get("tab", ""):
				return ""
			return model.command_for(source, {"role": "inventory", "index": -1})
		return model.command_for(source, target)
	# A pickup goes at once by what the Ground list says (FIX.819: never waiting for a fresh room listing, which the
	# window does not ask for in a fight); MUME's replies keep the list right (RoomContents.apply_item_event()). Onto the figure,
	# the get is the first step of the move (perform_all()), the wear, wield or hold its last.
	if target.get("role") != "inventory" and not (confirmed_mode and target.get("role") == "equipment"):
		return ""
	if ground_move_waits():
		return ""
	var index: int = int(source.get("index", -1))
	if index < 0 or index >= window.ground_items.size():
		return ""
	var what: String = ground_target(index)
	return "" if what.is_empty() else SubjectVerbs.pick_up(what)

## What a command names the thing at `index` of the ground by: the room menu's rule (LootRows.plain_target(), FIX.29:
## with two corpses on the ground every Butcher went to the first), counted over the Ground list as MUME's replies
## have left it (RoomContents.apply_item_event()). "" where no word is sure. A stack of identical things is named by its first.
func ground_target(index: int) -> String:
	if index < 0 or index >= window.ground_items.size():
		return ""
	var objects: Array[Dictionary] = []
	for item: Dictionary in window.ground_items:
		objects.append({"name": item.get("object_name"), "keyword": item.get("keyword"), "target": item.get("target"),
			"count": int(item.get("count", 1))})
	return LootRows.plain_target(objects, index, classifier)

func ground_move_waits() -> bool:
	return (_ground_press != null and _ground_press.waits()) or (_ground_operation and _operation_mutates and operations.active)

func pickup_hint(source: Dictionary) -> String:
	if ground_move_waits():
		return "Waiting for MUME's answer to the last pickup."
	if command_for(source, {"role": "inventory"}).is_empty():
		return "Ground target is unclear. Use get with an explicit keyword in the command line."
	if not window.ground_maximized:
		return "Drag to Inventory to pick up."
	return "Click for its card, or drag to Inventory to pick up." if bool(ground_item(source).get("container", false)) else "Click to pick up."

## A quiet, rate-limited room observation. Never poll through a drag or a pending item move.
func choosing_items() -> bool:
	return window.context_menu.visible or window.bulk_dialog.visible or window.destination_dialog.visible or get_viewport().gui_is_dragging()

func request_ground(opening: bool = false) -> bool:
	var now: int = Time.get_ticks_msec()
	var allowed: bool = may_press() if opening else may_speak()
	if not window.visible or not _external_item_commands.is_empty() or _automatic_refresh_failed or not allowed or operations.active or not _recovery_commands.is_empty() or choosing_items():
		return false
	if now - _asked_ground_ms < ASK_GAP_MS:
		return false
	if not _ground_dirty and now - maxi(_ground_ms, _asked_ground_ms) < STALE_MS:
		return false
	if _refresh_due_ms > now:
		return false
	_asked_ground_ms = now
	read(room_query(), opening)
	return true

func poll_visible(idle_ms: int) -> void:
	if idle_ms >= IDLE_PAUSE_MS:
		return
	if _asked_inventory_ms < _asked_ground_ms:
		if not request_inventory_poll():
			request_ground()
	elif not request_ground():
		request_inventory_poll()

func request_inventory_poll() -> bool:
	if not window.visible or not _external_item_commands.is_empty() or _automatic_refresh_failed or not may_speak() or operations.active or not _recovery_commands.is_empty() or choosing_items():
		return false
	var now: int = Time.get_ticks_msec()
	if now - maxi(model.inventory_ms, _asked_inventory_ms) < STALE_MS or char_items.carried_asked() or char_items.carried_given_up():
		return false
	_asked_inventory_ms = now
	return char_items.ask_carried(self, false)

## Sends one command a drag asked for. False, with the window saying why, when it cannot go.
func perform(command: String, source: Dictionary = {}, target: Dictionary = {}) -> bool:
	return perform_all([command], source, target)

## Sends the commands of one move, in order: one for a single item, one per copy for a stack (commands_for(); MUME has
## no count for things, only for coins). With the bridge's confirmations each waits for MUME's answer to the one
## before, and the first that is not confirmed stops the rest. False, with the window saying why, when none can go.
func perform_all(commands: Array, source: Dictionary = {}, target: Dictionary = {}) -> bool:
	var command: String = str(commands[0]) if not commands.is_empty() else ""
	if command.is_empty() or not may_send() or (operations.active and _operation_mutates) or not _queued_move.is_empty():
		refresh_status()
		return false
	if operations.active:
		if source.is_empty() or target.is_empty():
			return false
		if commands.size() > 1 and source.get("role") != "ground":
			window.say("Not moved: the window is still reading. Try again in a moment.", HudStyle.ink(null, &"warning"))
			return false
		_queued_move = {"command": command, "copies": commands.size(), "source": source.duplicate(true), "target": target.duplicate(true)}
		if confirmed_mode and model.predict(source, target, 1):
			refresh_if_open()
		window.say("Move queued until the current refresh finishes…")
		return true
	drop_recovery()
	_recovery_command = ""
	if confirmed_mode:
		_relook.clear()
	for end: Dictionary in [source, target]:
		if str(end.get("role", "")) == "container" and not str(end.get("tab", "")).is_empty():
			if not str(end.tab) in _relook:
				_relook.append(str(end.tab))
	if command.begins_with("put ") and str(target.get("role", "")) == "inventory":
		var tab_id: String = model.tab_for("inventory", int(target.get("index", -1)))
		if not tab_id.is_empty() and not tab_id in _relook:
			_relook.append(tab_id)
	_ground_operation = source.get("role") == "ground" or target.get("role") in ["ground", "drop"]
	_equipment_dirty = _equipment_dirty or source.get("role") == "equipment" or target.get("role") == "equipment"
	var original: Dictionary = ground_item(source) if source.get("role") == "ground" else model.item_at(source).duplicate(true)
	_get_carried = carried_count() if command.begins_with("get ") and model.inventory_known else -1
	var press: CommandPress = CommandPress.during(send_move.bind(commands, source, target, original), "inventory")
	press.window_open = func() -> bool: return window.visible
	if confirmed_mode and model.predict(source, target, commands.size()):
		refresh_if_open()
	if source.get("role") == "ground" or target.get("role") in ["ground", "drop"]:
		_ground_dirty = true
		_ground_press = press
	_last_command_ms = Time.get_ticks_msec()
	_refresh_due_ms = _last_command_ms + REFRESH_DELAY_MS
	window.say("Waiting for MUME…" if confirmed_mode else "")
	return true

func send_move(commands: Array, source: Dictionary, target: Dictionary, original: Dictionary) -> void:
	var command: String = str(commands[0])
	if confirmed_mode and source.get("role") in ["container", "equipment", "ground"] and target.get("role") in ["container", "equipment"]:
		var destination: Dictionary = target.duplicate(true)
		var destination_container: Dictionary = model.tab_of(str(target.get("tab", ""))).duplicate(true)
		_operation_echo = true
		_operation_mutates = true
		operations.start([
			func() -> Dictionary: return {"command": command, "verify": reply_matches.bind(original)},
			func() -> Dictionary: return {"command": "equipment"},
			func() -> Dictionary: return {"command": "inventory"},
			func() -> Dictionary:
				if _carried_cut:
					return {"error": "Item is now carried, but the list of what you carry came cut short. Choose it in Inventory to continue."}
				var matches: Array[int] = []
				for i: int in range(model.inventory.size()):
					if model.inventory[i].get("name") == original.get("name"):
						matches.append(i)
				if matches.size() != 1 or int(model.inventory[matches[0]].get("count", 1)) != 1:
					return {"error": "Item is now carried, but cannot be uniquely identified. Choose it in Inventory to continue."}
				if destination.get("role") == "container":
					var candidates: Array = model.tabs.filter(func(tab: Dictionary) -> bool:
						return tab.get("name") == destination_container.get("name") and tab.get("source") == destination_container.get("source"))
					if candidates.size() != 1:
						return {"error": "Destination container is no longer uniquely identifiable. Item remains in Inventory."}
					destination["tab"] = candidates[0].id
				return {"command": model.command_for({"role": "inventory", "index": matches[0]}, destination), "verify": reply_matches.bind(original)}
		])
	elif commands.size() > 1:
		dispatch_all(commands, reply_matches.bind(original) if not original.is_empty() else Callable(), source.get("role") == "inventory")
	else:
		dispatch(command, true, true, reply_matches.bind(original) if not original.is_empty() and not command.begins_with("get all ") and not command.begins_with("get all.") else Callable())

func room_query() -> String:
	return RoomContentsScript.READ_COMMAND if separate_room_queries else "look"

func container_query(selector: String) -> String:
	return ("examine " if confirmed_mode else "look in ") + selector

func look_in(tab_id: String, source: String = "") -> bool:
	_automatic_refresh_failed = false
	var into: String = model.container_target(tab_id)
	if into.is_empty():
		say_unnamed("The container changed. Select it again.", {"role": "container", "tab": tab_id})
		return false
	if operations.active and (_looking_tab == tab_id or _checking_tab == tab_id):
		return true
	if not (may_send() if source.is_empty() else may_press()) or (operations.active and _operation_mutates):
		refresh_status()
		if source.is_empty() or not may_send():
			return false
		queue_look(tab_id, source)
		window.update_storage_note()
		return true
	if operations.active or (not source.is_empty() and reader_busy()):
		queue_look(tab_id, source)
		window.update_storage_note()
		return true
	if "@containers" not in _recovery_commands:
		_recovery_commands.assign(_recovery_commands.filter(func(command: String) -> bool: return command in _pressed))
	elif tab_id in _relook:
		_checking_tab = tab_id
		_recovery_command = "@containers"
	_looking_tab = tab_id
	if marked_look(tab_id, into, source.is_empty(), true):
		window.update_storage_note()
		return true
	if model.tab_of(tab_id).get("source") != "room":
		model.expect_look(tab_id)
	var query: String = container_query(into)
	if source.is_empty() or ctx == null:
		dispatch(query, true)
	else:
		ctx.sink().send_pressed_by(query, AutoCommands.SOURCE_INVENTORY, func() -> bool: return dispatch(query, true))
	window.update_storage_note()
	return true

func queue_look(tab_id: String, source: String) -> void:
	_queued_look = tab_id
	_queued_look_source = source

func reader_busy() -> bool:
	if ctx == null or ctx.session.quiet == null:
		return false
	return ctx.session.quiet.reading() or not ctx.session.quiet.settled()

func waits_to_look(tab_id: String) -> bool:
	return _queued_look == tab_id and not _queued_look_source.is_empty()

func looks_into(tab_id: String) -> bool:
	return operations.active and (_looking_tab == tab_id or _queued_look == tab_id)

func load_shown_tab() -> void:
	var tab_id: String = window.shown_tab
	if not model.tab_of(tab_id).is_empty() and model.contents_of(tab_id).is_empty():
		look_in(tab_id, AutoCommands.SOURCE_INVENTORY)

func request_fresh(opening: bool = false) -> bool:
	if _automatic_refresh_failed or choosing_items() or not _external_item_commands.is_empty():
		return false
	if confirmed_mode and not _recovery_commands.is_empty():
		return request_recovery()
	if not (may_press() if opening else may_speak()) or operations.active:
		return false
	var now: int = Time.get_ticks_msec()
	var asked: bool = false
	if (_equipment_dirty or not model.equipment_known) and may_ask(_asked_equipment_ms, now):
		read("equipment", opening)
		_asked_equipment_ms = now
		asked = true
		if confirmed_mode:
			return true
	if stale(model.inventory_ms, now) and may_ask(_asked_inventory_ms, now) and ask_listing(opening):
		_asked_inventory_ms = now
		asked = true
		if confirmed_mode:
			return true
	var held: Array[String] = []
	var looked_at: Array[String] = []
	if may_press() if opening else may_speak():
		looked_at.assign(_relook)
	else:
		held.assign(_relook)
	for tab_id: String in looked_at:
		var into: String = model.container_target(tab_id)
		if into.is_empty():
			if not held_words({"role": "container", "tab": tab_id}).is_empty():
				held.append(tab_id)
		else:
			if not marked_look(tab_id, into, false, opening):
				model.expect_look(tab_id)
				read(container_query(into))
			asked = true
			if confirmed_mode:
				_relook.erase(tab_id)
				return true
	_relook = held
	asked = request_ground(opening) or asked
	return asked

func ask_listing(opening: bool) -> bool:
	if (opening or not char_items.carried_asked()) and char_items.ask_carried(self, true, opening):
		return true
	return char_items.carried_asked()

## Whether a listing asked for at `asked_ms` may be asked for again: a few seconds later, or at
## once when a command has gone out since, which the answer to the last request predates.
func may_ask(asked_ms: int, now: int) -> bool:
	return now - asked_ms >= ASK_GAP_MS or asked_ms < _last_command_ms

## A listing is stale when none came, when it came before the last command, or when it is a
## few seconds old.
func stale(listed_ms: int, now: int) -> bool:
	return listed_ms < 0 or listed_ms < _last_command_ms or now - listed_ms > STALE_MS

## Reconciliation never replays the mutation and stops on the first failed query.
func schedule_recovery(result: String = "", ground_operation: bool = false, opening: bool = false) -> void:
	_opening_read = opening
	_recovery_result = result
	_unverified_tabs = false
	_read_failures = 0
	_carried_sought = false
	_automatic_refresh_failed = false
	var owed: PackedStringArray = PackedStringArray(_recovery_commands) if opening else PackedStringArray()
	_pressed.clear()
	if not operations.active:
		_recovery_command = ""
	refresh_round += 1
	if not window.visible:
		_recovery_commands.clear()
		_refresh_due_ms = 0
		return
	_recovery_commands.clear()
	if ground_operation:
		_recovery_commands.append(room_query())
	if _equipment_dirty or not model.equipment_known or "equipment" in owed:
		_recovery_commands.append("equipment")
	var now: int = Time.get_ticks_msec()
	if not opening or "inventory" in owed or _carried_cut or char_items.carried_wanted() or char_items.carried_given_up() or stale(model.inventory_ms, now):
		_recovery_commands.append("inventory")
	if opening and (_ground_dirty or stale(_ground_ms, now) or room_query() in owed):
		_recovery_commands.append(room_query())
	if not _relook.is_empty():
		_recovery_commands.append("@containers")
	if opening:
		_pressed.assign(_recovery_commands)
		_pressed.erase("@containers")
	_recovery_retry_ms = Time.get_ticks_msec() + (0 if ground_operation else REFRESH_DELAY_MS)
	_refresh_due_ms = 0

func read_again(command: String, why: String) -> void:
	if not window.visible:
		return
	_pressed.erase(command)
	_read_failures += 1
	if _read_failures >= 3:
		_automatic_refresh_failed = true
		_recovery_commands.clear()
		_refresh_due_ms = 0
		window.say("Refresh paused after three failed reads. Reopen Inventory to try again.", HudStyle.ink(null, &"warning"))
		return
	if _recovery_commands.is_empty() or _recovery_commands[0] != command:
		_recovery_commands.erase(command)
		_recovery_commands.push_front(command)
	_recovery_retry_ms = Time.get_ticks_msec() + ASK_GAP_MS
	window.say("Refresh waits: %s It goes again at the next quiet moment." % why, HudStyle.ink(null, &"warning"))

func invalidate_tab(tab_id: String) -> void:
	var tab: Dictionary = model.tab_of(tab_id)
	if tab.get("source") == "room" and room_contents != null:
		room_contents.looked.erase(int(tab.index))
	model.invalidate_contents(tab_id)

func finish_container_checks() -> void:
	_recovery_commands.erase("@containers")
	if _unverified_tabs:
		window.say("Container contents unconfirmed. Look inside again.", HudStyle.ink(null, &"warning"))
	elif _recovery_commands.is_empty():
		say_refreshed()

func marked_look(tab_id: String, target: String, by_player: bool, by_press: bool = false) -> bool:
	if not confirmed_mode or operations.active or ctx == null or not may_send() or not (by_press or may_speak()):
		return false
	var reader: QuietRead = ctx.session.quiet
	if reader == null or reader.quiet < 5 or model.tab_of(tab_id).get("source") == "listing":
		return false
	var command: String = container_query(target)
	var ticket: Dictionary = {"tab": tab_id, "target": target, "room": _room_key, "listed": false}
	if not reader.ask_container(command, container_reply.bind(ticket), self, by_player, by_press):
		return false
	ticket["id"] = reader.out.id
	ticket["link"] = ctx.session.link
	if ticket.link != null:
		ticket.link.hold_dialog(ticket.id, "container", target)
	_marked_look = ticket
	_inspect_action = true
	_operation_echo = by_player
	_operation_pressed = by_press or by_player
	_operation_mutates = false
	sent.append(command)
	operations.track_read(command)
	return true

func container_reply(reply: Dictionary, ticket: Dictionary) -> void:
	var owned: bool = is_same(ticket, _marked_look) and operations.active
	var tab: String = ticket.tab
	var current: bool = owned and ticket.room == _room_key and model.container_target(tab) == ticket.target
	if is_instance_valid(ticket.link):
		ticket.link.finish_dialog(ticket.id, current and reply.get("text") == operations.command and reply.get("processed") == true
			and reply.get("complete") == true and reply.get("status") == "done")
	if not owned:
		return
	if current and model.tab_of(tab).get("source") == "room":
		refresh_room_tabs()
	if current and ticket.listed and reply.get("text") == operations.command and reply.get("processed") == true \
			and reply.get("complete") == true and reply.get("status") == "done":
		operations.finish("observed", "")
		return
	if current:
		doubt_tab(tab)
		refresh_if_open()
	var message: String = "Container contents unconfirmed. Look inside again."
	if reply.get("processed") == true:
		message = "MUME processed the examination. Contents unconfirmed."
	operations.finish("unknown", message)

func doubt_tab(tab_id: String) -> void:
	var contents: Dictionary = model.contents_of(tab_id)
	if not contents.is_empty() and not contents.get("closed", false):
		contents["complete"] = false
	var tab: Dictionary = model.tab_of(tab_id)
	if room_contents != null and tab.get("source") == "room":
		var looked: Dictionary = room_contents.looked_into(int(tab.index))
		if not looked.is_empty():
			looked["complete"] = false

func check_next_container() -> bool:
	while not _relook.is_empty():
		var tab_id: String = window.shown_tab if window.shown_tab in _relook else _relook[0]
		var selector: String = model.container_target(tab_id)
		if selector.is_empty() or model.tab_of(tab_id).get("source") == "listing":
			_unverified_tabs = true
			_relook.erase(tab_id)
			continue
		_checking_tab = tab_id
		_recovery_command = "@containers"
		doubt_tab(tab_id)
		refresh_if_open()
		if marked_look(tab_id, selector, false):
			return true
		if model.tab_of(tab_id).get("source") != "room":
			model.expect_look(tab_id)
		if read(container_query(selector)):
			return true
		doubt_tab(tab_id)
		_recovery_command = ""
		_checking_tab = ""
		return false
	finish_container_checks()
	return false

func request_recovery() -> bool:
	if not window.visible or not _external_item_commands.is_empty() or _recovery_commands.is_empty() or operations.active or not may_recover() or choosing_items() or Time.get_ticks_msec() < _recovery_retry_ms:
		return false
	if _recovery_commands[0] == "@containers":
		return check_next_container()
	if _recovery_commands[0] == "inventory":
		return recover_carried()
	if _recovery_command == _recovery_commands[0] and ctx != null and ctx.session.quiet != null and ctx.session.quiet.waiting_for(_recovery_command):
		return false
	_recovery_command = _recovery_commands[0]
	window.say("Refreshing state: " + _recovery_command + "…")
	if read(_recovery_command):
		return true
	_recovery_command = ""
	return false

func recover_carried() -> bool:
	if not _carried_sought:
		_carried_sought = true
		_asked_inventory_ms = Time.get_ticks_msec()
		window.say("Refreshing state: inventory…")
		if not _opening_read:
			char_items.want_carried()
			return true
		char_items.resume_carried()
	if char_items.carried_given_up():
		_recovery_commands.clear()
		_automatic_refresh_failed = true
		window.say(char_items.carried_note(), HudStyle.ink(null, &"warning"))
	elif _opening_read and (not char_items.carried_asked() or pressed_is_waiting("inventory")):
		_recovery_retry_ms = Time.get_ticks_msec() + ASK_GAP_MS
		var sent: bool = char_items.ask_carried(self, true, pressed("inventory"))
		if sent:
			_pressed.erase("inventory")
		return sent
	return false

func pressed_is_waiting(command: String) -> bool:
	return pressed(command) and ctx.session.quiet != null and ctx.session.quiet.holds(command)

func carried_listed() -> void:
	if char_items.carried_doubted or "inventory" not in _recovery_commands:
		return
	_recovery_commands.erase("inventory")
	_recovery_retry_ms = Time.get_ticks_msec()
	if _recovery_commands.is_empty():
		say_refreshed()

func say_refreshed() -> void:
	var arrived: bool = _get_carried >= 0 and carried_count() > _get_carried
	_get_carried = -1
	window.say(("State refreshed. " + ("" if arrived else _recovery_result)).strip_edges())

func carried_count() -> int:
	var total: int = 0
	for item: Dictionary in model.inventory:
		total += int(item.get("count", 1))
	return total

func held_words(source: Dictionary, target: Dictionary = {}) -> String:
	return model.held_note(source, target)

func say_unnamed(otherwise: String, source: Dictionary, target: Dictionary = {}) -> void:
	var held: String = held_words(source, target)
	window.say(held if not held.is_empty() else otherwise, HudStyle.ink(null, &"warning"))

func may_take_turn(command: String, by_press: bool = false) -> bool:
	var reader: QuietRead = ctx.session.quiet
	return by_press or (_opening_read and command in _recovery_commands) or (not reader.reading() and reader.settled())

func answers_refresh(command: String, asked_in: int) -> bool:
	return command in _recovery_commands and (_opening_read or asked_in == refresh_round)

func read_equipment(by_press: bool) -> bool:
	var reader: QuietRead = ctx.session.quiet
	if (reader.waiting_for("equipment") and not (by_press and reader.holds("equipment"))) or not may_take_turn("equipment", by_press):
		return false
	var prior: int = char_items.equipment_received
	if reader.ask("equipment", equipment_reply.bind(prior, refresh_round), AutoCommands.SOURCE_INVENTORY, "", false, self, Callable(), "inventory" not in _recovery_commands, by_press) != QuietRead.Way.QUIET:
		return false
	_asked_equipment_ms = Time.get_ticks_msec()
	return true

func equipment_reply(reply: Dictionary, prior: int, asked_in: int) -> void:
	if not window.visible or reply.get("status") == "stopped":
		return
	var recovery: bool = answers_refresh("equipment", asked_in)
	if _recovery_command == "equipment":
		_recovery_command = ""
	if reply.get("local") == true and reply.get("status") == "refused":
		_equipment_dirty = true
		if recovery:
			_recovery_retry_ms = Time.get_ticks_msec() + ASK_GAP_MS
		return
	if reply.get("status") != "done" or reply.get("complete") != true or char_items.equipment_received <= prior:
		_equipment_dirty = true
		if reply.get("status") == "refused" and reply.get("processed") != true:
			read_again("equipment", str(reply.get("reason", "Busy.")))
			return
		_recovery_commands.clear()
		_automatic_refresh_failed = true
		window.say("Equipment unconfirmed. Reopen Inventory to refresh.", HudStyle.ink(null, &"warning"))
		return
	if recovery:
		_recovery_commands.erase("equipment")
		_recovery_retry_ms = Time.get_ticks_msec()
		if _recovery_commands.is_empty():
			say_refreshed()

func read_room(command: String, by_press: bool) -> bool:
	var reader: QuietRead = ctx.session.quiet
	if operations.active or (reader.waiting_for(command) and not (by_press and reader.holds(command))) or not may_take_turn(command, by_press):
		return false
	var asked: int = Time.get_ticks_msec()
	if reader.ask(command, room_reply.bind(command, asked, refresh_round), AutoCommands.SOURCE_INVENTORY, "", false, self, Callable(), false, by_press) != QuietRead.Way.QUIET:
		return false
	_asked_ground_ms = asked
	return true

func room_reply(reply: Dictionary, command: String, asked: int, asked_in: int) -> void:
	var recovery: bool = answers_refresh(command, asked_in)
	if _recovery_command == command:
		_recovery_command = ""
	if not window.visible:
		return
	var never_left: bool = reply.get("local") == true and reply.get("status") == "refused"
	if _ground_ms < asked and (never_left or QuietRead.unsent_for(reply) in QuietRead.PASSING_REFUSALS):
		if recovery:
			_recovery_retry_ms = Time.get_ticks_msec() + ASK_GAP_MS
		else:
			_ground_dirty = true
		return
	if reply.get("status") == "stopped":
		return
	if reply.get("status") != "done" and _ground_ms < asked:
		read_again(command, str(reply.get("reason", "Busy.")))
		return
	_read_failures = 0
	if recovery and command in _recovery_commands:
		_recovery_commands.erase(command)
		_recovery_retry_ms = Time.get_ticks_msec()
		if _recovery_commands.is_empty() and not _unverified_tabs:
			say_refreshed()

func read(command: String, opening: bool = false) -> bool:
	var by_press: bool = opening or pressed(command)
	if command == "equipment" and ctx != null and ctx.session.quiet != null and ctx.session.quiet.quiet >= 4:
		return read_equipment(by_press)
	if command == room_query() and ctx != null and ctx.session.quiet != null and ctx.session.quiet.quiet >= 1:
		return read_room(command, by_press)
	if ctx == null:
		return dispatch(command, false)
	var sender: Callable = func() -> bool: return dispatch(command, false)
	if by_press:
		var went: bool = ctx.sink().send_pressed_by(command, AutoCommands.SOURCE_INVENTORY, sender)
		if went:
			_operation_pressed = true
		return went
	return ctx.sink().send_auto_by(command, AutoCommands.SOURCE_INVENTORY, sender)

func dispatch(command: String, echo: bool, mutates: bool = false, verify: Callable = Callable()) -> bool:
	if not confirmed_mode:
		send(command, echo)
		return true
	if operations.active:
		return false
	if mutates and command.get_slice(" ", 0) in ["wear", "wield", "hold", "remove"]:
		_equipment_dirty = true
	if command == "equipment":
		_asked_equipment_ms = Time.get_ticks_msec()
	elif command == room_query():
		_asked_ground_ms = Time.get_ticks_msec()
	_operation_echo = echo
	_operation_pressed = echo or pressed(command)
	_operation_mutates = mutates
	_read_command = "" if mutates else command
	return operations.start([func() -> Dictionary: return {"command": command, "verify": verify}])

## Several commands the player asked for at once (a stack's copies): echoed, each confirmed before the next goes where
## the bridge confirms; sent one after another where it does not.
func dispatch_all(commands: Array, verify: Callable = Callable(), carried: bool = false) -> bool:
	if not confirmed_mode:
		for command: Variant in commands:
			send(str(command), true)
		return true
	if operations.active:
		return false
	_equipment_dirty = _equipment_dirty or str(commands[0]).get_slice(" ", 0) in ["wear", "wield", "hold", "remove"]
	_operation_echo = true
	_operation_mutates = true
	var gains: int = char_items.carried_gains if char_items != null else 0
	var steps: Array = []
	for command: Variant in commands:
		var text: String = str(command)
		steps.append(func() -> Dictionary:
			if carried and char_items != null and char_items.carried_gains != gains:
				return {"error": "Something new came into your inventory, so the rest was not moved."}
			return {"command": text, "verify": verify})
	return operations.start(steps)

## The commands that move `amount` copies of the stack a drag started from (`source`: its row, `members` the rows the
## window's Stacked view drew as that one row; FEAT.25 decision 30): one command per copy, as MUME counts nothing but
## coins. Each copy is named by its own place in the listing, from the last to the first, so that every command still
## names what it meant when those before it have moved their copy away; a grouped row's copies all answer to the
## row's own place. [] where the move means nothing.
func commands_for(source: Dictionary, target: Dictionary, members: Array, amount: int) -> Array[String]:
	var result: Array[String] = []
	for copy: Dictionary in copies(source, members, amount):
		var command: String = ""
		if str(target.get("role", "")) == "give":
			command = "give %s %s" % [copy["what"], str(window.give_to.get("word", ""))] if window.give_mode() else ""
		else:
			var from: Dictionary = source.duplicate(true)
			from["index"] = copy["index"]
			command = command_for(from, target)
		if command.is_empty():
			return []
		result.append(command)
	return result

## The copies a stack's move names, at most `amount`, last first: {index (the row), what (how a command names it)}.
func copies(source: Dictionary, members: Array, amount: int) -> Array[Dictionary]:
	var rows: Array = members.duplicate()
	if rows.is_empty():
		rows = [int(source.get("index", -1))]
	rows.sort()
	rows.reverse()
	var role: String = str(source.get("role", ""))
	if role == "inventory" and not model.is_still(source):
		return []
	var list: Array = window.ground_items if role == "ground" else model._list_of(source)
	var result: Array[Dictionary] = []
	for row: Variant in rows:
		var index: int = int(row)
		if index < 0 or index >= list.size():
			continue
		var what: String = ground_target(index) if role == "ground" \
			else SubjectVerbs.item_target(model.contents_of(str(source.get("tab", ""))), index, classifier) if role == "container" \
			else model.selector_of({"role": role, "index": index})
		if what.is_empty():
			return []
		for i: int in range(maxi(1, int((list[index] as Dictionary).get("count", 1)))):
			if result.size() >= amount:
				return result
			result.append({"index": index, "what": what})
	return result

## The Ground row a drag started from, as the window lists it, or {}.
func ground_item(source: Dictionary) -> Dictionary:
	var index: int = int(source.get("index", -1))
	return window.ground_items[index].duplicate(true) if index >= 0 and index < window.ground_items.size() else {}

func reply_matches(event: Dictionary, expected: Dictionary) -> bool:
	for reply: Dictionary in event.get("replies", []):
		if str(reply.get("item", "")).to_lower() == str(expected.get("name", "")).to_lower():
			return true
	return false

func use_item(source: Dictionary) -> bool:
	if not tracked_use or not may_send() or operations.active:
		window.say("Wait for the current operation; Use requires the updated MMapper bridge.", HudStyle.ink(null, &"warning"))
		return false
	if source.get("role") not in ["inventory", "equipment"]:
		return false
	var item: Dictionary = model.item_at(source)
	if item.is_empty() or (source.has("observed_item") and source.observed_item != item):
		window.say("The item changed. Select it again.", HudStyle.ink(null, &"warning"))
		return false
	var selector: String = model.selector_of(source)
	if selector.is_empty():
		say_unnamed("The item changed. Select it again.", source)
		return false
	drop_recovery()
	_queued_look = ""
	window.say("Waiting for MUME’s use response…")
	return dispatch("use " + str(source.role) + "." + selector, true, true)

func item_action(verb: String, source: Dictionary) -> bool:
	if verb not in ["eat", "taste", "drink", "sip", "butcher", "scalp", "cook", "read", "consider", "light", "snuff", "fill", "open", "close", "lock", "unlock",
			"empty", "recite", "whet", "pour_out"]:
		return false
	if not item_actions or not may_send() or operations.active:
		window.say("Wait for the current command; item actions require the updated MMapper bridge.", HudStyle.ink(null, &"warning"))
		return false
	var role: String = str(source.get("role", ""))
	var selector: String = ""
	if role == "ground":
		if not window.can_transfer(source, {"role": "inventory"}, true):
			return false
		selector = command_for(source, {"role": "inventory"}, true).trim_prefix("get ")
	elif role in ["inventory", "equipment"]:
		var item: Dictionary = model.item_at(source)
		if item.is_empty() or not source.has("observed_item") or source.observed_item != item:
			return false
		selector = model.selector_of(source)
	else:
		window.say("Get the item into Inventory first.")
		return false
	if selector.is_empty():
		say_unnamed("The item changed. Select it again.", source)
		return false
	drop_recovery()
	_queued_look = ""
	_delayed_action = verb in ["butcher", "scalp", "cook", "recite", "whet"]
	_ground_operation = role == "ground"
	if verb in ["open", "close", "lock", "unlock"]:
		var tab_id: String = model.tab_for(role, int(source.get("index", -1)))
		if not tab_id.is_empty() and tab_id not in _relook:
			_relook.append(tab_id)
	var mutates: bool = verb not in ["read", "consider"]
	_inspect_action = not mutates
	var named: String = ("room" if role == "ground" else role) + "." + selector
	match verb:
		"pour_out":
			return dispatch("pour %s out" % named, true, true)
		"whet":
			return dispatch("whet", true, true)
	return dispatch(verb + " " + named, true, mutates)

## Resolve only a current observed item. No free-form command fragments enter pouring.
func liquid_selector(source: Dictionary) -> String:
	var role: String = str(source.get("role", ""))
	if role == "ground":
		if not window.can_transfer(source, {"role": "inventory"}, true):
			return ""
		return "room." + command_for(source, {"role": "inventory"}, true).trim_prefix("get ")
	if role not in ["inventory", "equipment"]:
		return ""
	var item: Dictionary = model.item_at(source)
	if item.is_empty() or not source.has("observed_item") or source.observed_item != item:
		return ""
	var word: String = model.selector_of(source)
	return role + "." + word if not word.is_empty() else ""

func pour_liquid(source: Dictionary, destination: Dictionary, room_water: bool = false) -> bool:
	if not pour_actions or not may_send() or operations.active:
		window.say("Wait for the current command; pouring requires the updated MMapper bridge.", HudStyle.ink(null, &"warning"))
		return false
	var into: String = liquid_selector(destination)
	var from: String = "water" if room_water else liquid_selector(source)
	if into.is_empty() or from.is_empty() or from == into:
		say_unnamed("The source or destination changed. Select it again.", source, destination)
		return false
	drop_recovery()
	_relook.clear()
	return dispatch("pour " + from + " " + into, true, true)

## Bulk retrieval is explicit; dragging a stack still retrieves one item.
func get_all(tab_id: String, keyword: String = "") -> bool:
	# The player's move: it goes in a fight too (decision 4), as a drag does.
	if not confirmed_mode or not may_send() or operations.active:
		return false
	var into: String = model.container_target(tab_id)
	if into.is_empty():
		say_unnamed("The container changed. Select it again.", {"role": "container", "tab": tab_id})
		return false
	if bool(model.contents_of(tab_id).get("closed", false)) or model.contents_of(tab_id).get("complete", true) == false:
		return false
	var word: String = keyword.strip_edges().to_lower()
	if not word.is_empty():
		# One keyword or an explicit hyphenated conjunction; reject command separators.
		if WordLists.compiled("^[a-z][a-z0-9]*(?:-[a-z][a-z0-9]*)*$").search(word) == null:
			window.say("Enter one keyword, such as flask, or keywords joined with hyphens.", HudStyle.ink(null, &"warning"))
			return false
	return perform(SubjectVerbs.get_all_from(into, word), {"role": "container", "tab": tab_id}, {"role": "inventory"})

func run_custom(text: String, source: Dictionary) -> bool:
	var line: String = text.strip_edges()
	if line.is_empty() or ctx == null or not may_send():
		return false
	if "$item" in line:
		var selector: String = model.selector_of(source) if str(source.get("role", "")) != "ground" else command_for(source, {"role": "inventory"}, true).trim_prefix("get ")
		if selector.is_empty():
			say_unnamed("Select an item first: $item names it.", source)
			return false
		line = line.replace("$item", selector)
	ctx.commands.run(line)
	return true

func cancel_operation() -> void:
	operations.cancel()

func open_container(tab_id: String) -> bool:
	if not confirmed_mode:
		return false
	var into: String = model.container_target(tab_id)
	if into.is_empty():
		say_unnamed("The container changed. Select it again.", {"role": "container", "tab": tab_id})
		return false
	return perform("open " + into, {"role": "container", "tab": tab_id})

func send(text: String, echo: bool) -> void:
	sent.append(text)
	ctx.commands.send_to_mume(text, echo)

## Keeps a game line MMapper could not read, which followed `command`, for teaching MMapper (decision 15): in
## memory and, unless the tests turned it off, at the end of UNREAD_PATH.
func note_unread(command: String, text: String) -> void:
	if text.strip_edges().is_empty():
		return
	unread_lines.append({"command": command, "text": text})
	while unread_lines.size() > UNREAD_KEPT:
		unread_lines.pop_front()
	if keep_unread_file:
		UnreadLines.keep(command, text)

## MUME answered a wear, remove, get, put, drop or give: the window follows at once, and a refusal
## is said in its status line.
func on_command_observed(event: Dictionary) -> void:
	if not _marked_look.is_empty() and str(event.get("command", "")) == operations.command:
		return
	var owned: bool = operations.active
	var id: String = str(event.get("id", ""))
	if owned and event.get("status") == "pending" and carried_asked_beside(str(event.get("command", ""))):
		if not id.is_empty():
			_external_item_commands[id] = true
		return
	if event.get("status") == "pending":
		var our_pending: bool = owned and operations.bridge_id.is_empty() and str(event.get("command", "")).to_lower() == operations.command.to_lower()
		if not our_pending and not id.is_empty():
			_external_item_commands[id] = true
	else:
		_external_item_commands.erase(id)
	if not owned and event.get("status") == "pending":
		_external_ground_pending = false
	operations.observe(event)
	# Typed get/drop commands use the same fast path, but only once their prompt outcome
	# arrives. An item line alone must not cause a refresh to overlap the command.
	if not owned and _external_ground_pending and event.get("status") != "pending" and event.get("action") in ["get", "drop"]:
		_external_ground_pending = false
		schedule_recovery("Ground operation finished.", true)
	press_waiting()

func carried_asked_beside(command: String) -> bool:
	return command == "inventory" and operations.command != "inventory" and char_items != null and char_items.carried_asked()

func report(text: String, refused: bool) -> void:
	window.feedback.add(text, ItemFeedback.REFUSED if refused else ItemFeedback.INFO)

func report_closed(tab_id: String) -> void:
	var tab: Dictionary = model.tab_of(tab_id)
	if not tab.is_empty():
		window.feedback.add("%s is closed." % window.tab_title(tab), ItemFeedback.CLOSED, tab_id)

func open_closed_container(tab_id: String) -> void:
	open_container(tab_id)

func on_item_event(event: Dictionary) -> void:
	var action: String = str(event.get("action", ""))
	report(str(event.get("text", "")), action == "refused")
	if action == "receive":
		if not _giving.is_empty():
			_giving["back"] = (str(_giving.get("back", "")) + " " + str(event.get("text", ""))).strip_edges()
		elif window.give_mode() and window.give_receipt.state == ActionReceipt.DONE:
			window.give_receipt.done(window.give_receipt.text + " " + str(event.get("text", "")))
		window.say(str(event.get("text", "")))
		model.confirm(event)
		refresh_if_open()
		return
	var ground_change: bool = action == "drop" or (action == "get" and str(event.get("container", "") if event.get("container") != null else "").is_empty())
	if confirmed_mode and ground_change and not operations.active:
		_external_ground_pending = true
	if action in ["get", "drop", "refused"]:
		_ground_dirty = true
		_refresh_due_ms = Time.get_ticks_msec() + REFRESH_DELAY_MS
	if action == "refused":
		window.say(str(event.get("text", "")), HudStyle.ink(null, &"warning"))
		return
	if confirmed_mode:
		_last_command_ms = Time.get_ticks_msec()
		_refresh_due_ms = _last_command_ms + REFRESH_DELAY_MS
		if action in ["wear", "remove", "wield", "hold", "light"]:
			_equipment_dirty = true
		if classifier.classify(str(event.get("item", ""))).container:
			model.contents.clear()
		else:
			var container_name: String = str(event.get("container", "") if event.get("container") != null else "")
			if not container_name.is_empty():
				for tab: Dictionary in model.tabs:
					if classifier.answers(container_name, str(tab.keyword)):
						invalidate_tab(str(tab.id))
						if tab.id not in _relook:
							_relook.append(tab.id)
		if not operations.active:
			schedule_recovery("Item state changed outside this inventory operation.")
	model.confirm(event)
	ask_what_moved()
	refresh_if_open()

func ask_what_moved() -> void:
	for tab: Dictionary in model.tabs:
		if tab.id not in _relook and model.contents_unsure(str(tab.id)):
			_relook.append(str(tab.id))
	var worn_unsure: bool = model.worn_unsure()
	_equipment_dirty = _equipment_dirty or worn_unsure
	if not confirmed_mode and (worn_unsure or not _relook.is_empty()):
		_last_command_ms = Time.get_ticks_msec()
		_refresh_due_ms = _last_command_ms + REFRESH_DELAY_MS

func send_queued_gift(source: Dictionary, target: Dictionary) -> void:
	var person: Dictionary = target.to
	if window.can_transfer(source, target):
		var command: String = command_for(source, target)
		if began_giving(perform(command, source, target), str(source.get("name", "it")), [command], person):
			return
	var words: String = "Not sent: %s is no longer here." % str(person.get("name", "")) if present_word(person).is_empty() \
		else "Not sent: the item changed. Select it again."
	window.give_receipt.dropped(words)
	say_unnamed(words, source)

## The window's one line about whether it can act.
func refresh_status() -> void:
	var why: String = ctx.sink().refusal() if ctx != null else CommandSink.NOT_CONNECTED
	if why == CommandSink.NOT_CONNECTED:
		window.say(OFFLINE)
	elif why == CommandSink.OBSERVING:
		window.say(OBSERVING, HudStyle.ink(null, &"warning"))
	elif window.status.text == OBSERVING or window.status.text == OFFLINE:
		window.say("")

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.inventory")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.inventory")

func process_frame_work(_delta: float) -> void:
	if ctx == null:
		return
	trace_filled()
	window.show_operation(operations.active, maxi(0, operations.steps_total - operations.steps_done - 1))
	if operations.active and not may_send():
		operations.cancel("Session unavailable; remaining commands cancelled.")
	elif operations.active and not _operation_mutates and not _operation_pressed and ctx.session.gate.fight_in_room():
		operations.cancel("Fighting: the window's refresh waits.")
	if not window.visible or not _external_item_commands.is_empty():
		return
	if not operations.active and not _queued_move.is_empty():
		var queued: Dictionary = _queued_move
		_queued_move = {}
		drop_recovery()
		_recovery_command = ""
		var source: Dictionary = queued.source
		source["kind"] = "mume_item"
		model.revert()
		if str(queued.target.get("role", "")) == "give":
			send_queued_gift(source, queued.target)
		elif window.can_transfer(source, queued.target):
			var wanted: int = TypedRead.int_of(queued, "copies", 1)
			if wanted > 1:
				window.move_copies(source, queued.target, wanted)
			else:
				perform(command_for(source, window.command_target(queued.target)), source, queued.target)
		else:
			say_unnamed("The selected item changed during refresh. Select it again.", source, queued.target)
	elif not operations.active and not _queued_look.is_empty() and (_queued_look_source.is_empty() or (may_press() and not reader_busy())):
		var tab_id: String = _queued_look
		_queued_look = ""
		if _queued_look_source.is_empty() or (window.shown_tab == tab_id and model.contents_of(tab_id).is_empty()):
			look_in(tab_id, _queued_look_source)
		window.update_storage_note()
	elif confirmed_mode and not _recovery_commands.is_empty():
		request_recovery()
	if window.visible:
		window.show_shop(keeper_here())
		var busy: bool = operations.active or not _recovery_commands.is_empty()
		window.bulk_button.disabled = busy or bool(model.contents_of(window.shown_tab).get("closed", false)) or model.contents_of(window.shown_tab).get("complete", true) == false
		window.look_button.disabled = busy
		refresh_status()
		if _refresh_due_ms == 0:
			poll_visible(IoQueue.idle_ms())
		else:
			refresh_scheduled(Time.get_ticks_msec())

func refresh_scheduled(now: int) -> void:
	if _refresh_due_ms == 0 or now < _refresh_due_ms:
		return
	var scheduled_ms: int = _refresh_due_ms - REFRESH_DELAY_MS
	if now - scheduled_ms >= REFRESH_KEPT_MS:
		_refresh_due_ms = 0
		return
	if operations.active:
		return
	request_fresh()
	var waiting: bool = ((_equipment_dirty or not model.equipment_known) and _asked_equipment_ms < _last_command_ms) \
		or (stale(model.inventory_ms, now) and _asked_inventory_ms < _last_command_ms) or not _relook.is_empty()
	if not waiting:
		_refresh_due_ms = 0

# -- Keys -----------------------------------------------------------------------------------------------

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or ctx == null:
		return
	if ctx.ui.pickers_open():
		return
	if ctx.ui.profile_open():
		return
	if is_open() and DialogStack.keeps_letter(key, bindings, get_viewport()):
		get_viewport().set_input_as_handled()
