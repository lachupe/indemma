class_name TargetBar
extends PanelContainer


signal shown_changed(on: bool)

const FLEE_TEXT: String = "Flee"
const LOOK_TEXT: String = "Look"
const LOOK: StringName = &"look"
const FF_LABEL: String = "ff"
const FF_TEXT: String = "Label ff"
const FF_DONE_TEXT: String = "Labelled ff"
const ASSIST_TEXT: String = "Assist"
const SAVE_TEXT: String = "Rescue"
const SAVE_HOLD: float = 1.0
const HEALTH_SIZE := Vector2(84, 13)
const AWAIT_SECONDS: float = 5.0
const WAITING_ALPHA: float = 0.45

var targets: TargetState
var send: Callable
var gate: SessionGate
var group: GroupState
var pk_switch: PkSwitch = null
var bindings: InputBindings:
	set(value):
		bindings = value
		if inputs != null:
			inputs.touch()
const COMMANDS: Dictionary[StringName, String] = {
	&"flee": "flee", LOOK: "look", &"attack": "kill $target", &"assist": "#assist", &"save": "#rescue worst", &"rescue": "#rescue",
	&"label.target": "#target label", &"target.label.a": "#target a", &"target.label.b": "#target b",
	&"target.label.c": "#target c", &"mood.aggressive": "#change mood aggressive", &"mood.wimpy": "#change mood wimpy",
}
var model: ActionModel

var row := HFlowContainer.new()
var flee := Button.new()
var look := Button.new()
var label_ff := Button.new()
var held_words: String = ""
var save := Button.new()
var assist := Button.new()
var saving: Dictionary = {}
var rescuable_now: Array[Dictionary] = []
var _saving_since: float = 0.0
var fought_searches: int = 0
var _fought: Array[Dictionary] = []
var _fought_buffer: String = ""
var _fought_stale: bool = true
var _fought_inputs: Array[Signal] = []
var _hud: Hud
var buffer := Button.new()
var pending: Dictionary = {}
var _buffer_pill: StyleBox
var _buffer_hover: StyleBox
var _buffer_pressed: StyleBox
var _buffer_plain := StyleBoxEmpty.new()
var target := HudStyle.label("", HudStyle.SMALL_SIZE, &"title")
var health := VitalBar.new()
var own_count := HudStyle.label("", HudStyle.SMALL_SIZE, &"text")
var own_health := VitalBar.new()
var _shown: String = ""
var _target_id: int = -1
var inputs: HudInputs
var _ground: StyleBox
var _fight_ground: StyleBoxFlat

func repaint() -> void:
	if not _ground is StyleBoxFlat or _fight_ground == null:
		return
	var ground := Color(HudStyle.ink(self, &"surface_corner"), HudFade.FIGHT_PILL_ALPHA)
	var edge := Color(HudStyle.ink(self, &"danger"), 0.7)
	var flat := _ground as StyleBoxFlat
	if flat.bg_color != ground:
		flat.bg_color = ground
	if _fight_ground.bg_color != ground:
		_fight_ground.bg_color = ground
	if _fight_ground.border_color != edge:
		_fight_ground.border_color = edge

func _init() -> void:
	name = "TargetBar"
	HudStyle.on_theme(self, repaint)
	_ground = HudStyle.soft_panel(Color(HudStyle.ink(self, &"surface_corner"), HudFade.FIGHT_PILL_ALPHA), HudStyle.ROUND, 4.0, 2.0)
	_fight_ground = _ground.duplicate() as StyleBoxFlat
	_fight_ground.set_border_width_all(1)
	_fight_ground.border_color = Color(HudStyle.ink(self, &"danger"), 0.7)
	add_theme_stylebox_override("panel", _ground)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 2)
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	inputs = HudInputs.on(self, &"hud.target_bar", refresh)
	inputs.follow_fight(func() -> Object: return targets)
	inputs.follow(func() -> Object: return model, ["changed"])
	inputs.fact(func() -> bool: return gate != null and gate.playing())
	inputs.fact(func() -> int: return model.revision if model != null else -1)
	inputs.fact(func() -> int: return bindings.laid if bindings != null else -1)
	inputs.fact(func() -> Variant: return [targets.target_id(), targets.state_words()] if targets != null else null)
	inputs.fact(pk_active)
	inputs.fact(has_ff)
	inputs.fact(target_view_state)
	HudStyle.soft_button(flee, FLEE_TEXT)
	flee.name = "Flee"
	flee.pressed.connect(press_flee)
	HudStyle.soft_button(look, LOOK_TEXT)
	look.name = "Look"
	look.pressed.connect(press_look)
	HudStyle.soft_button(label_ff, FF_TEXT)
	label_ff.name = "LabelFf"
	label_ff.visible = false
	label_ff.pressed.connect(press_label_ff)
	HudStyle.soft_button(save, SAVE_TEXT)
	save.name = "Save"
	save.visible = false
	HudStyle.tint(save, &"danger")
	save.pressed.connect(press_save)
	HudStyle.soft_button(assist, ASSIST_TEXT)
	assist.name = "Assist"
	assist.visible = false
	assist.pressed.connect(press_offer)
	HudStyle.soft_button(buffer, "")
	buffer.name = "Buffer"
	buffer.visible = false
	buffer.pressed.connect(press_rescue)
	_buffer_pill = HudStyle.theme_box(buffer, &"normal")
	_buffer_hover = HudStyle.theme_box(buffer, &"hover")
	_buffer_pressed = HudStyle.theme_box(buffer, &"pressed")
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		_buffer_plain.set_content_margin(side, _buffer_pill.get_content_margin(side))
	health.name = "TargetHealth"
	health.configure_token(&"hp", "")
	health.segments = TargetMarker.SEGMENTS
	health.plated = false
	health.custom_minimum_size = HEALTH_SIZE
	health.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	own_health.name = "OwnHealth"
	own_health.levels = true
	own_health.show_text = false
	own_health.segments = TargetMarker.SEGMENTS
	own_health.configure_token(&"hp", "")
	own_health.custom_minimum_size = HEALTH_SIZE
	own_health.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	own_health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	own_health.visible = false
	own_count.name = "OwnCount"
	own_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	own_count.visible = false
	for part: Control in [flee, save, assist, own_count, own_health, target, health, buffer, look, label_ff]:
		row.add_child(part)
	visible = false

func full_width() -> float:
	var width: float = 0.0
	var parts: int = 0
	for child: Node in row.get_children():
		var part := child as Control
		if part != null and part.visible:
			width += part.get_combined_minimum_size().x
			parts += 1
	width += float(row.get_theme_constant("h_separation")) * maxf(float(parts - 1), 0.0)
	var ground: StyleBox = get_theme_stylebox("panel")
	return width + (ground.get_margin(SIDE_LEFT) + ground.get_margin(SIDE_RIGHT) if ground != null else 0.0)

func bind(source: TargetState, sender: Callable, session_gate: SessionGate, group_state: GroupState = null) -> void:
	targets = source
	send = sender
	gate = session_gate
	if gate != null and not gate.vitals_source.is_valid():
		gate.vitals_source = func() -> CharVitals: return targets.vitals if targets != null else null
	group = group_state
	if targets != null and not targets.aim_refused.is_connected(on_aim_refused):
		targets.aim_refused.connect(on_aim_refused)
	var feed: CombatFeed = targets.feed if targets != null else null
	if feed != null and not feed.assist.is_connected(on_assist):
		feed.assist.connect(on_assist)
		feed.rescue.connect(on_rescue)

func bind_actions(source: ActionModel) -> void:
	if model != null and model.noticed.is_connected(on_noticed):
		model.noticed.disconnect(on_noticed)
	model = source
	if model != null:
		model.noticed.connect(on_noticed)
	_shown = ""

func bind_pk(switch: PkSwitch) -> void:
	pk_switch = switch
	if pk_switch != null:
		pk_switch.register(&"save_pick", _on_pk_changed)
	refresh()

func pk_active() -> bool:
	return pk_switch != null and pk_switch.active()

func _on_pk_changed(_on: bool) -> void:
	refresh()

func allowed(action: StringName, facts: Dictionary = {}) -> bool:
	return model == null or model.press(action, facts)

func answer_of(action: StringName, facts: Dictionary = {}) -> Dictionary:
	return model.state_of(action, null, facts) if model != null else {}

func about(id: int) -> Dictionary:
	if targets == null:
		return {"kind": "none"}
	var opponent: int = -1
	if in_fight():
		opponent = targets.opponent_id()
		if opponent < 0:
			opponent = -2
	return ActionFacts.about(targets.chars, group, id, opponent, targets.friends)

func hit_about() -> Dictionary:
	return about(targets.target_id()) if targets != null else {"kind": "none"}

static func rescue_about(id: int = -1) -> Dictionary:
	var facts: Dictionary = {"kind": "ally", "attacked": true}
	if id >= 0:
		facts["id"] = id
	return facts

func on_noticed(action: StringName, answer: Dictionary) -> void:
	if bool(answer.get("sent", false)):
		return
	match String(action):
		"attack", "kill", "hit", "assist": ActionNotice.flash(target)
		"flee": ActionNotice.flash(flee)
		"look": ActionNotice.flash(look)
		"rescue", "save": ActionNotice.flash(save if save.visible and not buffer.visible else buffer)

func press_flee() -> void:
	if allowed(&"flee"):
		dispatch("flee")

func press_look() -> void:
	if allowed(LOOK):
		dispatch(COMMANDS[LOOK])

func press_hit() -> void:
	if targets == null or targets.aim_held() or targets.target_word().is_empty():
		return
	var whom: Dictionary = hit_about()
	if model == null and (bool(whom.get("friend", false)) or bool(whom.get("anger", false))):
		return
	if allowed(&"attack", whom):
		dispatch(targets.command(TargetState.ATTACK_VERB))

func on_aim_refused(words: String) -> void:
	held_words = words
	if _hud != null:
		_hud.notice().say(words)
	ActionNotice.flash(target)

func press_label() -> void:
	var playing: bool = gate != null and gate.playing()
	if targets == null or not playing or targets.label_waiting():
		return
	var command: String = targets.label_command()
	if command.is_empty() or targets.aim_held():
		return
	if dispatch(command):
		targets.label_asked(command)
		refresh()

func has_ff() -> bool:
	var id: int = targets.target_id() if targets != null and targets.chars != null else -1
	return id >= 0 and FF_LABEL in RoomChars.labels_of(targets.chars.occupants[id])

func press_label_ff() -> void:
	if targets == null or gate == null or not gate.playing() or has_ff() or targets.label_waiting():
		return
	var command: String = targets.label_line(targets.target_id(), FF_LABEL)
	if command.is_empty() or targets.aim_held():
		return
	if dispatch(command):
		targets.label_asked(command)
		refresh()

func press_target(label: String) -> void:
	if targets != null:
		targets.select_label(label)
		refresh()

func verdict_of(id: int) -> Dictionary:
	if targets == null or targets.friends == null or id < 0:
		return {}
	return targets.friends.verdict_of(targets.chars, group, id, targets.opponent_id())

func bind_keys(table: InputBindings) -> void:
	bindings = table
	_shown = ""

func _enter_tree() -> void:
	var above: Node = get_parent()
	while above != null and not above is Hud:
		above = above.get_parent()
	_hud = above as Hud
	if above != null and bindings == null:
		bind_keys((above as Hud).bindings)

func key_of(action: StringName) -> String:
	if bindings == null:
		return ""
	if action == &"flee":
		var aim: String = bindings.aim_hint()
		if not aim.is_empty():
			return aim
	return bindings.hint(COMMANDS.get(action, ""))

func dispatch(command: String) -> bool:
	if not send.is_valid():
		return false
	var went: Variant = send.call(command)
	return went == null or bool(went)


func press_assist() -> void:
	request_assist(str(assist_ally().get("word", "")))

func press_offer() -> void:
	request_assist(str(assist_offer().get("word", "")))

func request_assist(word: String) -> void:
	var playing: bool = gate != null and gate.playing()
	if word.is_empty() or waiting("assist") or not playing:
		return
	var ally: Dictionary = assist_ally()
	var facts: Dictionary = about(int(ally.get("id", -1))) if str(ally.get("word", "")) == word else {}
	if not allowed(&"assist", facts if facts.has("id") else {"kind": "ally"}):
		return
	if dispatch("assist " + word):
		pending["assist"] = {"at": now(), "engaged": in_fight()}
		refresh()

func press_rescue() -> void:
	request_rescue(rescue_word(), -1, rescue_about())

func key_rescue() -> void:
	var word: String = key_rescue_word()
	var picked: bool = targets != null and not word.is_empty() and word != rescue_word()
	request_rescue(word, -1, about(targets.selected) if picked else rescue_about())

func request_rescue(word: String, member: int = -1, facts: Dictionary = {}) -> void:
	var playing: bool = gate != null and gate.playing()
	if word.is_empty() or waiting("rescue") or not playing:
		return
	if not allowed(&"rescue", facts if not facts.is_empty() else {"kind": "ally"}):
		return
	if dispatch("rescue " + word):
		pending["rescue"] = {"at": now(), "buffer": buffer_name(), "member": member}
		refresh()


func save_candidate() -> Dictionary:
	if pk_active() or group == null or targets == null or targets.chars == null:
		saving = {}
		return saving
	var all: Array[Dictionary] = []
	if group.anyone_in_danger():
		all.assign(fought_now().filter(func(one: Dictionary) -> bool: return bool(one["attacked"]) and int(one["rank"]) > 0))
	if all.is_empty():
		saving = {}
		return saving
	var first: Dictionary = all[0]
	if not saving.is_empty() and int(saving["id"]) != int(first["id"]) and now() - _saving_since < SAVE_HOLD:
		for other: Dictionary in all:
			if int(other["id"]) == int(saving["id"]) and int(first["rank"]) <= int(other["rank"]):
				saving = other
				return saving
	if saving.is_empty() or int(saving["id"]) != int(first["id"]):
		_saving_since = now()
	saving = first
	return saving

func rescuable() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if pk_active() or group == null or targets == null or targets.chars == null or group.members.size() < 2:
		return found
	var facts: ActionFacts = model.current_facts() if model != null else null
	if facts != null and int(facts.requires([{"skill": "rescue"}])["answer"]) == ActionFacts.NO:
		return found
	for one: Dictionary in fought_now():
		if group.members.has(int(one["id"])) and not bool(one["against_player"]):
			found.append(one)
	return found

func fought_now() -> Array[Dictionary]:
	_watch_fought()
	var buffer: String = buffer_name()
	if _fought_stale or buffer != _fought_buffer:
		_fought_stale = false
		_fought_buffer = buffer
		_fought = group.fought(targets.chars, buffer)
		fought_searches += 1
	return _fought

func _watch_fought() -> void:
	var wanted: Array[Signal] = [targets.chars.people_changed, group.member_joined, group.member_updated,
		group.member_left, group.group_reset, group.following.changed]
	if wanted == _fought_inputs:
		return
	for source: Signal in _fought_inputs:
		if is_instance_valid(source.get_object()) and source.is_connected(_forget_fought):
			source.disconnect(_forget_fought)
	_fought_inputs = wanted
	for source: Signal in _fought_inputs:
		source.connect(_forget_fought)
	_fought_stale = true

func _forget_fought(_first: Variant = null, _second: Variant = null, _third: Variant = null) -> void:
	_fought_stale = true

func press_save() -> void:
	var playing: bool = gate != null and gate.playing()
	if not playing:
		return
	if pk_active():
		if not waiting("rescue") and allowed(&"rescue", rescue_about()):
			if dispatch("rescue"):
				pending["rescue"] = {"at": now(), "buffer": buffer_name(), "member": -1}
				refresh()
		return
	var one: Dictionary = save_candidate()
	request_rescue(str(one.get("word", "")), int(one.get("id", -1)), rescue_about(int(one.get("occupant", -1))))

func has_company() -> bool:
	return group != null and group.has_company()

func key_rescue_word() -> String:
	var chars: RoomChars = targets.chars if targets != null else null
	if chars != null and targets.selected >= 0 and chars.occupants.has(targets.selected) \
			and is_ally(chars.occupants[targets.selected]):
		return chars.target_for(targets.selected)
	return rescue_word() if targets != null else ""

func waiting(key: String) -> bool:
	return pending.has(key)

func on_assist(phase: String, helper: String, _ally: String, _event: Dictionary) -> void:
	if phase == "refused" or CombatFeed.is_you(helper):
		pending.erase("assist")

func on_rescue(phase: String, rescuer: String, _rescued: String, _event: Dictionary) -> void:
	if not phase.is_empty() or CombatFeed.is_you(rescuer):
		pending.erase("rescue")

func settle_pending() -> void:
	for key: String in pending.keys():
		var entry: Dictionary = pending[key]
		var answered: bool = false
		match key:
			"assist": answered = in_fight() and not bool(entry["engaged"])
			"rescue":
				var member: int = int(entry.get("member", -1))
				answered = buffer_name() != str(entry["buffer"]) \
					or (member >= 0 and group != null and group.member_of(member).is_empty())
		if answered or now() - float(entry["at"]) > AWAIT_SECONDS:
			pending.erase(key)

func in_fight() -> bool:
	return gate != null and gate.in_fight_self()

func buffer_name() -> String:
	return targets.vitals.buffer() if in_fight() else ""

func is_self(name: String) -> bool:
	var said: String = RoomChars.bare_name({"name": name}).to_lower()
	if said.is_empty():
		return false
	if GroupState.names_you(said):
		return true
	var own: String = targets.vitals.character.to_lower() if targets != null and targets.vitals != null else ""
	if own.is_empty() and targets != null and targets.chars != null:
		own = targets.chars.own_name.to_lower()
	return not own.is_empty() and said == own

static func occupant_named(chars: RoomChars, name: String) -> int:
	var wanted: String = RoomChars.bare_name({"name": name}).to_lower()
	if chars == null or wanted.is_empty():
		return -1
	for id: int in chars.order:
		if chars.occupants.has(id) and RoomChars.bare_name(chars.occupants[id]).to_lower() == wanted:
			return id
	return -1

func elsewhere(member: Dictionary) -> bool:
	var there: int = int(CharVitals.number(member.get("mapid"), 0.0))
	if group == null or there <= 0:
		return false
	var own: Dictionary = group.own_member()
	var here: int = int(CharVitals.number(own.get("mapid"), 0.0))
	return not own.is_empty() and here > 0 and here != there

func word_for(name: String) -> String:
	var chars: RoomChars = targets.chars if targets != null else null
	var id: int = occupant_named(chars, name)
	if id >= 0:
		return chars.target_for(id)
	return RoomChars.keyword({"name": name})

func is_ally(mob: Dictionary) -> bool:
	if is_self(str(mob.get("name", ""))):
		return false
	if group != null and group.member_called(str(mob.get("name", ""))) != 0:
		return true
	return RoomChars.is_player(mob) and RoomChars.kind(mob) != RoomChars.TYPE_ENEMY

func assist_ally() -> Dictionary:
	if targets == null:
		return {}
	var chars: RoomChars = targets.chars
	if chars != null and targets.selected >= 0 and chars.occupants.has(targets.selected):
		var mob: Dictionary = chars.occupants[targets.selected]
		if is_ally(mob):
			return {"word": chars.target_for(targets.selected), "title": RoomChars.title(mob), "id": targets.selected}
	var head: Dictionary = group.leader_member() if group != null else {}
	if head.is_empty() or elsewhere(head):
		return {}
	var name: String = str(head.get("name", ""))
	var word: String = word_for(name)
	if word.is_empty():
		return {}
	return {"word": word, "title": RoomChars.title(head), "id": occupant_named(chars, name)}

func ally_fighting(ally: Dictionary) -> bool:
	var id: int = int(ally.get("id", -1))
	return id >= 0 and targets.chars != null and targets.chars.occupants.has(id) \
		and RoomChars.in_combat(targets.chars.occupants[id])

func assist_whom() -> Dictionary:
	var named: Dictionary = assist_ally()
	if not named.is_empty() and ally_fighting(named):
		return named
	var chars: RoomChars = targets.chars if targets != null else null
	if chars == null:
		return named
	var stranger: Dictionary = {}
	for id: int in chars.order:
		if not chars.occupants.has(id) or not is_ally(chars.occupants[id]) or not RoomChars.in_combat(chars.occupants[id]):
			continue
		var found: Dictionary = {"word": chars.target_for(id), "title": RoomChars.title(chars.occupants[id]), "id": id}
		if in_group(id):
			return found
		if stranger.is_empty():
			stranger = found
	return stranger if not stranger.is_empty() else named

func in_group(id: int) -> bool:
	return group != null and targets.chars != null and targets.chars.occupants.has(id) \
		and group.member_called(str(targets.chars.occupants[id].get("name", ""))) != 0

func opponent_of(id: int) -> Array:
	var chars: RoomChars = targets.chars if targets != null else null
	if chars == null or not chars.occupants.has(id):
		return ["", false]
	var aim: Variant = chars.occupants[id].get("fighting")
	if (aim is float or aim is int) and chars.occupants.has(int(aim)):
		return [RoomChars.title(chars.occupants[int(aim)]), RoomChars.is_player(chars.occupants[int(aim)])]
	for other: int in chars.occupants:
		var theirs: Variant = chars.occupants[other].get("fighting")
		if other != id and (theirs is float or theirs is int) and int(theirs) == id:
			return [RoomChars.title(chars.occupants[other]), RoomChars.is_player(chars.occupants[other])]
	if not aim is String or CombatFeed.is_you(aim as String):
		return ["", false]
	var named: int = occupant_named(chars, aim as String)
	if named >= 0:
		return [RoomChars.title(chars.occupants[named]), RoomChars.is_player(chars.occupants[named])]
	var member: bool = group != null and group.member_called(aim as String) != 0
	return [RoomChars.title({"name": aim}), member or RoomChars.is_player({"name": aim})]

func assist_offer() -> Dictionary:
	if gate == null or not gate.playing() or in_fight():
		return {}
	var whom: Dictionary = assist_whom()
	if whom.is_empty() or not ally_fighting(whom):
		return {}
	var id: int = int(whom.get("id", -1))
	if not in_group(id) and str(assist_ally().get("word", "")) != str(whom["word"]):
		return {}
	return {} if bool(opponent_of(id)[1]) else whom

func rescue_word() -> String:
	var name: String = buffer_name()
	if name.is_empty() or is_self(name):
		return ""
	var chars: RoomChars = targets.chars
	var id: int = occupant_named(chars, name)
	var ally: bool = (group != null and group.member_called(name) != 0) or (id >= 0 and is_ally(chars.occupants[id]))
	return word_for(name) if ally else ""

func now() -> float:
	return Time.get_ticks_msec() / 1000.0

func target_view_state() -> Variant:
	var view: EntityView = targets.occupants.view_of(_target_id) if targets != null and targets.occupants != null and _target_id >= 0 else null
	return [view.target(), view.casting] if view != null else null

func timed() -> bool:
	return not pending.is_empty() or (targets != null and not targets.label_pending.is_empty()) \
		or (not saving.is_empty() and now() - _saving_since < SAVE_HOLD)

func wait_step(_delta: float) -> bool:
	refresh()
	return timed()

func refresh() -> void:
	if targets == null:
		return
	var playing: bool = gate != null and gate.playing()
	var vitals: CharVitals = targets.vitals
	var engaged: bool = in_fight()
	var id: int = targets.target_id() if playing else -1
	_target_id = id
	var opponent: int = targets.opponent_id() if playing and engaged else -1
	var name_text: String = targets.title_of(id)
	var condition: String = ""
	if engaged and (id < 0 or id == opponent):
		condition = vitals.opponent_condition()
		if name_text.is_empty():
			name_text = RoomChars.title({"name": vitals.opponent()})
	settle_pending()
	var held: String = buffer_name() if playing and engaged and (id < 0 or id == opponent) else ""
	var held_self: bool = is_self(held)
	var held_text: String = ""
	var own_shown: bool = playing and engaged and vitals != null and vitals.fraction("hp") >= 0.0
	var own_figures: String = vitals.figures("hp") if own_shown else ""
	var own_word: String = vitals.word("hp") if own_shown and own_figures.is_empty() else ""
	var own_share: float = vitals.fraction("hp") if own_shown else -1.0
	var own_graded: String = vitals.word("hp") if own_shown else ""
	if held_self:
		held_text = "→ you"
	elif not held.is_empty():
		held_text = ("→ %s %s" % [RoomChars.title({"name": held}), vitals.buffer_condition().to_lower()]).strip_edges()
	var rescuable: bool = not held.is_empty() and not rescue_word().is_empty()
	var rescue_key: String = key_of(&"rescue") if rescuable and key_rescue_word() == rescue_word() else ""
	var ally: Dictionary = assist_ally() if playing else {}
	var helping: bool = not ally.is_empty() and ally_fighting(ally)
	var spared: String = FriendRules.words_of(verdict_of(id)) if playing else ""
	if not spared.is_empty():
		name_text = spared
	var offer: Dictionary = assist_offer()
	var assist_text: String = "%s %s" % [ASSIST_TEXT, offer["title"]] if not offer.is_empty() else ""
	var assist_key: String = key_of(&"assist") if not offer.is_empty() and offer["word"] == ally.get("word") else ""
	var assist_alpha: float = ActionNotice.alpha_of(answer_of(&"assist", about(int(offer["id"])))) if not offer.is_empty() else 1.0
	var flee_key: String = key_of(&"flee")
	var save_key: String = key_of(&"save")
	var look_key: String = key_of(LOOK)
	var dying: Dictionary = save_candidate() if playing else {}
	rescuable_now.clear()
	if playing:
		rescuable_now.assign(rescuable())
	var save_text: String = "%s %s" % [SAVE_TEXT, dying["title"]] if not dying.is_empty() else ""
	var flee_answer: Dictionary = answer_of(&"flee") if playing else {}
	var flee_alpha: float = 1.0 if bool(flee_answer.get("held", false)) else minf(1.0, maxf(ActionNotice.alpha_of(flee_answer), ActionNotice.USELESS_ALPHA))
	var look_alpha: float = maxf(ActionNotice.alpha_of(answer_of(LOOK)), ActionNotice.USELESS_ALPHA) if playing else 1.0
	var rescue_alpha: float = ActionNotice.alpha_of(answer_of(&"rescue", rescue_about())) if rescuable else 1.0
	var save_alpha: float = ActionNotice.alpha_of(answer_of(&"rescue", rescue_about(int(dying.get("occupant", -1))))) if not dying.is_empty() else 1.0
	var carries: bool = playing and has_ff()
	var seen: String = "|".join(PackedStringArray([str(carries), str(id), str(playing), name_text, spared, condition, str(engaged), held_text, str(rescuable),
		str(helping), str(waiting("rescue")), save_text, assist_text, assist_key, str(assist_alpha), str(waiting("assist")), flee_key, save_key, rescue_key, look_key, str(look_alpha),
		str(flee_alpha), str(rescue_alpha), str(save_alpha), str(own_shown), own_figures, own_word, own_graded, str(own_share),
		str(vitals.estimated("hp") if own_shown else false)]))
	if timed():
		inputs.animate(wait_step)
	if seen == _shown:
		return
	_shown = seen
	KeyHints.set_hint(flee, flee_key)
	KeyHints.set_hint(save, save_key)
	KeyHints.set_hint(look, look_key)
	KeyHints.set_hint(assist, assist_key)
	assist.text = assist_text
	assist.visible = not assist_text.is_empty()
	assist.disabled = waiting("assist")
	assist.modulate.a = WAITING_ALPHA if waiting("assist") else assist_alpha
	KeyHints.set_hint(buffer, KeyHints.worded(rescue_key, "rescue") if not rescue_key.is_empty() else "")
	flee.text = FLEE_TEXT
	flee.modulate.a = flee_alpha
	look.modulate.a = look_alpha
	save.text = save_text
	save.visible = not save_text.is_empty()
	save.disabled = waiting("rescue")
	save.modulate.a = WAITING_ALPHA if waiting("rescue") else save_alpha
	buffer.text = held_text
	buffer.visible = not held_text.is_empty()
	buffer.disabled = not rescuable or waiting("rescue")
	buffer.modulate.a = WAITING_ALPHA if waiting("rescue") else rescue_alpha
	buffer.mouse_filter = Control.MOUSE_FILTER_STOP if rescuable else Control.MOUSE_FILTER_IGNORE
	buffer.add_theme_stylebox_override("normal", _buffer_pill if rescuable else _buffer_plain)
	buffer.add_theme_stylebox_override("disabled", _buffer_pill if rescuable else _buffer_plain)
	buffer.add_theme_stylebox_override("hover", _buffer_hover if rescuable else _buffer_plain)
	buffer.add_theme_stylebox_override("pressed", _buffer_pressed if rescuable else _buffer_plain)
	var held_colour: Color = HudStyle.ink(buffer, &"danger") if held_self else HudStyle.ink(buffer, &"text")
	for which: String in ["font_color", "font_disabled_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		buffer.add_theme_color_override(which, held_colour)
	label_ff.visible = id >= 0
	label_ff.text = FF_DONE_TEXT if carries else FF_TEXT
	label_ff.disabled = carries
	target.text = name_text
	HudStyle.tint(target, &"warning" if not spared.is_empty() else &"title")
	target.visible = not name_text.is_empty()
	health.visible = not name_text.is_empty()
	var share: float = TargetMarker.fill_of(condition, maxf(health.size.x, HEALTH_SIZE.x) - 2.0) if not condition.is_empty() else -1.0
	health.set_state(share, condition.capitalize(), "", false, "")
	own_count.text = own_figures if not own_figures.is_empty() else own_word
	own_count.visible = own_shown
	own_count.custom_minimum_size.x = maxf(own_count.custom_minimum_size.x, own_count.get_minimum_size().x) if own_shown else 0.0
	own_health.visible = own_shown
	own_health.set_state(own_share, own_word, own_figures, own_shown and vitals.estimated("hp"), "")
	own_health.grade(own_graded, CharVitals.number(vitals.vitals.get("hp"), 1.0) if own_shown else 1.0)
	add_theme_stylebox_override("panel", _fight_ground if playing and engaged else _ground)
	var show: bool = playing and (engaged or helping or not offer.is_empty() or not dying.is_empty())
	if show != visible:
		visible = show
		shown_changed.emit(show)
