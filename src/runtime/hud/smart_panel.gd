class_name SmartPanel
extends Node

const NOT_YET_TEXT: String = "%s: not yet · a right click arms it"
const WAITING_ALPHA: float = 0.45
const NOT_YET_ALPHA: float = 0.62
const AWAIT_SECONDS: float = 5.0
const WAITS: Dictionary[String, float] = {"flee": 1.5, "fight": 1.0}
const WOUNDED: PackedStringArray = ["wounded", "bad", "awful", "dying"]
const POSTURES: PackedStringArray = ["wake", "stand", "rest", "ride", "lead"]
const WARM := Color(0.93, 0.66, 0.36)

var hud: Hud
var targets: TargetState
var target: TargetBar
var orders: OrderBar
var doors: DoorRow
var group: GroupState
var send: Callable
var gate: SessionGate
var model: ActionModel
var wanted: bool = true

var offers: Array[Dictionary] = []
var shown_large: Dictionary = {}
var shown_alts: Array[Dictionary] = []
var pending: Dictionary = {}
var sends: int = 0
var _used: bool = false
var _rows: Array[ActionButtons] = []
var _ranked: String = ""

func _init() -> void:
	name = "SmartPanel"

func bind(on: Hud, source: TargetState, sender: Callable, session_gate: SessionGate, group_state: GroupState = null) -> void:
	hud = on
	targets = source
	send = sender
	gate = session_gate
	group = group_state
	target = on.target if on != null else null
	orders = on.orders if on != null else null
	doors = on.doors if on != null else null
	if target != null and not target.flee.gui_input.is_connected(on_band_input):
		target.flee.gui_input.connect(on_band_input.bind("flee"))
		target.buffer.gui_input.connect(on_band_input.bind("rescue"))
		target.save.gui_input.connect(on_band_input.bind("rescue"))
	if orders != null and orders.buttons.has("assist") and not orders.buttons["assist"].gui_input.is_connected(on_band_input):
		orders.buttons["assist"].gui_input.connect(on_band_input.bind("order.assist"))
	_ranked = ""
	refresh()

func bind_actions(source: ActionModel) -> void:
	model = source
	if model != null and model.ranking.is_empty():
		model.load_ranking()
	_ranked = ""

func live() -> bool:
	return wanted and playing() and model != null

func set_wanted(on: bool) -> void:
	if wanted == on:
		return
	wanted = on
	if not on and model != null:
		for entry: Dictionary in model.armed().duplicate():
			model.disarm(str(entry["key"]), "hidden")
	_ranked = ""
	refresh()

func playing() -> bool:
	return gate != null and gate.playing()

func now() -> float:
	return model.now() if model != null else Time.get_ticks_msec() / 1000.0

func fight_slot() -> Array:
	return hud.fight_keys().slot_entry(1) if hud != null else []

func opponent_of(chars: RoomChars, id: int) -> Array:
	if chars == null or not chars.occupants.has(id):
		return ["", false]
	var aim: Variant = chars.occupants[id].get("fighting")
	if (aim is float or aim is int) and chars.occupants.has(int(aim)):
		return [RoomChars.title(chars.occupants[int(aim)]), RoomChars.is_player(chars.occupants[int(aim)])]
	for other: int in chars.occupants:
		var theirs: Variant = chars.occupants[other].get("fighting")
		if other != id and (theirs is float or theirs is int) and int(theirs) == id:
			return [RoomChars.title(chars.occupants[other]), RoomChars.is_player(chars.occupants[other])]
	return [RoomChars.title({"name": aim}) if aim is String and not CombatFeed.is_you(aim as String) else "", false]

func assist_whom() -> Dictionary:
	var named: Dictionary = target.assist_ally()
	if not named.is_empty() and target.ally_fighting(named):
		return named
	var chars: RoomChars = targets.chars
	if chars != null:
		for id: int in chars.order:
			if chars.occupants.has(id) and target.is_ally(chars.occupants[id]) and RoomChars.in_combat(chars.occupants[id]):
				return {"word": chars.target_for(id), "title": RoomChars.title(chars.occupants[id]), "id": id}
	return named

func context() -> Dictionary:
	var found: Dictionary = {"about": {}, "ids": [], "names": []}
	if targets == null or target == null:
		return found
	var chars: RoomChars = targets.chars
	var about: Dictionary = found["about"]
	if chars != null:
		for id: int in chars.occupants:
			(found["ids"] as Array).append(id)
			(found["names"] as Array).append(RoomChars.bare_name(chars.occupants[id]).to_lower())
	var ally: Dictionary = target.assist_ally()
	var dying: Dictionary = target.saving
	var condition: String = targets.vitals.buffer_condition().to_lower() if targets.vitals != null and target.in_fight() else ""
	if not dying.is_empty():
		var member: Dictionary = group.member_of(int(dying["id"])) if group != null else {}
		found["rescue_ready"] = true
		found["rescue_via"] = "save"
		found["rescue_title"] = str(dying["title"])
		found["rescue_why"] = " · ".join(PackedStringArray([GroupState.pool_word(member, "hp"), "being fought"])).trim_prefix(" · ")
		about["rescue"] = TargetBar.rescue_about(int(dying.get("occupant", -1)))
	elif not target.rescue_word().is_empty() and condition in WOUNDED:
		found["rescue_ready"] = true
		found["rescue_via"] = "buffer"
		found["rescue_title"] = RoomChars.title({"name": target.buffer_name()})
		found["rescue_why"] = "%s · fought by %s" % [condition, RoomChars.title({"name": targets.vitals.opponent()})]
		about["rescue"] = TargetBar.rescue_about()
	elif not ally.is_empty() and int(ally.get("id", -1)) >= 0:
		found["rescue_title"] = str(ally["title"])
		found["rescue_why"] = ""
		about["rescue"] = {"kind": "ally", "id": int(ally["id"])}
	found["rescue_here"] = found.has("rescue_title")
	found["rescue_name"] = str(found.get("rescue_title", ""))
	var helped: Dictionary = assist_whom()
	if not helped.is_empty():
		var id: int = int(helped.get("id", -1))
		var against: Array = opponent_of(chars, id)
		found["assist_title"] = str(helped["title"])
		found["assist_word"] = str(helped["word"])
		found["assist_name"] = str(helped["title"])
		found["assist_ready"] = target.ally_fighting(helped)
		found["assist_here"] = id >= 0
		found["assist_why"] = ("fighting %s" % against[0]).strip_edges() if bool(found["assist_ready"]) else ""
		found["assist_versus_player"] = bool(against[1])
		about["assist"] = target.about(id) if id >= 0 else {"kind": "ally"}
	var slot: Array = fight_slot()
	if not slot.is_empty():
		var buttons: ActionButtons = slot[0]
		var entry: Dictionary = slot[1]
		var aimed: bool = bool(entry.get("target", false))
		var aim: String = targets.target_word() if aimed else ""
		var id: int = targets.target_id() if aimed else -1
		var whom: String = RoomChars.title(chars.occupants[id]) if chars != null and chars.occupants.has(id) else ""
		found["fight_action"] = String(buttons.action_of(entry))
		found["fight_words"] = ("%s %s" % [str(entry["name"]).capitalize(), whom]).strip_edges()
		found["fight_verb"] = ActionButtons.short_of(entry)
		found["fight_why"] = buttons.command_for(entry, aim)
		found["fight_ready"] = not aimed or (not aim.is_empty() and not targets.lost)
		found["fight_aimed"] = aimed and id >= 0 and not aim.is_empty()
		found["fight_figure"] = id
		about["fight"] = buttons.about(entry)
	if orders != null:
		var opponent: int = targets.opponent_id() if target.in_fight() else -1
		found["order_ready"] = orders.has_followers() and orders.first_does().is_empty() and not orders.command_of("assist").is_empty()
		found["order_versus_player"] = chars != null and chars.occupants.has(opponent) and RoomChars.is_player(chars.occupants[opponent])
		about["order"] = OrderBar.ORDER_ABOUT
	var place: Dictionary = doors.place_offer(0) if doors != null and doors.has_door() else {}
	if not place.is_empty() and bool(place["sure"]):
		found["place_ready"] = true
		found["place_words"] = str(place["label"])
		found["place_verb"] = str(place["label"]).get_slice(" ", 0)
		found["place_why"] = str(place["command"])
		found["place_name"] = str(place["id"])
	var beckoner: int = beckoner_of(chars)
	if beckoner >= 0:
		found["beckoned"] = true
		found["beckon_title"] = RoomChars.title(chars.occupants[beckoner])
		found["beckon_id"] = beckoner
		about["beckon"] = target.about(beckoner)
	var noride: PackedStringArray = model.noride_ways() if model != null else PackedStringArray()
	if not noride.is_empty():
		found["noride_ahead"] = true
		found["noride_dirs"] = ", ".join(noride)
	return found

func beckoner_of(chars: RoomChars) -> int:
	if chars == null or group == null or group.following.beckoned_by.is_empty():
		return -1
	for id: int in chars.order:
		if chars.occupants.has(id) and FollowersState.plain(str(chars.occupants[id].get("name", ""))) == FollowersState.plain(group.following.beckoned_by) \
				and not follow_offer(id).is_empty():
			return id
	return -1

func follow_offer(id: int) -> Dictionary:
	if hud == null or hud.group == null:
		return {}
	for offer: Dictionary in hud.group.figure_offers(id):
		if offer["kind"] == FollowersState.FOLLOW:
			return offer
	return {}

func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.smart_panel")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.smart_panel")

func process_frame_work(_delta: float) -> void:
	refresh()

func refresh() -> void:
	if not live():
		if not pending.is_empty() or not offers.is_empty():
			pending = {}
			_ranked = ""
			offers = []
			shown_large = {}
			shown_alts = []
		return
	settle_pending()
	sent_by_hand()
	var given: Dictionary = context()
	var asked: String = "%d|%d|%s" % [model.revision, int(now() * 2.0), given]
	if asked != _ranked:
		_ranked = asked
		offers = model.ranked(null, given)
		model.settle_armed(offers, given)
		var chosen: Dictionary = model.choose(offers)
		shown_large = chosen["large"]
		shown_alts = chosen["alts"]

func sent_by_hand() -> void:
	for entry: Dictionary in model.armed().duplicate():
		var waits: bool = false
		match str(entry["do"]):
			"assist": waits = target != null and target.waiting("assist")
			"rescue": waits = target != null and target.waiting("rescue")
			"order.assist": waits = orders != null and orders.waiting("assist")
		if waits:
			model.disarm(str(entry["key"]), "sent")

func press_large() -> bool:
	return press(shown_large) if pending.is_empty() else false

func press_alt(index: int) -> bool:
	return press(shown_alts[index]) if index >= 0 and index < shown_alts.size() else false

func press(offer: Dictionary) -> bool:
	if not wanted or not playing() or offer.is_empty() or model == null:
		return false
	if not pending.is_empty() and str(pending["same"]) == ActionModel.same_as(offer):
		return false
	if bool(offer.get("inert", false)):
		if not bool(offer.get("now", true)) and hud != null:
			hud.notice().say(NOT_YET_TEXT % str(offer["words"]))
		return false
	var doing: String = str(offer["do"])
	var went: bool = false
	match doing:
		"rescue":
			var before: bool = target.waiting("rescue")
			if str(context().get("rescue_via", "")) == "save":
				target.press_save()
			else:
				target.press_rescue()
			went = not before and target.waiting("rescue")
		"assist":
			var before: bool = target.waiting("assist")
			target.request_assist(str(context().get("assist_word", "")))
			went = not before and target.waiting("assist")
		"flee":
			target.press_flee()
			went = target.send.is_valid()
		"fight":
			went = use_slot()
		"order.assist":
			went = orders.press("assist")
		"follow":
			went = follow_beckoner()
		"place":
			went = doors != null and doors.press_place(0)
		_:
			went = posture(doing)
	if went:
		sends += 1
		pending = {"same": ActionModel.same_as(offer), "do": doing, "words": str(offer["words"]), "at": now(),
			"sign": model.signature(model.current_facts()), "wait": float(WAITS.get(doing, AWAIT_SECONDS))}
		for entry: Dictionary in model.armed().duplicate():
			if str(entry["do"]) == doing and str(entry["name"]) == str(offer["name"]) and int(entry["figure"]) == int(offer["figure"]):
				model.disarm(str(entry["key"]), "sent")
		_ranked = ""
		refresh()
	return went

func follow_beckoner() -> bool:
	var offer: Dictionary = follow_offer(int(context().get("beckon_id", -1)))
	if offer.is_empty() or not model.press(&"follow", context()["about"].get("beckon", {})):
		return false
	return hud.group.do_offer(offer)

func use_slot() -> bool:
	var slot: Array = fight_slot()
	if slot.is_empty():
		return false
	var buttons: ActionButtons = slot[0]
	if not buttons in _rows:
		_rows.append(buttons)
		buttons.used.connect(func(_place: int) -> void: _used = true)
	_used = false
	buttons.use(slot[1])
	return _used

func posture(verb: String) -> bool:
	if not verb in POSTURES or not send.is_valid() or not model.press(StringName(verb)):
		return false
	var went: Variant = send.call(verb)
	return went == null or bool(went)

func settle_pending() -> void:
	if pending.is_empty():
		return
	var answered: bool = now() - float(pending["at"]) > float(pending["wait"])
	match str(pending["do"]):
		"rescue": answered = not target.waiting("rescue")
		"assist": answered = not target.waiting("assist")
		"order.assist": answered = not orders.waiting("assist")
		_: answered = answered or model.signature(model.current_facts()) != str(pending["sign"])
	if answered:
		pending = {}
		_ranked = ""

func arm(offer: Dictionary) -> bool:
	if not wanted or model == null or offer.is_empty() or not playing():
		return false
	var refused: String = model.arm(offer)
	if not refused.is_empty() and hud != null:
		hud.notice().say("%s: %s" % [str((offer.get("arm_offer", offer) as Dictionary)["words"]), refused])
	_ranked = ""
	refresh()
	return refused.is_empty()

func cancel(key: String) -> void:
	if model != null and model.disarm(key, "cancel"):
		_ranked = ""
		refresh()

func on_band_input(event: InputEvent, doing: String) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
		arm_action(doing)

func arm_action(doing: String) -> bool:
	for offer: Dictionary in offers:
		if str(offer["do"]) == doing and not str(offer.get("arm_key", "")).is_empty():
			return arm(offer)
	return false

func pulse_colour(lit: bool) -> Color:
	var at: float = float(shown_large.get("lit_at", -1.0))
	var age: float = now() - at
	if not lit or at < 0.0 or age > model.lit_seconds:
		return HudStyle.fade(1.0)
	var beat: float = 0.5 + 0.5 * cos(age * TAU * 2.0)
	return HudStyle.fade(1.0).lerp(Color(1.5, 1.25, 0.9), beat)
