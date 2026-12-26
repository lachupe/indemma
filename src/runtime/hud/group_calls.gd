class_name GroupCalls
extends Control

signal told(words: String, colour: String)

const DATA_PATH: String = "res://data/ui/group_calls.json"
const DIRECTIONS: PackedStringArray = ["north", "east", "south", "west", "up", "down"]
const BANNER_SECONDS: float = 4.0
const FADE_SECONDS: float = 0.6
const REPEAT_SECONDS: float = 1.5
## What a call may be at most, in words.
const MOST_WORDS: int = 4
## A window title's size, bold (FEAT.235: the named sizes; HERO is the start screen's alone).
const BANNER_SIZE: int = HudStyle.WINDOW_SIZE
const LINE_SIZE: int = HudStyle.BODY_SIZE
## Between the band and the banner, and between the "Calls" button and its list.
const LIFT: float = 6.0
const CALLS_TEXT: String = "Calls"
const WHICH_WAY: String = "Which way?"
## The speech tags and GMCP channels that are read; a narrate, a song, a prayer are not.
const TAGS: PackedStringArray = ["say", "tell", "emote", "yell", "shout", "group", "gtell"]
const CHANNELS_LEFT_OUT: PackedStringArray = ["narrates", "narrate", "tales", "songs", "prayers"]
var hud: Hud
var bindings: InputBindings
var group: GroupState
## Sends a command to MUME, saying whether it went (the explorer's send_to_mume).
var send: Callable
var gate: SessionGate
## Seconds from anywhere; a test sets it.
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0

var via: String = "emote says : {text}"
var calls: Array[Dictionary] = []
var fillers: PackedStringArray = []
## A word a call is heard by -> [the call's id, the word the banner shows].
var heard_by: Dictionary[String, Array] = {}

## The list of calls over the "Calls" button.
var list := PanelContainer.new()
var rows := VBoxContainer.new()
var ways := HBoxContainer.new()
var which := HudStyle.label(WHICH_WAY, HudStyle.TINY_SIZE, &"text_dim")
var buttons: Dictionary[String, Button] = {}
var way_buttons: Dictionary[String, Button] = {}
## The control the list stands over (#calls: the fight bar), or null.
var anchor: Control
## The call waiting for its direction, or "".
var armed: String = ""

var shown := VBoxContainer.new()
var banner := HudStyle.text("", BANNER_SIZE, &"warning")
var line := HudStyle.text("", LINE_SIZE, &"warning")
var banner_until: float = -INF
var line_until: float = -INF
## "speaker|call|direction" -> when it was last shown.
var _recent: Dictionary[String, float] = {}
var offers := RescueOffers.new()
var _hints: String = ""

func _init() -> void:
	name = "GroupCalls"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	load_calls()
	shown.name = "Heard"
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown.add_theme_constant_override("separation", 0)
	shown.alignment = BoxContainer.ALIGNMENT_END
	for label: Label in [banner, line]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_constant_override("outline_size", 5 if label == banner else 4)
		label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.75))
		label.visible = false
		shown.add_child(label)
	banner.name = "Banner"
	HudStyle.embolden(banner)
	line.name = "Line"
	add_child(shown)
	list.name = "CallList"
	list.add_theme_stylebox_override("panel", HudStyle.soft_panel(&"surface_dense", HudStyle.ROUND, 6.0, 6.0))
	list.mouse_filter = Control.MOUSE_FILTER_STOP
	list.visible = false
	rows.add_theme_constant_override("separation", 3)
	list.add_child(rows)
	add_child(list)
	build_list()

# -- The data --------------------------------------------------------------------------------------

## The file's calls, or none where it cannot be read.
static func read_data() -> Dictionary:
	if not FileAccess.file_exists(DATA_PATH):
		return {}
	var parsed: Variant = JsonFile.read(DATA_PATH)
	return parsed if parsed is Dictionary else {}

func load_calls() -> void:
	var data: Dictionary = read_data()
	via = str(data.get("via", via))
	fillers = PackedStringArray()
	for word: Variant in data.get("fillers", []):
		fillers.append(str(word).to_lower())
	calls.clear()
	heard_by.clear()
	for item: Variant in data.get("calls", []):
		if not item is Dictionary or str((item as Dictionary).get("id", "")).is_empty():
			continue
		var call: Dictionary = (item as Dictionary).duplicate(true)
		calls.append(call)
		var words: Variant = call.get("hear", {})
		if words is Dictionary:
			for word: Variant in words:
				heard_by[str(word).to_lower()] = [str(call["id"]), str((words as Dictionary)[word])]

func call_of(id: String) -> Dictionary:
	for call: Dictionary in calls:
		if str(call["id"]) == id:
			return call
	return {}

## Whether a call asks for a direction before it is said.
static func wants_direction(call: Dictionary) -> bool:
	return bool(call.get("direction", false))

## The command a call sends: the file's `via`, or the call's own, with its text in it; `direction` where it asks
## for one ("east": {dir} east, {DIR} EAST).
func command_of(id: String, direction: String = "") -> String:
	var call: Dictionary = call_of(id)
	if call.is_empty() or (wants_direction(call) and not direction in DIRECTIONS):
		return ""
	var text: String = str(call.get("text", "")).replace("{dir}", direction).replace("{DIR}", direction.to_upper())
	return str(call.get("via", via)).replace("{text}", text).strip_edges()

# -- Saying one ------------------------------------------------------------------------------------

func bind(table: InputBindings, state: GroupState, sender: Callable, session_gate: SessionGate, router: PackageRouter = null) -> void:
	bindings = table
	group = state
	send = sender
	gate = session_gate
	if router != null:
		listen(router)
	_hints = ""

func playing() -> bool:
	return gate != null and gate.playing()

func now() -> float:
	return float(clock.call())

## A call's key or its button: said at once, or for a call with a direction the list opens with the ways under it
## and nothing is said yet. Says whether a command went.
func press(id: String) -> bool:
	var call: Dictionary = call_of(id)
	if call.is_empty() or not playing():
		return false
	if wants_direction(call):
		arm(id)
		return false
	return say(command_of(id))

## The way for the call that waits for one: said, once. Nothing with no call waiting.
func choose(direction: String) -> bool:
	if armed.is_empty() or not direction in DIRECTIONS or not playing():
		return false
	return say(command_of(armed, direction))

func say(command: String) -> bool:
	close()
	if command.is_empty() or not send.is_valid():
		return false
	var went: Variant = send.call(command)
	return went == null or bool(went)

func arm(id: String) -> void:
	armed = id
	open(anchor)

## The list is opened over `over` (#calls: the fight bar), or closed where it stands open.
func toggle(over: Control) -> void:
	if list.visible:
		close()
	else:
		open(over)

func open(over: Control) -> void:
	if over != null:
		anchor = over
	refresh_list()
	list.visible = true
	place_list()

func close() -> void:
	armed = ""
	list.visible = false

func is_open() -> bool:
	return list.visible

func build_list() -> void:
	# Once: the calls are the file's, read before this.
	for call: Dictionary in calls:
		var id: String = str(call["id"])
		var button := Button.new()
		HudStyle.soft_button(button, str(call.get("label", id)))
		button.name = "Call" + id.capitalize()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(func() -> void: press(id))
		rows.add_child(button)
		buttons[id] = button
	which.name = "WhichWay"
	rows.add_child(which)
	ways.name = "Ways"
	ways.add_theme_constant_override("separation", 3)
	for direction: String in DIRECTIONS:
		var button := Button.new()
		HudStyle.soft_button(button, direction.substr(0, 1).to_upper())
		button.name = "Way" + direction.capitalize()
		button.pressed.connect(func() -> void: choose(direction))
		ways.add_child(button)
		way_buttons[direction] = button
	rows.add_child(ways)

## Each call's key before its label, as the fight line writes its own ("F7: FLEE"); the ways while a call waits.
func refresh_list() -> void:
	for id: String in buttons:
		var label: String = str(call_of(id).get("label", id))
		var key: String = bindings.hint(command_of(id)) if bindings != null else ""
		buttons[id].text = label if key.is_empty() else "%s: %s" % [key, label]
		buttons[id].add_theme_color_override("font_color", HudStyle.ink(null, &"title") if id == armed else HudStyle.ink(null, &"text"))
	which.visible = not armed.is_empty()
	ways.visible = not armed.is_empty()
	list.reset_size()

func place_list() -> void:
	list.reset_size()
	var wanted: Vector2 = list.get_combined_minimum_size()
	list.size = wanted
	var screen: Vector2 = hud.screen if hud != null and hud.screen != Vector2.ZERO else (get_viewport_rect().size if is_inside_tree() else Vector2(1600, 900))
	var at := Vector2((screen.x - wanted.x) * 0.5, band_top() - LIFT - wanted.y)
	if anchor != null and is_instance_valid(anchor) and anchor.is_visible_in_tree():
		var over: Rect2 = anchor.get_global_rect()
		at = Vector2(over.position.x, over.position.y - LIFT - wanted.y)
	list.position = Vector2(clampf(at.x, 4.0, maxf(4.0, screen.x - wanted.x - 4.0)), maxf(at.y, 4.0))

## Where the bottom bars begin, or the bottom window where none stand.
func band_top() -> float:
	if hud == null:
		return (get_viewport_rect().size.y if is_inside_tree() else 900.0) * 0.7
	if hud.bars.visible and hud.bars.size.y > 0.0:
		return hud.bars.position.y
	return hud.dock_bottom() - hud.dock_height(hud.screen)

# -- The keys --------------------------------------------------------------------------------------

## While a call waits for its direction the movement keys are its: read ahead of the explorer, which would walk.
## A key bound to #back closes the list.
func _input(event: InputEvent) -> void:
	if not list.visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.is_echo() or bindings == null:
		return
	var command: String = bindings.pad_command(key)
	if command.is_empty():
		command = bindings.command_for(InputBindings.PLAY, key)
	if InputBindings.normal(command) == "#back":
		close()
		get_viewport().set_input_as_handled()
		return
	if armed.is_empty():
		return
	var direction: String = direction_of(command)
	if direction.is_empty():
		return
	# A letter that would be typed into a line being written is the line's.
	var fight: FightKeys = hud.fight_keys() if hud != null else null
	if fight != null and FightKeys.types_a_character(key) and fight.line_busy():
		return
	choose(direction)
	get_viewport().set_input_as_handled()

## The direction a movement key's command names: a bare direction, or #walk's and #ghost's by the compass
## (forward is north); "" for any other command.
static func direction_of(command: String) -> String:
	var words: PackedStringArray = InputBindings.normal(command).split(" ")
	var way: String = words[words.size() - 1] if words.size() <= 2 else ""
	if words.size() == 2 and words[0] not in ["#walk", "#ghost"]:
		return ""
	way = {"forward": "north", "back": "south", "left": "west", "right": "east"}.get(way, way)
	return way if way in DIRECTIONS else ""

# -- Hearing one -----------------------------------------------------------------------------------

## MUME's markup around speech (XmlStream.speech_heard).
func speech(element: Dictionary) -> void:
	if XmlStream.tag(element) in TAGS:
		heard(AnsiText.plain(XmlStream.text(element)))

func channel_text(payload: Dictionary) -> void:
	if str(payload.get("channel", "")).to_lower() in CHANNELS_LEFT_OUT:
		return
	heard(AnsiText.plain(str(payload.get("text", ""))), str(payload.get("talker", "")))

## Reads MMapper.Comm.Group from `router`: a group tell is read from that package alone, not from the speech markup or GMCP
## text (ARCH.8 slice 6).
func listen(router: PackageRouter) -> void:
	router.on(Protocol.MMAPPER_COMM_GROUP, receive_group)

## MMapper.Comm.Group (PackageRouter handler): a message on the group's channel, the speaker already named.
func receive_group(_package: String, payload: Variant) -> void:
	if not payload is Dictionary:
		return
	var fields: Dictionary = payload
	call_heard(str(fields.get("speaker", "")), str(fields.get("text", "")))

## A line of speech: where a member of the group said a call, it is shown. `talker` is who spoke where the line does
## not say. Returns what was understood ({"who", "call", "word", "direction", "leader"}), or empty.
func heard(text: String, talker: String = "") -> Dictionary:
	if group == null or not playing():
		return {}
	var parts: Dictionary = split_line(text)
	var who: String = str(parts.get("who", ""))
	var said: String = str(parts.get("said", ""))
	if parts.is_empty():
		who = talker
		said = text
	elif bool(parts.get("group", false)):
		return {}
	return call_heard(who, said)

func call_heard(who: String, said: String) -> Dictionary:
	if group == null or not playing() or who.is_empty() or GroupState.names_you(who):
		return {}
	var member: int = group.member_called(RoomOccupants.match_name(who))
	var leader: int = group.leader_id()
	var call: Dictionary = understand(said, leader != 0 and member == leader)
	if call.is_empty():
		return {}
	if member == 0 and (not names_one(call) or not offers.ally_here(hud, who)):
		return {}
	call["who"] = GroupFrames.name_of(group.members[member]) if member != 0 else RoomChars.title({"name": RoomOccupants.match_name(who)})
	call["leader"] = leader != 0 and member == leader
	var answer: Reactions.Answer = reactions().answer(reaction_id(call))
	if answer.off:
		return {}
	var key: String = "%s|%s|%s|%s" % [call["who"], call["call"], call["direction"], call["named"]]
	var at: float = now()
	if at - float(_recent.get(key, -INF)) < REPEAT_SECONDS:
		return call
	_recent[key] = at
	show_call(call, answer)
	if names_one(call):
		call["offer"] = offers.asked(hud, who, str(call["named"]), BANNER_SECONDS)
	return call

func reactions() -> Reactions:
	return hud.reactions

static func reaction_id(call: Dictionary) -> String:
	return "call.%s.%s" % [call["call"], "leader" if bool(call["leader"]) else "member"]

func names_one(call: Dictionary) -> bool:
	return bool(call_of(str(call.get("call", ""))).get("names", false))

static func split_line(text: String) -> Dictionary:
	var plain: String = text.strip_edges()
	var open_at: int = plain.find("'")
	var close_at: int = plain.rfind("'")
	if open_at > 0 and close_at > open_at:
		var head: String = plain.substr(0, open_at).strip_edges()
		for verb: String in [LastTeller.TELLS_GROUP, " tells you", " says", " yells", " shouts"]:
			var at: int = head.rfind(verb)
			if at > 0 and at + verb.length() == head.length():
				return {"who": head.substr(0, at), "said": plain.substr(open_at + 1, close_at - open_at - 1), "group": LastTeller.is_group_tell(plain)}
		return {}
	# The emote that speaks: "Kazadoe (K) hallucinates:  DISENGAGE", "Adur says :  all out".
	var colon: int = plain.find(":")
	if colon > 0:
		var head: String = plain.substr(0, colon).strip_edges()
		var name_end: int = head.find(" ")
		if name_end > 0 and head.length() <= 48:
			return {"who": head.substr(0, name_end), "said": plain.substr(colon + 1)}
	return {}

## The direction a word is: "east" for "east" and "e"; "" for any other word.
static func direction_word(word: String) -> String:
	for direction: String in DIRECTIONS:
		if word == direction or word == direction.substr(0, 1):
			return direction
	return ""

func understand(said: String, trusted: bool = false) -> Dictionary:
	var plain: String = said.strip_edges()
	if plain.to_lower().begins_with("group:"):
		plain = plain.substr(6).strip_edges()
	if plain.is_empty() or plain.ends_with("?"):
		return {}
	var words: PackedStringArray = []
	for raw: String in plain.split(" ", false):
		var word: String = raw.lstrip("!.,;:-'\"").rstrip("!.,;:-'\"")
		if not word.is_empty():
			words.append(word)
	if words.is_empty() or words.size() > MOST_WORDS:
		return {}
	var id: String = ""
	var shown_word: String = ""
	var direction: String = ""
	var lettered: bool = false
	var others: PackedStringArray = []
	for given: String in words:
		var word: String = given.to_lower()
		if heard_by.has(word):
			if id.is_empty():
				id = str(heard_by[word][0])
				shown_word = str(heard_by[word][1])
		elif not direction_word(word).is_empty():
			if direction.is_empty():
				direction = direction_word(word)
				lettered = word.length() == 1
		elif not word in fillers:
			others.append(given)
	if not others.is_empty():
		if id.is_empty() or others.size() > 1 or not bool(call_of(id).get("names", false)):
			return {}
		return {"call": id, "word": shown_word, "direction": direction, "named": others[0]}
	if id.is_empty():
		if direction.is_empty() or (lettered and words.size() == 1 and not trusted):
			return {}
		for call: Dictionary in calls:
			if wants_direction(call):
				return {"call": str(call["id"]), "word": str(call.get("heard_alone", "GO")), "direction": direction, "named": ""}
		return {}
	return {"call": id, "word": shown_word, "direction": direction, "named": ""}

static func words_of(call: Dictionary) -> String:
	var said: PackedStringArray = [str(call["word"])]
	for part: String in [str(call.get("named", "")), str(call["direction"])]:
		if not part.is_empty():
			said.append(part)
	return "%s: %s" % [call["who"], " ".join(said)]

func show_call(call: Dictionary, answer: Reactions.Answer) -> void:
	reactions().ring(answer)
	match answer.zone:
		Reactions.BANNER:
			show_banner(words_of(call), answer.colour)
		Reactions.LINE:
			show_line(words_of(call), answer.colour)
		Reactions.NONE:
			pass
		_:
			if hud != null:
				hud.reaction_places.show(answer.zone, words_of(call), answer.colour)

func show_banner(text: String, colour: String = "", duration: float = BANNER_SECONDS, bold: bool = false) -> void:
	told.emit(text, colour)
	banner.text = text
	banner_until = INF if duration <= 0.0 else now() + duration
	paint(banner, colour, bold)
	refresh_shown()

func clear_banner() -> void:
	banner.text = ""
	banner_until = -INF
	refresh_shown()

func show_line(text: String, colour: String = "", duration: float = BANNER_SECONDS, bold: bool = false) -> void:
	told.emit(text, colour)
	line.text = text
	line_until = INF if duration <= 0.0 else now() + duration
	paint(line, colour, bold)
	refresh_shown()

func clear_line() -> void:
	line.text = ""
	line_until = -INF
	refresh_shown()

static func paint(label: Label, colour: String, bold: bool = false) -> void:
	if colour.is_empty():
		HudStyle.tint(label, &"warning")
	else:
		HudStyle.unfollow(label)
		label.add_theme_color_override("font_color", HudStyle.told(colour, HudStyle.ink(label, &"warning")))
	if bold:
		var face := FontVariation.new()
		face.base_font = label.get_theme_default_font()
		face.variation_embolden = 0.55
		label.add_theme_font_override("font", face)
	else:
		label.remove_theme_font_override("font")

## The banner's words while it shows, else "".
func banner_text() -> String:
	return banner.text if now() < banner_until else ""

## The smaller line's words while it shows, else "".
func line_text() -> String:
	return line.text if now() < line_until else ""

func forget() -> void:
	banner_until = -INF
	line_until = -INF
	_recent.clear()
	close()
	refresh_shown()

func refresh_shown() -> void:
	var at: float = now()
	for pair: Array in [[banner, banner_until], [line, line_until]]:
		var label: Label = pair[0]
		var left: float = float(pair[1]) - at
		label.visible = left > 0.0 and playing()
		label.modulate.a = clampf(left / FADE_SECONDS, 0.0, 1.0)
	if not banner.visible and not line.visible:
		return
	var screen: Vector2 = hud.screen if hud != null and hud.screen != Vector2.ZERO else (get_viewport_rect().size if is_inside_tree() else Vector2(1600, 900))
	var span: Vector2 = hud.bottom_span if hud != null and hud.bottom_span != Vector2.ZERO else Vector2(0.0, screen.x)
	var left_edge: float = ceilf(span.x)
	var right_edge: float = floorf(span.y)
	var room: float = maxf(right_edge - left_edge, 0.0)
	for label: Label in [banner, line]:
		if not label.visible:
			label.autowrap_mode = TextServer.AUTOWRAP_OFF
			label.custom_minimum_size.x = 0.0
			continue
		var wraps: bool = ceilf(label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.get_theme_font_size("font_size")).x) > room
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wraps else TextServer.AUTOWRAP_OFF
		label.custom_minimum_size.x = room if wraps else 0.0
		label.reset_size()
	shown.reset_size()
	var wanted: Vector2 = shown.get_combined_minimum_size()
	shown.size = wanted
	shown.position = Vector2(roundf(clampf((screen.x - wanted.x) * 0.5, left_edge, maxf(left_edge, right_edge - wanted.x))), roundf(band_top() - LIFT - wanted.y))

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.group_calls")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.group_calls")

func process_frame_work(_delta: float) -> void:
	offers.tick(hud)
	if banner.visible or line.visible or now() < maxf(banner_until, line_until):
		refresh_shown()
	if not list.visible:
		return
	if not playing():
		close()
		return
	var hints: String = ""
	for id: String in buttons:
		hints += (bindings.hint(command_of(id)) if bindings != null else "") + "|"
	if hints != _hints:
		_hints = hints
		refresh_list()
	place_list()
