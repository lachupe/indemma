extends Node

const WindowScript = preload("res://src/runtime/hud/character_sheet_window.gd")

## MMapper.Char.Item actions that change what is worn, and the figures they put in doubt.
const GEAR_ACTIONS: PackedStringArray = ["wear", "wield", "hold", "remove"]
const GEAR_KEYS: PackedStringArray = ["ob", "db", "pb", "armour", "abilities", "affects", "effects"]
## Actions that change what is carried, which put the burden in doubt.
const CARRY_ACTIONS: PackedStringArray = ["get", "drop", "give", "receive"]
## The figures a new mood changes.
const MOOD_KEYS: PackedStringArray = ["ob", "db", "pb"]
const REOPEN_S: float = 30.0
const REPEAT_S: float = 10.0
const MIN_READ_S: float = 2.0
const SETTLE_S: float = 0.5
const IDLE_MS: int = 300000
const EXTRA_FIELDS: PackedStringArray = ["citizen", "warFame", "playedHours", "ob", "db", "pb", "armour", "wimpy"]
const REDRAW_S: float = 1.0
## The windows of which only one is open at a time: the sheet and the inventory (the user, 2026-10-16:
## "one dialog at a time", wanted, not yet a rule for every dialog).
const DIALOGS: StringName = &"one_dialog"
## The commands asked quietly, and how their Log line names each (FIX.213's "(auto: character sheet)").
const QUIET_SAID: Dictionary = {
	"info": "info",
	"info MMAB unmodified %b": "info MMAB unmodified",
	"info MMAB unaffected %G": "info MMAB unaffected",
	"info MMAB reference %B": "info MMAB reference",
	"change language": "change language",
}

## What is read of the explorer, typed; set by its add_feature() through bind_contexts(), before
## _ready(). Null for a sheet standing on its own, which then shows nothing and sends nothing.
var ctx: Contexts = null
## The key table: the HUD's, or the defaults where there is no HUD (a test's bare explorer).
var bindings: InputBindings:
	get:
		if bindings == null:
			bindings = InputBindings.as_shipped()
		return bindings
var window := WindowScript.new()
var sheet: CharSheet = null
var vitals: CharVitals = null
## What the buttons sent since the explorer started, for the tests.
var sent: Array[String] = []
var _mood: String = ""
var _position: String = ""
var _affects: PackedStringArray = []
var _changed_at: float = -INF
var _needs: Dictionary[String, bool] = {}
var _opening_due: bool = false
var _own_read: CommandPress = null
var _last_attempt: float = -INF
var _background_after: float = -INF
var _next_repeat: float = INF
var _failed: int = 0
var _snapshot: Dictionary[String, int] = {}
var _epoch: int = -1
var _revision: Dictionary[String, int] = {}
var _sent_revision: Dictionary[String, int] = {}
var _wimpy_serial: int = -1
var _since_redraw: float = 0.0

func _init() -> void:
	HeldNodes.own(self)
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
		set_process(vitals != null)
		_affects = affect_names()
		sheet.affects.changed.connect(on_affects)
		sheet.stated.connect(on_stated)
		sheet.changed.connect(func(section: String) -> void:
			if section == "" and sheet.sections.is_empty():
				_changed_at = -INF
				_needs.clear()
				_last_attempt = -INF
				_background_after = -INF
				_failed = 0
				_next_repeat = -INF
				_epoch = -1
			if section in ["stat", "score", "burden", "ability_sets"] and sheet.age(section) < 0.5:
				window.say("")
			refresh_if_open())
	if vitals != null:
		_mood = vitals.mood()
		_position = vitals.position()
		vitals.vitals_changed.connect(on_vitals)
		vitals.status_changed.connect(refresh_if_open)
	var link: MumeLink = ctx.session.link
	if link != null:
		ctx.session.router().on(Protocol.MMAPPER_CHAR_ITEM, on_package)
	var hud: Hud = ctx.ui.hud
	if hud != null:
		bindings = hud.bindings
		hud.add_popup(window)
		DialogStack.join(window, back)
		window.set_meta(DialogStack.KEEPS_LOOK, true)
		hud.menu.windows.add("sheet", "Character sheet", open, close, is_open)
		hud.menu.registry.add_check(&"character.sheet", "Character", "Character sheet", hud.menu.windows.toggle.bind("sheet"), hud.menu.windows.is_open.bind("sheet"), 10, "#window sheet")
	if "--character-sheet" in OS.get_cmdline_user_args():
		call_deferred("open")

# -- Opening and closing ------------------------------------------------------------------------------

func is_open() -> bool:
	return window.visible

func open() -> void:
	if is_inside_tree():
		for other: Node in get_tree().get_nodes_in_group(DIALOGS):
			if other != self and other.has_method("is_open") and other.call("is_open"):
				other.call("close")
	DialogStack.present(window)
	refresh()
	_since_redraw = 0.0
	set_process(true)
	_failed = 0
	if sheet == null:
		return
	var at: float = sheet.now()
	_next_repeat = at + REPEAT_S
	_opening_due = at - sheet.last_info >= REOPEN_S
	if full_due():
		var gate: SessionGate = ctx.session.quiet.gate if ctx.session.quiet != null else null
		var pressed: bool = gate != null and not gate.question_open() and gate.why_not(SessionGate.SEND).is_empty()
		ask(WindowScript.REFRESH, pressed, self)
	elif at - sheet.last_marked >= REOPEN_S:
		_next_repeat = at

func close() -> void:
	_opening_due = false
	window.visible = false
	if ctx != null and ctx.session.quiet != null:
		drop_reads()
	set_process(vitals != null and sheet != null)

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
	window.show_sheet(sheet, vitals, profile, modes)

func refresh_if_open() -> void:
	if window.visible:
		refresh()

func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.character_sheet")
	process_frame_work(delta)
	FrameBudget.end(&"hud.character_sheet")

func process_frame_work(delta: float) -> void:
	_since_redraw += delta
	if _since_redraw >= REDRAW_S:
		_since_redraw = 0.0
		refresh_if_open()
		poll(IoQueue.idle_ms())

func poll(idle_ms: int) -> void:
	if sheet == null or ctx == null or vitals == null or idle_ms >= IDLE_MS:
		return
	var reader: QuietRead = ctx.session.quiet
	if reader == null or not reader.playing:
		_background_after = -INF
		return
	var at: float = sheet.now()
	if _background_after == -INF:
		_background_after = at + REPEAT_S
	if not window.visible and (reader.quiet < 2 or reader.gate == null or not reader.gate.in_game or at < _background_after or at - _last_attempt < REPEAT_S):
		return
	if reader.reading() or not reader.settled() or not reader.gate_open("info") or reader.waiting_for("info"):
		return
	if at - _last_attempt < MIN_READ_S or at - _changed_at < SETTLE_S:
		return
	if not window.visible:
		if vitals.needs_refresh(vitals.now()) and reader.can_poll_info():
			reader.ask("info", on_background, AutoCommands.SOURCE_CHARACTER_SHEET, "info", false, self, snapshot)
		return
	if _failed >= 2:
		return
	var due: bool = not _needs.is_empty()
	if full_due() or sheet.last_info == -INF or (due and reader.quiet < 2):
		ask(WindowScript.REFRESH, false, self)
		return
	if reader.quiet < 2 or (not due and (at < _next_repeat or (sheet.last_marked != -INF and at - sheet.last_bonuses < REPEAT_S))):
		return
	if reader.can_poll_info():
		reader.ask("info", on_marked, AutoCommands.SOURCE_CHARACTER_SHEET, "info", false, self, snapshot)

func on_background(reply: Dictionary) -> void:
	if _epoch != vitals.character_epoch or reply.get("status") == "stopped":
		return
	var prior: int = _failed
	on_marked(reply)
	_failed = prior
	var fields: Variant = reply.get("sheet")
	var answered: bool = reply.get("status") == "done" and reply.get("complete") == true and fields is Dictionary and (fields.has_all(["hp", "maxhp"]) or fields.has_all(["mp", "maxmp"]))
	_background_after = sheet.now() + (REPEAT_S if answered or QuietRead.unsent_for(reply) == QuietRead.FIGHT else 60.0)

func snapshot() -> void:
	_sent_revision = _revision.duplicate()
	_last_attempt = sheet.now()
	_snapshot = vitals.pool_updates.duplicate()
	_epoch = vitals.character_epoch
	_wimpy_serial = sheet.wimpy_serial

func on_marked(reply: Dictionary) -> void:
	if _epoch != vitals.character_epoch or reply.get("status") == "stopped" or QuietRead.unsent_for(reply) == QuietRead.FIGHT:
		return
	if reply.get("status") != "done" or reply.get("complete") != true or not reply.get("sheet") is Dictionary:
		_failed += 1
		return
	var fields: Dictionary = reply["sheet"]
	if fields.is_empty():
		_failed += 1
		return
	var updates: Dictionary = {}
	for key: String in EXTRA_FIELDS:
		if not fields.has(key):
			continue
		if key == "wimpy" and sheet.wimpy_serial != _wimpy_serial:
			continue
		if _sent_revision.get(key) != _revision.get(key):
			continue
		updates[key] = fields[key]
	sheet.last_marked = sheet.now()
	_next_repeat = sheet.last_marked + REPEAT_S
	if not updates.is_empty():
		sheet.receive(Protocol.MMAPPER_CHAR_SCORE, updates)
	vitals.apply_marked_vitals(fields, _snapshot)
	_failed = 0 if _needs.is_empty() else _failed + 1

func full_due() -> bool:
	return _opening_due or _needs.has("burden") or _needs.has("abilities") or _needs.has("effects")

func on_stated(part: String, keys: Array, full: bool) -> void:
	var owed: bool = not _needs.is_empty()
	if part == "burden" and keys.has("pounds"):
		_needs.erase("burden")
	for key: String in keys:
		if key in EXTRA_FIELDS:
			_revision[key] = int(_revision.get(key, 0)) + 1
		if key != "burden":
			_needs.erase(key)
	if full:
		_opening_due = false
		_next_repeat = sheet.now() + REPEAT_S
	if not _opening_due and _needs.is_empty() and (full or owed) and sheet.last_info != -INF:
		_failed = 0
		if ctx.session.quiet != null and ctx.session.quiet.holds("info"):
			drop_reads()

func drop_reads() -> void:
	if _own_read != null:
		window.unfollow(WindowScript.REFRESH, _own_read)
		_own_read = null
	ctx.session.quiet.cancel_pending(self)

func on_full_reply(reply: Dictionary) -> void:
	if reply.get("status") == "stopped" or QuietRead.unsent_for(reply) == QuietRead.FIGHT:
		return
	if reply.get("status") != "done" or reply.get("complete") != true or sheet.last_info < _last_attempt or not _needs.is_empty():
		_failed += 1
		return
	_failed = 0
	_last_attempt = sheet.now()
	_next_repeat = _last_attempt if sheet.last_marked == -INF else _last_attempt + REPEAT_S

func invalidate(full: bool) -> void:
	_changed_at = sheet.now()
	for key: String in GEAR_KEYS if full else MOOD_KEYS:
		if key != "affects":
			_needs[key] = true
			_revision[key] = int(_revision.get(key, 0)) + 1
	sheet.mark_stale("", GEAR_KEYS if full else MOOD_KEYS)

func affect_names() -> PackedStringArray:
	var names: PackedStringArray = []
	for entry: Dictionary in sheet.affects.list():
		names.append(str(entry["name"]))
	names.sort()
	return names

func on_affects() -> void:
	var names: PackedStringArray = affect_names()
	if names != _affects:
		_affects = names
		if sheet.affects.known:
			invalidate(true)

# -- What makes the figures doubtful --------------------------------------------------------------

func on_package(_package: String, payload: Variant) -> void:
	if not payload is Dictionary or sheet == null:
		return
	var action: String = str((payload as Dictionary).get("action", ""))
	if action in GEAR_ACTIONS:
		invalidate(true)
	elif action in CARRY_ACTIONS:
		sheet.mark_stale("burden")
		_needs["burden"] = true
		_changed_at = sheet.now()

func on_vitals() -> void:
	var mood: String = vitals.mood()
	var position: String = vitals.position()
	var posture: bool = not position.is_empty() and not _position.is_empty() and position != _position
	if sheet != null and (posture or (not mood.is_empty() and not _mood.is_empty() and mood != _mood)):
		invalidate(false)
	_position = position
	_mood = mood
	refresh_if_open()

# -- Speaking to MUME -----------------------------------------------------------------------------

func ask(command: String, by_player: bool = true, cancels_with: Node = null) -> void:
	if not QUIET_SAID.has(command):
		var refusal: String = "MUME is not connected here." if ctx == null else ctx.session.gate.why_not(SessionGate.SEND)
		if not refusal.is_empty():
			window.say("Not sent: %s" % refusal)
			return
		var press: CommandPress = CommandPress.during(ctx.commands.send_to_mume.bind(command), "sheet")
		if not press.went:
			window.say("Not sent: %s" % ctx.sink().refusal())
			return
		sent.append(command)
		window.say("Sent `%s`. The sheet follows MUME's reply." % command)
		window.follow(command, press)
		return
	var reader: QuietRead = ctx.session.quiet if ctx != null else null
	var way: QuietRead.Way = QuietRead.Way.NONE
	var read: CommandPress = CommandPress.of_read(command)
	if reader != null:
		way = reader.ask(command, func(reply: Dictionary) -> void:
			read.reply(reply)
			if command == WindowScript.REFRESH:
				on_full_reply(reply), AutoCommands.SOURCE_CHARACTER_SHEET, QUIET_SAID[command], by_player, cancels_with)
		if way != QuietRead.Way.NONE and command == WindowScript.REFRESH:
			_last_attempt = sheet.now()
	if way == QuietRead.Way.NONE:
		window.say("Not asked: %s" % not_asked_words())
		return
	sent.append(command)
	if way == QuietRead.Way.HELD:
		window.say("`%s` is waiting for a safe moment." % QUIET_SAID[command])
		return
	window.follow(command, read)
	if cancels_with == self and command == WindowScript.REFRESH:
		_own_read = read
	window.say("Asked MUME for `%s`; the sheet follows its reply." % QUIET_SAID[command])

func not_asked_words() -> String:
	var refusal: String = ctx.sink().refusal() if ctx != null else CommandSink.NOT_CONNECTED
	return refusal if not refusal.is_empty() else "another request is still waiting for its answer."

# -- Keys -----------------------------------------------------------------------------------------------

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or ctx == null:
		return
	if ctx.ui.pickers_open():
		return
	if ctx.ui.profile_open():
		return
	if not is_open():
		return
	if bindings.is_bound_to(key, "#back"):
		back()
		get_viewport().set_input_as_handled()
		return
	if DialogStack.keeps_letter(key, bindings, get_viewport()):
		get_viewport().set_input_as_handled()
