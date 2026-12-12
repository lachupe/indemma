class_name TargetBar
extends PanelContainer


signal shown_changed(on: bool)

const FLEE_TEXT: String = "Flee"
const HIT_TEXT: String = "Hit"
const ASSIST_TEXT: String = "Assist"
const SAVE_TEXT: String = "Rescue"
const CALLS_TEXT: String = "Calls"
const LABEL_TEXT: String = "Label it"
const TARGET_TEXT: String = "Target %s"
const SAVE_HOLD: float = 1.0
const ESCAPE_TEXT: String = "%s + click: escape"
const HEALTH_SIZE := Vector2(84, 13)
const OWN_HEALTH_SIZE := Vector2(64, 13)
const AWAIT_SECONDS: float = 5.0
const FOLD_ORDER: PackedStringArray = ["Pose", "Fight", "State"]
const WAITING_ALPHA: float = 0.45

var targets: TargetState
var send: Callable
var gate: SessionGate
var group: GroupState
var bindings: InputBindings:
	set(value):
		bindings = value
		if inputs != null:
			inputs.touch()
const COMMANDS: Dictionary[StringName, String] = {
	&"flee": "flee", &"attack": "kill $target", &"assist": "#assist", &"save": "#rescue worst", &"rescue": "#rescue",
	&"label.target": "#target label", &"target.label.a": "#target a", &"target.label.b": "#target b",
	&"target.label.c": "#target c", &"mood.aggressive": "#change mood aggressive", &"mood.wimpy": "#change mood wimpy",
}
var model: ActionModel

var row := HFlowContainer.new()
var flee := Button.new()
var escape := HudStyle.label("", HudStyle.TINY_SIZE, &"text_dim")
var hit := Button.new()
var label_it := Button.new()
var label_buttons: Dictionary[String, Button] = {}
var held_words: String = ""
var assist := Button.new()
var save := Button.new()
var mood_buttons: Dictionary[String, Button] = {}
var moods: ModeBadges
var calls := Button.new()
var saving: Dictionary = {}
var _saving_since: float = 0.0
var _hud: Hud
var buffer := Button.new()
var pending: Dictionary = {}
var _buffer_pill: StyleBox
var _buffer_hover: StyleBox
var _buffer_pressed: StyleBox
var _buffer_plain := StyleBoxEmpty.new()
var target := HudStyle.label("", HudStyle.SMALL_SIZE, &"title")
var word := HudStyle.label("", HudStyle.TINY_SIZE, &"text_dim")
var health := VitalBar.new()
var state := HudStyle.label("", HudStyle.SMALL_SIZE, &"text")
var fight := HudStyle.label("", HudStyle.SMALL_SIZE, &"text")
var pose := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var own_health := VitalBar.new()
var folded: int = 0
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
	inputs.fact(func() -> Variant: return [moods.mood_now(), moods.waiting("mood")] if moods != null else null)
	inputs.fact(func() -> Variant: return [targets.target_id(), targets.state_words()] if targets != null else null)
	inputs.fact(target_view_state)
	resized.connect(start_folding)
	HudStyle.soft_button(flee, FLEE_TEXT)
	flee.name = "Flee"
	flee.pressed.connect(press_flee)
	HudStyle.soft_button(hit, HIT_TEXT)
	hit.name = "Hit"
	hit.pressed.connect(press_hit)
	HudStyle.soft_button(label_it, LABEL_TEXT, HudStyle.TINY_SIZE)
	label_it.name = "LabelIt"
	label_it.visible = false
	label_it.pressed.connect(press_label)
	for label: String in TargetState.TARGET_LABELS:
		var pick := Button.new()
		HudStyle.soft_button(pick, TARGET_TEXT % label, HudStyle.TINY_SIZE)
		pick.name = "Target_" + label
		pick.visible = false
		pick.pressed.connect(press_target.bind(label))
		label_buttons[label] = pick
	HudStyle.soft_button(assist, ASSIST_TEXT)
	assist.name = "Assist"
	assist.disabled = true
	assist.pressed.connect(press_assist)
	HudStyle.soft_button(save, SAVE_TEXT)
	save.name = "Save"
	save.visible = false
	HudStyle.tint(save, &"danger")
	save.pressed.connect(press_save)
	for word: String in [ModeBadges.BOLD_MOOD, ModeBadges.CAREFUL_MOOD]:
		var pill := Button.new()
		HudStyle.soft_button(pill, word.capitalize(), HudStyle.TINY_SIZE)
		pill.name = "Mood_" + word
		pill.visible = false
		pill.pressed.connect(press_mood.bind(word))
		mood_buttons[word] = pill
	HudStyle.soft_button(calls, CALLS_TEXT)
	calls.name = "Calls"
	calls.visible = false
	calls.pressed.connect(press_calls)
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
	health.custom_minimum_size = HEALTH_SIZE
	health.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	state.name = "State"
	fight.name = "Fight"
	pose.name = "Pose"
	own_health.name = "OwnHealth"
	own_health.configure_token(&"hp", "")
	own_health.custom_minimum_size = OWN_HEALTH_SIZE
	own_health.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	own_health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	own_health.visible = false
	escape.name = "EscapeHint"
	escape.visible = false
	escape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	escape.add_theme_constant_override("outline_size", 2)
	escape.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	flee.add_child(escape)
	var parts: Array[Control] = [flee, hit, word, label_it, assist, save, own_health, target, health, buffer, state, fight, pose]
	for label: String in label_buttons:
		parts.append(label_buttons[label])
	for word: String in mood_buttons:
		parts.append(mood_buttons[word])
	parts.append(calls)
	for part: Control in parts:
		if part is Label:
			part.mouse_filter = Control.MOUSE_FILTER_IGNORE
			(part as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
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
		"attack", "kill", "hit": ActionNotice.flash(hit)
		"assist": ActionNotice.flash(assist)
		"flee": ActionNotice.flash(flee)
		"rescue", "save": ActionNotice.flash(save if save.visible and not buffer.visible else buffer)

func press_mood(word: String) -> void:
	if moods != null:
		moods.choose_mood(word)

func mood_state(engaged: bool) -> Dictionary[String, Array]:
	var state: Dictionary[String, Array] = {}
	var said: String = moods.mood_now() if moods != null else ""
	var out: bool = moods != null and moods.waiting("mood")
	for word: String in mood_buttons:
		state[word] = [engaged and moods != null and not said.is_empty() and said != word, out]
	return state

func press_flee() -> void:
	if allowed(&"flee"):
		dispatch("flee")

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
	ActionNotice.flash(hit)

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
	if _hud != null and not get_viewport().size_changed.is_connected(unfold):
		get_viewport().size_changed.connect(unfold)
	if above != null and bindings == null:
		bind_keys((above as Hud).bindings)

func key_of(action: StringName) -> String:
	if bindings == null:
		return ""
	if action == &"flee.hold":
		for entry: Dictionary in bindings.entries():
			if entry["context"] == InputBindings.PLAY and InputBindings.first_word(str(entry["command"])) == "#aim":
				var spec: InputBindings.Spec = InputBindings.parse(str(entry["input"]))
				if spec != null and spec.chord != null and spec.event != "release":
					return spec.chord.shown()
		return ""
	return bindings.hint(COMMANDS.get(action, ""))

func with_key(_action: StringName, words: String) -> String:
	return words

func flee_action() -> StringName:
	return &"flee.hold" if not key_of(&"flee.hold").is_empty() else &"flee"

func place_escape(text: String) -> void:
	escape.text = text
	escape.visible = not text.is_empty()
	if escape.visible:
		escape.reset_size()
		escape.position = Vector2(2.0, -escape.get_combined_minimum_size().y - 1.0)

func dispatch(command: String) -> bool:
	if not send.is_valid():
		return false
	var went: Variant = send.call(command)
	return went == null or bool(went)


func press_assist() -> void:
	request_assist(str(assist_ally().get("word", "")))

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
	if group == null or targets == null or targets.chars == null:
		saving = {}
		return saving
	var all: Array[Dictionary] = group.endangered(targets.chars, buffer_name())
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

func press_save() -> void:
	var playing: bool = gate != null and gate.playing()
	var one: Dictionary = save_candidate() if playing else {}
	request_rescue(str(one.get("word", "")), int(one.get("id", -1)), rescue_about(int(one.get("occupant", -1))))

func has_company() -> bool:
	return group != null and group.has_company()

func press_calls() -> void:
	if _hud != null:
		_hud.group_calls().toggle(calls)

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

func fold_step(_delta: float) -> bool:
	var before: int = folded
	fold_to_fit()
	return folded != before

func start_folding() -> void:
	if inputs != null:
		inputs.animate(fold_step)

func refresh() -> void:
	if targets == null:
		return
	var playing: bool = gate != null and gate.playing()
	var vitals: CharVitals = targets.vitals
	var engaged: bool = in_fight()
	var aim: String = targets.target_word() if playing else ""
	var id: int = targets.target_id() if playing else -1
	_target_id = id
	var opponent: int = targets.opponent_id() if playing and engaged else -1
	var name_text: String = targets.title_of(id)
	var condition: String = ""
	if engaged and (id < 0 or id == opponent):
		condition = vitals.opponent_condition()
		if name_text.is_empty():
			name_text = RoomChars.title({"name": vitals.opponent()})
	var own: String = without_riding(targets.state_words()) if playing else ""
	var on_you: int = targets.attackers() if playing else 0
	var pinned: String = ""
	if on_you > 1:
		pinned = "%d on you" % on_you
	elif on_you == 1:
		pinned = "Pinned"
	elif engaged:
		pinned = "Free to leave"
	var doing: String = target_state(id)
	settle_pending()
	var held: String = buffer_name() if playing and engaged and (id < 0 or id == opponent) else ""
	var held_self: bool = is_self(held)
	var held_text: String = ""
	var own_shown: bool = playing and engaged and vitals != null and vitals.fraction("hp") >= 0.0
	var own_figures: String = vitals.figures("hp") if own_shown else ""
	var own_word: String = vitals.word("hp") if own_shown and own_figures.is_empty() else ""
	var own_share: float = vitals.fraction("hp") if own_shown else -1.0
	if held_self:
		held_text = "→ you"
	elif not held.is_empty():
		held_text = ("→ %s %s" % [RoomChars.title({"name": held}), vitals.buffer_condition().to_lower()]).strip_edges()
	var rescuable: bool = not held.is_empty() and not rescue_word().is_empty()
	var rescue_key: String = key_of(&"rescue") if rescuable and key_rescue_word() == rescue_word() else ""
	var ally: Dictionary = assist_ally() if playing else {}
	var helping: bool = not ally.is_empty() and ally_fighting(ally)
	var spared: String = FriendRules.words_of(verdict_of(id)) if playing else ""
	var friendly: bool = not spared.is_empty()
	var lost: bool = playing and targets.lost and id < 0
	var flee_text: String = with_key(flee_action(), FLEE_TEXT)
	var hit_text: String = spared if friendly else with_key(&"attack", HIT_TEXT)
	var sends: String = TargetState.NO_TARGET_WORDS if lost else ("%s %s" % [TargetState.ATTACK_VERB, aim] if not aim.is_empty() else "")
	var beside: bool = playing and not aim.is_empty() and targets.aim_beside_friend()
	var labels: Dictionary[String, int] = {}
	if playing:
		labels = targets.room_labels()
	var can_label: bool = playing and not targets.label_command().is_empty() and not spared.begins_with(FriendRules.WORDS[FriendRules.FRIEND])
	var labelling: bool = playing and targets.label_waiting()
	var assist_words: String = "%s %s" % [ASSIST_TEXT, ally["title"]] if not ally.is_empty() else ASSIST_TEXT
	var assist_text: String = with_key(&"assist", assist_words) if not ally.is_empty() else assist_words
	var gesture: String = ""
	var escape_note: String = ESCAPE_TEXT % key_of(&"flee.hold") if playing and engaged and not key_of(&"flee.hold").is_empty() else ""
	var dying: Dictionary = save_candidate() if playing else {}
	var save_text: String = with_key(&"save", "%s %s" % [SAVE_TEXT, dying["title"]]) if not dying.is_empty() else ""
	var company: bool = playing and _hud != null and has_company()
	var mood_pills: Dictionary[String, Array] = mood_state(playing and engaged)
	var flee_answer: Dictionary = answer_of(&"flee") if playing else {}
	var flee_alpha: float = 1.0 if bool(flee_answer.get("held", false)) else minf(1.0, maxf(ActionNotice.alpha_of(flee_answer), ActionNotice.USELESS_ALPHA))
	var hit_alpha: float = ActionNotice.alpha_of(answer_of(&"attack", about(id))) if playing and not aim.is_empty() and not friendly else 1.0
	var label_keys: PackedStringArray = [key_of(&"label.target")]
	for label: String in label_buttons:
		label_keys.append(key_of(StringName("target.label." + label)))
	var assist_alpha: float = ActionNotice.alpha_of(answer_of(&"assist", about(int(ally.get("id", -1))) if int(ally.get("id", -1)) >= 0 else {"kind": "ally"})) \
		if not ally.is_empty() else 1.0
	var rescue_alpha: float = ActionNotice.alpha_of(answer_of(&"rescue", rescue_about())) if rescuable else 1.0
	var save_alpha: float = ActionNotice.alpha_of(answer_of(&"rescue", rescue_about(int(dying.get("occupant", -1))))) if not dying.is_empty() else 1.0
	var seen: String = "|".join(PackedStringArray([str(playing), aim, name_text, condition, doing, pinned, own, str(engaged),
		held_text, str(rescuable), str(ally.get("title", "")), str(ally.get("word", "")), str(helping), str(friendly),
		str(waiting("assist")), str(waiting("rescue")), flee_text, hit_text, assist_text, gesture, save_text, str(company),
		key_of(flee_action()), key_of(&"attack"), key_of(&"assist"), key_of(&"save"), rescue_key, escape_note,
		str(flee_alpha), str(hit_alpha), str(assist_alpha), str(rescue_alpha), str(save_alpha),
		sends, str(lost), str(beside), ",".join(PackedStringArray(labels.keys())), str(can_label), str(labelling),
		",".join(label_keys), str(mood_pills), key_of(&"mood.aggressive"), key_of(&"mood.wimpy"),
		str(own_shown), own_figures, own_word, str(own_share), str(vitals.estimated("hp") if own_shown else false), str(folded)]))
	if timed():
		inputs.animate(wait_step)
	if seen == _shown:
		return
	_shown = seen
	start_folding()
	KeyHints.set_hint(label_it, label_keys[0])
	label_it.visible = can_label or labelling
	label_it.disabled = labelling
	label_it.modulate.a = WAITING_ALPHA if labelling else 1.0
	HudStyle.tint(label_it, &"warning" if beside else &"text")
	var number: int = 0
	for label: String in label_buttons:
		number += 1
		label_buttons[label].visible = labels.has(label)
		KeyHints.set_hint(label_buttons[label], label_keys[number])
	for which: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		if friendly:
			hit.add_theme_color_override(which, HudStyle.ink(hit, &"warning"))
		else:
			hit.remove_theme_color_override(which)
	KeyHints.set_hint(flee, escape_note if not escape_note.is_empty() else key_of(flee_action()))
	KeyHints.set_hint(hit, key_of(&"attack"))
	KeyHints.set_hint(assist, key_of(&"assist") if not ally.is_empty() else "")
	KeyHints.set_hint(save, key_of(&"save"))
	KeyHints.set_hint(buffer, KeyHints.worded(rescue_key, "rescue") if not rescue_key.is_empty() else "")
	flee.text = flee_text
	hit.text = hit_text
	place_escape(gesture)
	assist.text = assist_text
	assist.disabled = ally.is_empty() or waiting("assist")
	assist.modulate.a = WAITING_ALPHA if waiting("assist") else assist_alpha
	flee.modulate.a = flee_alpha
	hit.modulate.a = hit_alpha
	save.text = save_text
	save.visible = not save_text.is_empty()
	save.disabled = waiting("rescue")
	save.modulate.a = WAITING_ALPHA if waiting("rescue") else save_alpha
	calls.visible = company
	for word: String in mood_buttons:
		var pill: Button = mood_buttons[word]
		pill.visible = bool(mood_pills[word][0])
		pill.disabled = bool(mood_pills[word][1])
		pill.modulate.a = WAITING_ALPHA if pill.disabled else 1.0
		KeyHints.set_hint(pill, key_of(StringName("mood." + word)))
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
	target.text = name_text
	target.visible = not name_text.is_empty()
	word.text = sends
	word.visible = not sends.is_empty()
	HudStyle.tint(word, &"warning" if lost or beside else &"text_dim")
	health.visible = not name_text.is_empty()
	var share: float = TargetMarker.fill_of(condition, maxf(health.size.x, HEALTH_SIZE.x) - 2.0) if not condition.is_empty() else -1.0
	health.set_state(share, condition.capitalize(), "", false, "")
	health.set_danger(false)
	own_health.visible = own_shown
	own_health.set_state(own_share, own_word, own_figures, own_shown and vitals.estimated("hp"), "")
	add_theme_stylebox_override("panel", _fight_ground if playing and engaged else _ground)
	state.text = doing
	state.visible = not doing.is_empty() and not is_folded(state)
	fight.text = pinned
	fight.visible = not pinned.is_empty() and not is_folded(fight)
	HudStyle.tint(fight, &"warning" if on_you > 0 else &"text_dim")
	pose.text = own
	pose.visible = not own.is_empty() and not is_folded(pose)
	hit.disabled = aim.is_empty() and not lost
	var show: bool = playing and (engaged or helping or not dying.is_empty())
	if show != visible:
		visible = show
		shown_changed.emit(show)
	if not (show and engaged) and folded > 0:
		folded = 0
		_shown = ""
		inputs.touch()

func is_folded(part: Control) -> bool:
	var at: int = FOLD_ORDER.find(String(part.name))
	return at >= 0 and at < folded

func fold_to_fit() -> void:
	if _hud == null or not visible or size.x <= 0.0 or folded >= FOLD_ORDER.size() or not in_fight():
		return
	if full_width() > size.x + 0.5:
		folded += 1
		_shown = ""
		refresh()

func unfold() -> void:
	if folded > 0:
		folded = 0
		_shown = ""
		inputs.touch()

static func without_riding(words: String) -> String:
	var parts: PackedStringArray = []
	for part: String in words.split(" · ", false):
		if part != "Riding":
			parts.append(part)
	return " · ".join(parts)

func target_state(id: int) -> String:
	if id < 0 or targets.chars == null or not targets.chars.occupants.has(id):
		return ""
	var mob: Dictionary = targets.chars.occupants[id]
	var parts: PackedStringArray = []
	var view: EntityView = targets.occupants.view_of(id) if targets.occupants != null else null
	if view != null and view.target() == "bashed":
		parts.append("Bashed")
	var position: Variant = mob.get("position")
	if position is String and not (position as String).is_empty() \
			and not (position as String).to_lower() in ["standing", "fighting"]:
		parts.append((position as String).capitalize())
	if RoomChars.fights_you(mob):
		parts.append("Fighting you")
	elif RoomChars.in_combat(mob):
		parts.append("Fighting")
	if view != null and view.casting:
		parts.append("Casting")
	return " · ".join(parts)
