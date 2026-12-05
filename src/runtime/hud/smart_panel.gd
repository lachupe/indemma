class_name SmartPanel
extends VBoxContainer

# The smart panel (TODO 8.13 steps 4 and 5, docs/current/session-and-protocol.md, "Quick actions and armed actions"; the user: "just keep clicking
# here and you do the right thing"): one large button with two small alternatives, on the band's upper row at its
# left end, the followers' orders to its right.
#
#     ( armed: Assist Gandalf )                               <- armed actions, outlined pills (a click cancels)
#   ┌──────────────────────────┐
#   │ Rescue Gandalf         ◦ │ ( Flee ◦ ) ( Bash Big orc )  <- the large button, why under it; two alternatives
#   │ wounded · fought by Orc  │
#   └──────────────────────────┘
#
# Which action is offered is the ranking's (data/ui/smart_panel.json, read in its order by ActionModel.ranked() and
# choose()); this file says what the ranking cannot know from the facts (whom a rescue or an assist would be for,
# the fight action in slot 1 and its exact target) and shows the answer. With nothing urgent the large button is
# flat and dim and says the state ("Standing · nothing to do"); it never goes away while a character is in the
# game, so the eye finds it in the same place.
#
# Two things in one node since 2026-10-02 (the user: "hide this panel for the time being ... Or maybe you can draw
# the quick actions somewhere else, like right below the minimap", and then chose the strip of three cells):
#   - the quick actions themselves: the ranking taken afresh, the one press, the wait, the arming. They work while
#     `wanted` (set_wanted()), whoever shows them: the strip under the minimap (QuickStrip, View › Quick actions,
#     on as shipped), which draws shown_large and shown_alts and calls press_large(), press_alt(), arm() and
#     cancel() here, so that there is one ranking, one press and one wait; or
#   - the panel on the band's upper row, drawn only while `band` is set as well (set_band(), Hud.
#     set_band_panel_shown(); no menu entry: it is kept for its tests and for comparison).
# With neither wanted nothing is asked of the ranking, the keys and the right click that arms do nothing, and
# nothing stays armed, since nothing would show it. The band's own buttons ask the model themselves, as before.
#
# A press sends at most one command, through the very function the band's own button calls, so there is one
# implementation, one wait and one question to the action model each:
#     rescue        TargetBar.press_save() / press_rescue()      assist        TargetBar.request_assist()
#     flee          TargetBar.press_flee()                       fight         ActionButtons.use() (slot 1)
#     order.assist  OrderBar.press()                             wake, stand, rest, ride, lead: posture(), here
#     place         DoorRow.press_place() (step 6: the place action that applies, "Melt the ice")
# While that action waits for MUME the large button fades and says "… Rescue Gandalf" and takes no click. When
# MUME answers the ranking is taken afresh, so the next press does the next right thing: Wake, Stand, Assist. A
# block of the model's is said on the line over the band (ActionNotice), as for any button.
#
# Armed (the user, 2026-10-01, option A; MUME's rules forbid scripts that answer what is perceived): arming only
# makes the panel watch for an action to become possible and light it. The small ring on an alternative, or at
# the large button's right edge, arms the action it stands by (the ring at the large button and the `smart.arm`
# key arm the first alternative that is not yet possible); so does a right click on a band button whose action is
# not possible now. An armed action is an outlined pill over the panel, "armed: Assist Gandalf". The moment the
# model calls it available it stands on the large button, lit, "Assist Gandalf — NOW", pulsing warm for two
# seconds, and waits for the press. **Nothing is ever sent from here without a press**: every send is in press(),
# and press() is called only by a click or a key.
#
# The keys (FightKeys: `smart.do`, `smart.alt1`, `smart.alt2`, `smart.arm`, all unbound) call press_large(),
# press_alt() and arm_first(), which the clicks call; with the quick actions off they do nothing.

## The panel came into view or went out of it: the HUD lays the bottom out again.
signal shown_changed(on: bool)

const LARGE_SIZE := Vector2(196.0, 34.0)
const ALT_SIZE := Vector2(112.0, 20.0)
const RING: float = 15.0
const PENDING_TEXT: String = "… %s"
const NOW_TEXT: String = "%s — NOW"
const ARMED_TEXT: String = "armed: %s"
const NOT_YET_TEXT: String = "%s: not yet · the ring arms it"
const ARM_NOTE: String = "arm: light it when possible"
const CANCEL_NOTE: String = "click: cancel"
const WAITING_ALPHA: float = 0.45
const NOT_YET_ALPHA: float = 0.62
const FLAT_ALPHA: float = 0.7
## How long a press waits for MUME where the band keeps no wait of its own.
const AWAIT_SECONDS: float = 5.0
const WAITS: Dictionary[String, float] = {"flee": 1.5, "fight": 1.0}
## MUME's words for a condition that is wounded or worse (CharVitals.HP_WORDS).
const WOUNDED: PackedStringArray = ["wounded", "bad", "awful", "dying"]
## What the panel sends itself: the postures no band button has. `lead` is the Dismount offered beside a room that
## takes no mounts (step 3): it gets the character down and keeps the mount following.
const POSTURES: PackedStringArray = ["wake", "stand", "rest", "ride", "lead"]
## Between an alternative's words and its why, where its row asks for both: "Dismount · no riding east".
const ALT_WHY: String = "%s · %s"
const ALT_PAD: float = 22.0
const WARM := Color(0.93, 0.66, 0.36)

## The small ring that arms: empty while not armed, filled while armed.
class Ring extends Button:
	var on: bool = false

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_STOP
		for style: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(style, StyleBoxEmpty.new())

	func set_on(value: bool) -> void:
		if on != value:
			on = value
			queue_redraw()

	func _draw() -> void:
		var centre: Vector2 = size * 0.5
		var colour: Color = HudStyle.ink(null, &"warning") if on else (HudStyle.ink(null, &"title") if is_hovered() else HudStyle.ink(null, &"text_dim"))
		draw_arc(centre, 4.0, 0.0, TAU, 20, colour, 1.3, true)
		if on:
			draw_circle(centre, 2.0, colour)

var hud: Hud
var targets: TargetState
var target: TargetBar
var orders: OrderBar
var doors: DoorRow
var group: GroupState
var send: Callable
var gate: SessionGate
var model: ActionModel
## Whether the quick actions are shown anywhere (the strip under the minimap, or this panel on the band): on as
## shipped, for the strip. Off, nothing is ranked, pressed or armed.
var wanted: bool = true
## Whether the panel itself is drawn on the band's upper row, while wanted.
var band: bool = false

var pills := HBoxContainer.new()
var body := PanelContainer.new()
var row := HBoxContainer.new()
var large := Button.new()
## The large button's two lines: the action and whom it is for, and why.
var title := HudStyle.label("", HudStyle.BODY_SIZE, &"text")
var why := HudStyle.label("", HudStyle.TINY_SIZE, &"text_dim")
var large_ring := Ring.new()
var alts: Array[Button] = []
var alt_rings: Array[Ring] = []
var alt_slots: Array[Control] = []

## The ranking as last taken: every offer, the large one and the alternatives.
var offers: Array[Dictionary] = []
var shown_large: Dictionary = {}
var shown_alts: Array[Dictionary] = []
## The press that waits for MUME's answer: {same, do, words, at, sign, wait}; empty for none.
var pending: Dictionary = {}
## How many commands the panel's presses have sent (a press sends one or none).
var sends: int = 0
var _used: bool = false
var _rows: Array[ActionButtons] = []
var _ranked: String = ""
var _shown: String = ""
var _styles: Dictionary = {}

func _init() -> void:
	name = "SmartPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 2)
	pills.name = "Armed"
	pills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pills.add_theme_constant_override("separation", 4)
	pills.visible = false
	add_child(pills)
	body.name = "Body"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_stylebox_override("panel", HudStyle.soft_panel(&"surface_soft", HudStyle.ROUND, 4.0, 2.0))
	add_child(body)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	body.add_child(row)
	HudStyle.soft_button(large, "", HudStyle.BODY_SIZE, 7)
	large.name = "Large"
	large.custom_minimum_size = LARGE_SIZE
	large.clip_contents = true
	large.pressed.connect(press_large)
	var normal: StyleBoxFlat = (HudStyle.theme_box(large, &"normal") as StyleBoxFlat).duplicate()
	normal.bg_color = Color(0.22, 0.23, 0.23, 0.62)
	var flat_style: StyleBoxFlat = normal.duplicate()
	flat_style.bg_color = Color(0.14, 0.15, 0.15, 0.3)
	var lit: StyleBoxFlat = normal.duplicate()
	lit.bg_color = Color(0.42, 0.27, 0.12, 0.8)
	lit.border_color = WARM
	lit.set_border_width_all(1)
	_styles = {"normal": normal, "flat": flat_style, "lit": lit}
	var lines := VBoxContainer.new()
	lines.name = "Lines"
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override("separation", -3)
	lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	lines.offset_left = 9.0
	lines.offset_right = -RING - 3.0
	large.add_child(lines)
	title.name = "Title"
	why.name = "Why"
	for line: Label in [title, why]:
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.clip_text = true
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lines.add_child(line)
	large_ring.name = "ArmRing"
	large_ring.pressed.connect(arm_first)
	large.add_child(large_ring)
	large.resized.connect(place_rings)
	row.add_child(large)
	for index: int in range(2):
		var slot := Control.new()
		slot.name = "Alt%d" % (index + 1)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.custom_minimum_size = ALT_SIZE
		slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var alt := Button.new()
		HudStyle.soft_button(alt, "")
		alt.name = "Button"
		alt.clip_text = true
		alt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		alt.pressed.connect(press_alt.bind(index))
		alt.gui_input.connect(on_alt_input.bind(index))
		var ring := Ring.new()
		ring.name = "ArmRing"
		ring.pressed.connect(toggle_arm.bind(index))
		slot.add_child(alt)
		slot.add_child(ring)
		slot.resized.connect(place_rings)
		row.add_child(slot)
		alts.append(alt)
		alt_rings.append(ring)
		alt_slots.append(slot)
	visible = false

## The fight, the way a command goes to MUME, whether a character is in the game, the group; and the HUD the
## panel stands on, whose fight line, order row and slots it presses.
func bind(on: Hud, source: TargetState, sender: Callable, session_gate: SessionGate, group_state: GroupState = null) -> void:
	hud = on
	targets = source
	send = sender
	gate = session_gate
	group = group_state
	target = on.target if on != null else null
	orders = on.orders if on != null else null
	doors = on.doors if on != null else null
	# A right click on a band button whose action is not possible now arms it.
	if target != null and not target.assist.gui_input.is_connected(on_band_input):
		target.assist.gui_input.connect(on_band_input.bind("assist"))
		target.flee.gui_input.connect(on_band_input.bind("flee"))
		target.buffer.gui_input.connect(on_band_input.bind("rescue"))
		target.save.gui_input.connect(on_band_input.bind("rescue"))
	if orders != null and orders.buttons.has("assist") and not orders.buttons["assist"].gui_input.is_connected(on_band_input):
		orders.buttons["assist"].gui_input.connect(on_band_input.bind("order.assist"))
	_ranked = ""
	refresh()

## The action model the ranking is the rules of, and every press is asked of (see the head of the file).
func bind_actions(source: ActionModel) -> void:
	model = source
	if model != null and model.ranking.is_empty():
		model.load_ranking()
	_ranked = ""
	_shown = ""

## The panel on the band's upper row, or only the quick actions behind it (the strip draws them).
func set_band(on: bool) -> void:
	if band == on:
		return
	band = on
	_shown = ""
	refresh()

## Whether the quick actions are at work now: wanted, a character in the game, the model bound.
func live() -> bool:
	return wanted and playing() and model != null

## The quick actions on or off, for whoever shows them. Switched off, what was armed is armed no more: what would
## say so goes with them.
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

# -- What the ranking cannot know from the facts ------------------------------------------------------------------

## The row and the entry of slot 1, the player's fight action: [row, entry], or [].
func fight_slot() -> Array:
	return hud.fight_keys().slot_entry(1) if hud != null else []

## The title of whoever `mob` is fighting, as Room.Chars names it, and whether that is a player: [title, player].
func opponent_of(chars: RoomChars, id: int) -> Array:
	if chars == null or not chars.occupants.has(id):
		return ["", false]
	var aim: Variant = chars.occupants[id].get("fighting")
	if (aim is float or aim is int) and chars.occupants.has(int(aim)):
		return [RoomChars.title(chars.occupants[int(aim)]), RoomChars.is_player(chars.occupants[int(aim)])]
	# Nobody the ally names: whoever fights the ally.
	for other: int in chars.occupants:
		var theirs: Variant = chars.occupants[other].get("fighting")
		if other != id and (theirs is float or theirs is int) and int(theirs) == id:
			return [RoomChars.title(chars.occupants[other]), RoomChars.is_player(chars.occupants[other])]
	return [RoomChars.title({"name": aim}) if aim is String and not CombatFeed.is_you(aim as String) else "", false]

## Whom Assist would help now: the one the fight line names (the figure picked, else the leader) while that one
## fights, else the first ally in the room who does; the fight line's own where nobody fights. {word, title, id}.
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

## What the panel hands the ranking beside the facts (ActionModel.ranked()'s `context`).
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
	# Rescue: the member worst off and being fought (the fight line's Save), else the opponent's buffer when that is
	# an ally wounded or worse; not yet, the ally the fight line names.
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
	# Assist.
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
	# The fight action: slot 1, at the exact target.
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
	# The followers' assist.
	if orders != null:
		var opponent: int = targets.opponent_id() if target.in_fight() else -1
		found["order_ready"] = orders.has_followers() and orders.first_does().is_empty() and not orders.command_of("assist").is_empty()
		found["order_versus_player"] = chars != null and chars.occupants.has(opponent) and RoomChars.is_player(chars.occupants[opponent])
		about["order"] = OrderBar.ORDER_ABOUT
	# The place action that applies (step 6, the ranking's row 11): the door row's first, which it shows lit.
	var place: Dictionary = doors.place_offer(0) if doors != null and doors.visible else {}
	if not place.is_empty() and bool(place["sure"]):
		found["place_ready"] = true
		found["place_words"] = str(place["label"])
		found["place_verb"] = str(place["label"]).get_slice(" ", 0)
		found["place_why"] = str(place["command"])
		found["place_name"] = str(place["id"])
	# Riding beside a room that takes no mounts (step 3): the sides, for "Dismount · no riding east".
	var noride: PackedStringArray = model.noride_ways() if model != null else PackedStringArray()
	if not noride.is_empty():
		found["noride_ahead"] = true
		found["noride_dirs"] = ", ".join(noride)
	return found

# -- The ranking, taken afresh ------------------------------------------------------------------------------------

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.smart_panel")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.smart_panel")

func process_frame_work(_delta: float) -> void:
	refresh()

func refresh() -> void:
	var at_work: bool = live()
	var show: bool = at_work and band
	if show != visible:
		visible = show
		shown_changed.emit(show)
	if not at_work:
		if not pending.is_empty() or not _shown.is_empty() or not offers.is_empty():
			pending = {}
			_shown = ""
			_ranked = ""
			offers = []
			shown_large = {}
			shown_alts = []
		return
	settle_pending()
	sent_by_hand()
	# Twice a second at least: the seconds of a bash and of an armed action count down.
	var given: Dictionary = context()
	var asked: String = "%d|%d|%s" % [model.revision, int(now() * 2.0), given]
	if asked != _ranked:
		_ranked = asked
		offers = model.ranked(null, given)
		model.settle_armed(offers, given)
		var chosen: Dictionary = model.choose(offers, alts.size())
		shown_large = chosen["large"]
		shown_alts = chosen["alts"]
	if show:
		show_offers()

## The armed actions whose action went by the band's own button or key: armed no more.
func sent_by_hand() -> void:
	for entry: Dictionary in model.armed().duplicate():
		var waits: bool = false
		match str(entry["do"]):
			"assist": waits = target != null and target.waiting("assist")
			"rescue": waits = target != null and target.waiting("rescue")
			"order.assist": waits = orders != null and orders.waiting("assist")
		if waits:
			model.disarm(str(entry["key"]), "sent")

# -- Pressing -----------------------------------------------------------------------------------------------------

## A click on the large button, and the `smart.do` key.
func press_large() -> bool:
	return press(shown_large) if pending.is_empty() else false

## A click on an alternative, and the `smart.alt1` and `smart.alt2` keys.
func press_alt(index: int) -> bool:
	return press(shown_alts[index]) if index >= 0 and index < shown_alts.size() else false

## Does an offer, as the band's own button does: at most one command, and only here. True when one went. Nothing
## out of the game, with the panel off, for an offer that only says the state or is not yet possible, or while the
## same action waits for MUME.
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
		"place":
			went = doors != null and doors.press_place(0)
		_:
			went = posture(doing)
	if went:
		sends += 1
		pending = {"same": ActionModel.same_as(offer), "do": doing, "words": str(offer["words"]), "at": now(),
			"sign": model.signature(model.current_facts()), "wait": float(WAITS.get(doing, AWAIT_SECONDS))}
		# Sent by hand: an armed action of this kind for this one is armed no more.
		for entry: Dictionary in model.armed().duplicate():
			if str(entry["do"]) == doing and str(entry["name"]) == str(offer["name"]) and int(entry["figure"]) == int(offer["figure"]):
				model.disarm(str(entry["key"]), "sent")
		_ranked = ""
		refresh()
	return went

## Slot 1's own press (ActionButtons.use(): the exact target, the friends' block, the model's question).
func use_slot() -> bool:
	var slot: Array = fight_slot()
	if slot.is_empty():
		return false
	var buttons: ActionButtons = slot[0]
	if not buttons in _rows:
		_rows.append(buttons)
		buttons.used.connect(func(_entry: String) -> void: _used = true)
	_used = false
	buttons.use(slot[1])
	return _used

## Wake, stand, rest and ride: the panel's own, since no band button sends them. The model is asked first, as by
## every control (a checked block stops the first press and says why).
func posture(verb: String) -> bool:
	if not verb in POSTURES or not send.is_valid() or not model.press(StringName(verb)):
		return false
	var went: Variant = send.call(verb)
	return went == null or bool(went)

## The wait is over when MUME answered: the fight line's or the order row's own wait ended, or for the others a
## fact or a timed state changed, or the seconds passed.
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

# -- Arming -------------------------------------------------------------------------------------------------------

## Arms an offer, or says on the line over the band why not. Nothing is sent. Nothing is armed with the panel off.
func arm(offer: Dictionary) -> bool:
	if not wanted or model == null or offer.is_empty() or not playing():
		return false
	var refused: String = model.arm(offer)
	if not refused.is_empty() and hud != null:
		hud.notice().say("%s: %s" % [str((offer.get("arm_offer", offer) as Dictionary)["words"]), refused])
	_ranked = ""
	refresh()
	return refused.is_empty()

## The ring at the large button, and the `smart.arm` key: the first alternative that is not yet possible and not
## armed is armed.
func arm_first() -> bool:
	var first: Dictionary = first_armable()
	return arm(first) if not first.is_empty() else false

func first_armable() -> Dictionary:
	for offer: Dictionary in shown_alts + offers:
		var key: String = str(offer.get("arm_key", ""))
		if not key.is_empty() and not model.is_armed(key):
			return offer
	return {}

## The ring on an alternative: arms it, or with it armed takes that back.
func toggle_arm(index: int) -> void:
	if index >= shown_alts.size() or model == null:
		return
	var key: String = str(shown_alts[index].get("arm_key", ""))
	if not key.is_empty() and model.is_armed(key):
		cancel(key)
	else:
		arm(shown_alts[index])

## A click on an armed action's pill: armed no more.
func cancel(key: String) -> void:
	if model != null and model.disarm(key, "cancel"):
		_ranked = ""
		refresh()

func on_alt_input(event: InputEvent, index: int) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT and index < shown_alts.size():
		arm(shown_alts[index])
		alts[index].accept_event()

## A right click on a band button (Assist, Flee, the buffer, Save, the followers' Assist): its action, where it is
## not possible now, is armed.
func on_band_input(event: InputEvent, doing: String) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
		arm_action(doing)

func arm_action(doing: String) -> bool:
	for offer: Dictionary in offers:
		if str(offer["do"]) == doing and not str(offer.get("arm_key", "")).is_empty():
			return arm(offer)
	return false

# -- What it shows ------------------------------------------------------------------------------------------------

## The large button's first line as it stands.
func large_text() -> String:
	return title.text

func place_rings() -> void:
	large_ring.size = Vector2(RING, RING)
	large_ring.position = Vector2(large.size.x - RING - 3.0, roundf((large.size.y - RING) * 0.5))
	for index: int in range(alts.size()):
		var slot: Control = alt_slots[index]
		var ringed: bool = alt_rings[index].visible
		alts[index].position = Vector2.ZERO
		alts[index].size = Vector2(slot.size.x - (RING + 1.0 if ringed else 0.0), slot.size.y)
		alt_rings[index].size = Vector2(RING, RING)
		alt_rings[index].position = Vector2(slot.size.x - RING, roundf((slot.size.y - RING) * 0.5))

func show_offers() -> void:
	var waiting: bool = not pending.is_empty()
	var lit: bool = not waiting and bool(shown_large.get("lit", false))
	var flat: bool = not waiting and bool(shown_large.get("flat", false))
	var state: bool = not waiting and bool(shown_large.get("state", false)) and not flat
	var first: String = PENDING_TEXT % str(pending["words"]) if waiting else str(shown_large.get("words", ""))
	if lit:
		first = NOW_TEXT % first
	var second: String = "" if waiting else str(shown_large.get("why", ""))
	var alpha: float = WAITING_ALPHA if waiting else (FLAT_ALPHA if flat else (1.0 if lit else ActionNotice.alpha_of(shown_large.get("answer", {}) as Dictionary)))
	var armable: Dictionary = first_armable()
	var armed: Array[Dictionary] = model.armed()
	var parts: PackedStringArray = [first, second, str(lit), str(flat), str(state), str(alpha), str(not armable.is_empty()),
		"", ""]
	for offer: Dictionary in shown_alts:
		parts.append("%s|%s|%s|%s|%s" % [alt_text(offer), offer["now"], offer.get("arm_key", ""), model.is_armed(str(offer.get("arm_key", ""))),
			ActionNotice.alpha_of(offer.get("answer", {}) as Dictionary)])
	for entry: Dictionary in armed:
		parts.append("%s|%s" % [entry["key"], pill_text(entry)])
	var seen: String = "\n".join(parts)
	pulse(lit)
	if seen == _shown:
		return
	_shown = seen
	title.text = first
	why.text = second
	why.visible = not second.is_empty()
	var colour: Color = WARM if lit else (HudStyle.ink(null, &"warning") if state else (HudStyle.ink(null, &"text_dim") if flat else HudStyle.ink(null, &"text")))
	title.add_theme_color_override("font_color", colour)
	var style: StyleBox = _styles["lit" if lit else ("flat" if flat else "normal")]
	for which: String in ["normal", "disabled"]:
		large.add_theme_stylebox_override(which, style)
	large.modulate.a = alpha
	large_ring.visible = not armable.is_empty()
	# Its keys are unbound until FEAT.370 (place actions in the quick panel); the cells stay clickable.
	KeyHints.set_hint(large, "")
	KeyHints.set_hint(large_ring, KeyHints.worded("", ARM_NOTE))
	for index: int in range(alts.size()):
		var has: bool = index < shown_alts.size()
		var offer: Dictionary = shown_alts[index] if has else {}
		var key: String = str(offer.get("arm_key", ""))
		var same: bool = waiting and has and str(pending["same"]) == ActionModel.same_as(offer)
		alts[index].visible = has
		alts[index].text = alt_text(offer)
		# A row that says its why is given the room for it; the others keep the one width.
		var wide: float = ALT_SIZE.x
		if has and bool(offer.get("alt_why", false)):
			var font: Font = alts[index].get_theme_font("font")
			wide = maxf(wide, ceilf(font.get_string_size(alts[index].text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, alts[index].get_theme_font_size("font_size")).x + ALT_PAD))
		if alt_slots[index].custom_minimum_size.x != wide:
			alt_slots[index].custom_minimum_size.x = wide
		alts[index].modulate.a = WAITING_ALPHA if same else (NOT_YET_ALPHA if has and not bool(offer["now"]) else ActionNotice.alpha_of(offer.get("answer", {}) as Dictionary))
		alt_rings[index].visible = has and not key.is_empty()
		alt_rings[index].set_on(not key.is_empty() and model.is_armed(key))
		KeyHints.set_hint(alts[index], "")
		KeyHints.set_hint(alt_rings[index], ARM_NOTE if alt_rings[index].visible else "")
	draw_pills(armed)
	place_rings()

## What an alternative's small button says: its words, and its why after them where its row asks for that.
static func alt_text(offer: Dictionary) -> String:
	var words: String = str(offer.get("words", ""))
	var reason: String = str(offer.get("why", ""))
	return ALT_WHY % [words, reason] if bool(offer.get("alt_why", false)) and not reason.is_empty() else words

## "armed: Assist Gandalf", and its seconds in the last ten.
func pill_text(entry: Dictionary) -> String:
	var left: float = model.armed_left(str(entry["key"]))
	var words: String = ARMED_TEXT % str(entry["words"])
	return "%s · %d" % [words, ceili(left)] if left <= model.armed_countdown else words

## The armed actions, an outlined pill each, over the panel; a click cancels one.
func draw_pills(armed: Array[Dictionary]) -> void:
	var wanted: PackedStringArray = []
	for entry: Dictionary in armed:
		wanted.append(str(entry["key"]))
	var have: PackedStringArray = []
	for pill: Node in pills.get_children():
		if not pill.is_queued_for_deletion():
			have.append(str(pill.get_meta(&"armed_key", "")))
	if have != wanted:
		for pill: Node in pills.get_children():
			pills.remove_child(pill)
			pill.queue_free()
		for entry: Dictionary in armed:
			var pill := Button.new()
			HudStyle.soft_button(pill, "", HudStyle.TINY_SIZE)
			var outline := HudStyle.soft_panel(Color(0.10, 0.08, 0.05, 0.5), HudStyle.ROUND, 7.0, 1.0)
			outline.border_color = WARM
			outline.set_border_width_all(1)
			for which: String in ["normal", "hover", "pressed", "disabled"]:
				pill.add_theme_stylebox_override(which, outline)
			pill.add_theme_color_override("font_color", WARM)
			pill.set_meta(&"armed_key", str(entry["key"]))
			pill.pressed.connect(cancel.bind(str(entry["key"])))
			KeyHints.set_hint(pill, CANCEL_NOTE)
			pills.add_child(pill)
	var index: int = 0
	for pill: Node in pills.get_children():
		if not pill.is_queued_for_deletion() and index < armed.size():
			(pill as Button).text = pill_text(armed[index])
			index += 1
	pills.visible = not armed.is_empty()

## The warm pulse of a lit action: for the model's lit_seconds the large button's own drawing breathes, then stays lit.
func pulse(lit: bool) -> void:
	var colour: Color = pulse_colour(lit)
	if large.self_modulate != colour:
		large.self_modulate = colour

## What the button of the large offer is drawn through now: white, or within lit_seconds of its lighting the beat.
func pulse_colour(lit: bool) -> Color:
	var at: float = float(shown_large.get("lit_at", -1.0))
	var age: float = now() - at
	if not lit or at < 0.0 or age > model.lit_seconds:
		return HudStyle.fade(1.0)
	var beat: float = 0.5 + 0.5 * cos(age * TAU * 2.0)
	return HudStyle.fade(1.0).lerp(Color(1.5, 1.25, 0.9), beat)
