class_name OrderBar
extends PanelContainer

# The orders for the player's followers (TODO 12.0; the user, 2026-10-01: "huge support for playing with
# charmies"): a second row on the fight band, over the fight line, while a creature to order is with the player.
#
# When it is there (wanted(); the user's inn, 2026-10-02: the row with all its buttons and "You have no loyal
# subjects here." while the only follower was a horse, led and not in the group): only while at least one follower
# that takes orders is with the player -- a charmed or summoned creature (a creature of the group, or the
# followers package's kind charmie or summoned), following or refusing. Never for a mount alone, ridden or led,
# never for a player who follows, and not while every such follower is lost. MUME's "You have no loyal subjects
# here." (the model's learnt answer, or the package's `none-here`) hides it too, until a follower to order
# arrives; the reason line over the band has MUME's words meanwhile. The group's column may still list the horse.
#
#     ( all )( Assist Ctrl+F1 )( Hit Ctrl+F2 )( Kill Ctrl+F3 )( Bash Ctrl+F4 ) → 2.orc ( Rescue me Ctrl+F9 )( Stand Ctrl+F12 )( Rest )( Sleep )( Wake )( Flee )
#
# The buttons and their order are the user's own usage (his powwow files and logs: `order followers assist`, `hit`,
# `kill`, `bash`, `rescue <me>`, `stand`, `rest`, `sleep`, `wake`, `flee`, most used first). Each sends MUME's own
# `order`:
#
#     all     order followers <command>         the pill at the left end says "all"
#     one     order <label> <command>           the pill says "only <label>"; a click on it goes back to all
#
# "One" is the follower whose line was clicked in the group's column (GroupFrames, which keeps the choice and marks
# the line), or the one the `charmie.next` key stepped to. One follower is addressed by its label and by nothing
# else: MUME's `label` word, from the group's member or from Room.Chars. A follower without a label gets no order
# by a guessed "2.wolf"; instead the first button reads "Label it" and sends `label <its keyword> <word>` with the
# next free of one, two, three, pet, while its figure is in the room and no wild creature of its name stands
# there too; the other buttons wait for the label.
#
# Hit, Kill and Bash take the fight's target (the figure picked when that is nobody of the group, else the
# opponent; what to type for it as RoomChars.target_for() counts) and are disabled without one. The word stands
# after the three, small ("→ 2.orc"): with a follower's own figure picked the fight line is about the follower, and
# the orders still go at the opponent. "Rescue me" names
# the player's own character, and is disabled until MUME has named it. No bare `order`, and no order that MUME
# would have to ask about, is ever sent. Nothing is sent by itself: no automatic assist, group or label.
#
# Who the followers are, which of them is here and which can be ordered is FollowersState's to say (the group's
# `following`): the group's creatures, and with MMapper's followers package also a follower that is not in the
# group. `order followers ...` reaches those too. One of them picked, the first button reads "Group it" and sends
# `group <its keyword>`, the way "Label it" works, while one figure in the room can only be that follower; with a
# label it takes the other orders meanwhile (`order <label> ...`).
#
# A button pressed fades and takes no further press until MUME answers or AWAIT_SECONDS pass (as the fight line's
# Assist; the answers are listed at on_*()). With the package MUME's own answer to the order ends the wait at once
# (on_reply()): "Ok.", a refusal ("You failed to control X.": the refusing followers' lines flash, in the group's
# column), "You have no loyal subjects here." (the row goes: see above), "Order who to
# do what?" and "In your dreams, or what?" (the pill says so too). Without the package the wait ends as before.
#
# The keys are bindings to plain commands (FEAT.365: `Ctrl+F1=order $follower assist`, $follower being address()),
# and each button says in small type the key bound exactly to its command (command_line()). No tooltips.
#
# Whether an order can be given now is the action model's to say (TODO 8.13 step 2, docs/current/session-and-protocol.md, "Action rules";
# bind_actions()): asleep, bashed, no follower in the room, or a refusal MUME just gave ("You have no loyal
# subjects here.", learnt until a follower arrives or 30 s pass). The order buttons are then dimmed, not disabled,
# and the pill says why in MUME's own words; the first press sends nothing and the reason stands on the line over
# the band (ActionNotice), a second within a second sends anyway. This replaces the hard "nobody in reach" of a bar
# without a model, which stays as it was. What cannot be said without a guess (no target, no label, no door) and
# the waits stay hard.
#
# Folded (TODO 8.13 step 4): the smart panel stands at the left end of the same row, and where the two do not fit
# side by side the HUD folds this bar (set_folded()): the orders that have no key (Rest, Sleep, Wake and Flee, as
# shipped) leave the row for a strip that a "…" pill opens over itself and a second click closes. Their keys, were
# they given any, and press() work as before, folded or not.
#
# Open and Close (`order followers open <door>`) stand after Flee only while the bar was given a way to ask for the
# room's door word (`door`: the session binds the explorer's InputController.door_word(), which names the room's
# one door, the door faced, or MUME's own "exit") and that says a door is here. The word is used only as `door`
# gives it: MUME's rules forbid automatic actions on hidden doors (its 2006 news post, docs/current/session-and-protocol.md, "Place actions and doors"), so
# this bar never looks a door's name up in the map and never fills in a hidden door's name by itself.

## The bar came into view or went out of it: the HUD lays the bottom out again.
signal shown_changed(on: bool)

## The orders, in the bar's order: the key (its action is "order." + key), the button's words, MUME's verb, and
## whether it takes the fight's target or the player's own name.
const ORDERS: Array[Dictionary] = [
	{"key": "assist", "text": "Assist", "verb": "assist"},
	{"key": "hit", "text": "Hit", "verb": "hit", "target": true},
	{"key": "kill", "text": "Kill", "verb": "kill", "target": true},
	{"key": "bash", "text": "Bash", "verb": "bash", "target": true},
	{"key": "rescue", "text": "Rescue me", "verb": "rescue", "self": true},
	{"key": "stand", "text": "Stand", "verb": "stand"},
	{"key": "rest", "text": "Rest", "verb": "rest"},
	{"key": "sleep", "text": "Sleep", "verb": "sleep"},
	{"key": "wake", "text": "Wake", "verb": "wake"},
	{"key": "flee", "text": "Flee", "verb": "flee"},
]
## Open and Close, after the others while the room's door word is known (see `door`). They have no key.
const DOOR_ORDERS: Array[Dictionary] = [
	{"key": "open", "text": "Open", "verb": "open", "door": true},
	{"key": "close", "text": "Close", "verb": "close", "door": true},
]
## The words the user labels his followers with, in the order they are offered.
const LABELS: PackedStringArray = ["one", "two", "three", "pet"]
const ALL_TEXT: String = "all"
const ONE_TEXT: String = "only %s"
const UNLABELLED_TEXT: String = "only %s · no label"
const UNGROUPED_TEXT: String = "only %s · not grouped"
const LABEL_TEXT: String = "Label it"
const GROUP_TEXT: String = "Group it"
## The waits that stand for the Label-it and the Group-it button.
const LABEL_KEY: String = "label"
const GROUP_KEY: String = "group"
## What the pill says for NOTICE_SECONDS after MUME's answer to an order that reached nobody or was not understood.
const NOTICES: Dictionary[String, String] = {"none-here": "no followers here", "syntax": "order who to do what?", "asleep": "you are asleep"}
const NOTICE_SECONDS: float = 2.0
## The rules' row for MUME's "You have no loyal subjects here." (data/ui/action_rules.json).
const NOBODY_RULE: String = "order.nobody_here"
const NOBODY_RESULT: String = "none-here"
const AWAIT_SECONDS: float = 5.0
const WAITING_ALPHA: float = 0.45
## The pill the folded orders are behind.
const MORE_TEXT: String = "…"
## The orders a change of a follower's position answers.
const POSTURES: Array[String] = ["stand", "rest", "sleep", "wake"]

## One order's button: its words, and after them its key in small type while it has one.
class OrderButton extends Button:
	var words: String = ""
	var hint: String = ""
	var key_label := HudStyle.label("", HudStyle.TINY_SIZE, &"text_dim")

	func _init() -> void:
		HudStyle.soft_button(self, "")
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		key_label.name = "Key"
		key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		key_label.visible = false
		add_child(key_label)
		resized.connect(place_key)

	func show_words(said: String, key_hint: String) -> void:
		if said == words and key_hint == hint and text == said:
			return
		words = said
		hint = key_hint
		text = said
		# The key is the button's hint, shown while Alt is held (KeyHints), not a label on it.
		key_label.text = key_hint
		key_label.visible = false
		KeyHints.set_hint(self, key_hint)
		custom_minimum_size = Vector2.ZERO
		if key_label.visible:
			key_label.reset_size()
			custom_minimum_size = Vector2(get_minimum_size().x + key_label.get_combined_minimum_size().x + 5.0, 0.0)
		place_key()

	## The key at the button's right end, on the words' line.
	func place_key() -> void:
		if not key_label.visible:
			return
		var room: Vector2 = key_label.get_combined_minimum_size()
		var margin: float = get_theme_stylebox("normal").get_content_margin(SIDE_RIGHT)
		key_label.size = room
		key_label.position = Vector2(size.x - margin - room.x, roundf((size.y - room.y) * 0.5) + 1.0)

var targets: TargetState
## Sends a command to MUME (the explorer's send_to_mume).
var send: Callable
## Whether a character is in the game now.
var gate: SessionGate
var group: GroupState
## The followers and the state of each (the group's `following`): who can be ordered, and MUME's answers.
var following: FollowersState
## The group's column, which keeps which follower is the one and knows the followers' labels and figures.
var frames: GroupFrames
## The resolver the buttons' keys are read from; null for none, and then the buttons carry no key.
var bindings: InputBindings
## What to call the room's door in a command ("gate", or MUME's "exit" for any door), "" in a room with none.
## Unbound, there is no Open and no Close.
var door: Callable
## The seconds now, for the waits; the engine's clock unless a test gives another.
var clock: Callable
## What the character can do now (bind_actions()); null for a bar that asks nobody.
var model: ActionModel
## What an order is about, for the model: one of the player's own followers.
const ORDER_ABOUT: Dictionary = {"kind": "follower"}
## The orders that name the fight's target.
const TARGET_ORDERS: PackedStringArray = ["hit", "kill", "bash"]

var row := HBoxContainer.new()
## "all", or "only one": whom the orders go to. A click goes back to all.
var mode := Button.new()
## Whom Hit, Kill and Bash would be sent at, after the three: "→ 2.orc".
var aim := HudStyle.label("", HudStyle.TINY_SIZE, &"text_dim")
## Order key -> its button.
var buttons: Dictionary[String, OrderButton] = {}
## Whether the orders that have no key are folded away behind `more` (set_folded()), and whether their strip is open.
var folded: bool = false
var more_open: bool = false
## "…": opens the strip of the folded orders over itself.
var more := Button.new()
var more_box := PanelContainer.new()
var more_row := HBoxContainer.new()
## What waits for MUME's answer: order key (or LABEL_KEY, GROUP_KEY) -> {"at": seconds, "target": Room.Chars id or
## -1, "command": the line sent}.
var pending: Dictionary = {}
## What the pill says instead of whom the orders go to, and until when (seconds); "" for nothing.
var notice: String = ""
var notice_until: float = 0.0
## The follower orders go to while no column keeps it (a bar standing alone).
var _own_pick: int = 0
## MUME said nobody here takes orders ("You have no loyal subjects here.": the model's learnt answer, or the
## package's `none-here`): the row is hidden while the followers with the player stay the ones they were then
## (`_nobody_key`), and shown again when one arrives. `_nobody_stood` is whether the learnt answer stood last time.
var _nobody: bool = false
var _nobody_key: String = ""
var _nobody_stood: bool = false
var _shown: String = ""
var _feed: CombatFeed
var _chars: RoomChars
var _mode_styles: Dictionary = {}

func _init() -> void:
	name = "OrderBar"
	add_theme_stylebox_override("panel", HudStyle.soft_panel(&"surface_soft", HudStyle.ROUND, 4.0, 2.0))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	HudStyle.soft_button(mode, ALL_TEXT, HudStyle.TINY_SIZE)
	mode.name = "Mode"
	mode.pressed.connect(func() -> void: pick(0))
	# The pill of one: the warm ground of the picked follower's line.
	var one_style: StyleBoxFlat = (HudStyle.theme_box(mode, &"normal") as StyleBoxFlat).duplicate()
	one_style.bg_color = HudStyle.ground(self, &"accent", HudStyle.PICKED_ALPHA)
	_mode_styles = {"all": HudStyle.theme_box(mode, &"normal"), "one": one_style}
	row.add_child(mode)
	for order: Dictionary in ORDERS + DOOR_ORDERS:
		var key: String = order["key"]
		var button := OrderButton.new()
		button.name = key.capitalize()
		button.show_words(str(order["text"]), "")
		button.pressed.connect(press.bind(key))
		button.visible = not bool(order.get("door", false))
		row.add_child(button)
		buttons[key] = button
		if key == "bash":
			aim.name = "Aim"
			aim.mouse_filter = Control.MOUSE_FILTER_IGNORE
			aim.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			aim.visible = false
			row.add_child(aim)
	HudStyle.soft_button(more, MORE_TEXT, HudStyle.TINY_SIZE)
	more.name = "More"
	more.visible = false
	more.pressed.connect(func() -> void:
		more_open = not more_open
		place_more())
	row.add_child(more)
	# Over the pill and not on the row: a child of the pill, placed above it (as the words over Flee).
	more_box.name = "Folded"
	more_box.add_theme_stylebox_override("panel", HudStyle.soft_panel(&"surface_dense", HudStyle.ROUND, 4.0, 2.0))
	more_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	more_box.visible = false
	more_row.add_theme_constant_override("separation", 6)
	more_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	more_box.add_child(more_row)
	more.add_child(more_box)
	visible = false

# -- Folding (see the head of the file) -------------------------------------------------------

## The orders that fold: those of ORDERS that have no key now.
func fold_keys() -> PackedStringArray:
	var found: PackedStringArray = []
	for order: Dictionary in ORDERS:
		if key_of(str(order["key"])).is_empty() and str(order["key"]) != str(ORDERS[0]["key"]):
			found.append(str(order["key"]))
	return found

## Folds the orders that have no key behind the "…" pill, or puts them back on the row.
func set_folded(on: bool) -> void:
	if on == folded:
		return
	folded = on
	more_open = false
	apply_fold()

## Each order's button on the row or in the strip, as `folded` and the keys say, in the bar's order.
func apply_fold() -> void:
	var away: PackedStringArray = fold_keys() if folded else PackedStringArray()
	for order: Dictionary in ORDERS:
		var key: String = order["key"]
		var wanted: Node = more_row if key in away else row
		if buttons[key].get_parent() != wanted:
			buttons[key].get_parent().remove_child(buttons[key])
			wanted.add_child(buttons[key])
	# The row's order: the pill of whom, the orders (the target's word after Bash), "…", then the doors.
	var index: int = 1
	for order: Dictionary in ORDERS:
		var key: String = order["key"]
		if buttons[key].get_parent() == row:
			row.move_child(buttons[key], index)
			index += 1
			if key == "bash":
				row.move_child(aim, index)
				index += 1
	row.move_child(more, index)
	more.visible = folded and not away.is_empty()
	place_more()
	_shown = ""

## The strip of the folded orders, over the "…" pill while it is open.
func place_more() -> void:
	more_box.visible = folded and more_open and more_row.get_child_count() > 0
	if more_box.visible:
		more_box.reset_size()
		var room: Vector2 = more_box.get_combined_minimum_size()
		more_box.size = room
		more_box.position = Vector2(more.size.x - room.x, -room.y - 3.0)

## How wide the bar is with nothing folded: what the HUD asks before it folds it.
func full_width() -> float:
	var width: float = get_combined_minimum_size().x
	if folded and more.visible:
		var gap: float = float(row.get_theme_constant("separation"))
		for child: Node in more_row.get_children():
			width += (child as Control).get_combined_minimum_size().x + gap
		width -= more.get_combined_minimum_size().x + gap
	return width

func bind(source: TargetState, sender: Callable, session_gate: SessionGate, group_state: GroupState = null,
		column: GroupFrames = null) -> void:
	targets = source
	send = sender
	gate = session_gate
	group = group_state
	frames = column
	if group != null and not group.member_updated.is_connected(on_member_updated):
		group.member_updated.connect(on_member_updated)
	following = group.following if group != null else null
	if following != null and not following.reply.is_connected(on_reply):
		following.reply.connect(on_reply)
	listen()
	refresh()

## The followers' answers, from the fight's feed and the room's characters, whenever the fight has them.
func listen() -> void:
	var feed: CombatFeed = targets.feed if targets != null else null
	if feed != _feed:
		if _feed != null and is_instance_valid(_feed) and _feed.assist.is_connected(on_assist):
			_feed.assist.disconnect(on_assist)
			_feed.rescue.disconnect(on_rescue)
			_feed.bash.disconnect(on_bash)
			_feed.flee.disconnect(on_flee)
		_feed = feed
		if _feed != null:
			_feed.assist.connect(on_assist)
			_feed.rescue.connect(on_rescue)
			_feed.bash.connect(on_bash)
			_feed.flee.connect(on_flee)
	var chars: RoomChars = targets.chars if targets != null else null
	if chars != _chars:
		if _chars != null and is_instance_valid(_chars) and _chars.occupant_updated.is_connected(on_occupant_updated):
			_chars.occupant_updated.disconnect(on_occupant_updated)
		_chars = chars
		if _chars != null:
			_chars.occupant_updated.connect(on_occupant_updated)

## The action model the orders ask before they are sent, and are dimmed by (see the head of the file).
func bind_actions(source: ActionModel) -> void:
	if model != null and model.noticed.is_connected(on_noticed):
		model.noticed.disconnect(on_noticed)
	model = source
	if model != null:
		model.noticed.connect(on_noticed)
	_shown = ""

## The model's answer for an order now (they share one: the rules speak of `order`), or {} with no model.
func order_answer() -> Dictionary:
	return model.state_of(action_of(str(ORDERS[0]["key"])), null, ORDER_ABOUT) if model != null else {}

## A press the model stopped: that order's button flashes.
func on_noticed(action: StringName, answer: Dictionary) -> void:
	var key: String = String(action).trim_prefix("order.")
	if not bool(answer.get("sent", false)) and String(action).begins_with("order.") and buttons.has(key):
		ActionNotice.flash(buttons[key])

## The resolver the buttons' keys are read from (Hud.bind()).
func bind_keys(table: InputBindings) -> void:
	bindings = table
	_shown = ""

## On a HUD the buttons show the HUD's keys from the moment the bar stands on it.
func _enter_tree() -> void:
	var above: Node = get_parent()
	while above != null and not above is Hud:
		above = above.get_parent()
	if above != null and bindings == null:
		bind_keys((above as Hud).bindings)

## The action model's name for an order (data/ui/action_rules.json: "order.*").
static func action_of(key: String) -> StringName:
	return StringName("order." + key)

## The command line a key binds to give an order, as data/profiles/default/bindings.txt writes it.
static func command_line(key: String) -> String:
	for order: Dictionary in ORDERS:
		if str(order["key"]) == key:
			var line: String = "order $follower " + str(order["verb"])
			if bool(order.get("target", false)):
				line += " $target"
			elif bool(order.get("self", false)):
				line += " $me"
			return line
	return ""

## The key bound exactly to an order's command, or "" with no resolver or no key.
func key_of(key: String) -> String:
	return bindings.hint(command_line(key)) if bindings != null else ""

func now() -> float:
	return float(clock.call()) if clock.is_valid() else Time.get_ticks_msec() / 1000.0

func playing() -> bool:
	return gate != null and gate.playing()

# -- Whom the orders go to --------------------------------------------------------------------

## The followers an order reaches: every follower still bound that takes orders (FollowersState.takes_orders():
## a charmed or summoned creature), never a mount, ridden or led, and never a player who follows.
func followers() -> Array[Dictionary]:
	if frames != null and frames.state == group:
		return frames.orderable()
	var list: Array[Dictionary] = []
	if following != null:
		for entry: Dictionary in following.list():
			if FollowersState.takes_orders(entry):
				list.append(entry["member"])
	return list

func has_followers() -> bool:
	return not followers().is_empty()

## The followers to order that are with the player (FollowersState.with_player(): following or refusing, not
## lost), in order, as one text; "" for none. The row is there for them, and for nobody else.
func present_key() -> String:
	var ids: PackedStringArray = []
	for member: Dictionary in followers():
		var id: int = int(member.get("id", 0))
		if following == null or FollowersState.with_player(following.entry(id)):
			ids.append(str(id))
	return ",".join(ids)

## What MUME's "nobody here takes orders" was said of: the player's room, the followers with the player and
## whether each is in the room. A follower that arrives or catches up, or a step into another room, makes it
## another text, and the row is shown again.
func nobody_key() -> String:
	var parts: PackedStringArray = [str(following.own_room()) if following != null else ""]
	for member: Dictionary in followers():
		var entry: Dictionary = following.entry(int(member.get("id", 0))) if following != null else {}
		if following == null or FollowersState.with_player(entry):
			parts.append("%s:%s" % [member.get("id", 0), entry.get("here", true)])
	return "|".join(parts)

## Whether MUME's "You have no loyal subjects here." stands as the model's learnt answer to an order.
func nobody_learnt() -> bool:
	var found: Dictionary = order_answer()
	return bool(found.get("learnt", false)) and str(found.get("rule", "")) == NOBODY_RULE

## Whether the row is to be seen: in the game, with at least one follower to order with the player, and MUME not
## having said that nobody here takes orders since the last of them arrived.
func wanted() -> bool:
	if not playing():
		return false
	var key: String = nobody_key()
	var learnt: bool = nobody_learnt()
	if learnt and not _nobody_stood:
		_nobody = true
		_nobody_key = key
	_nobody_stood = learnt
	if _nobody and key != _nobody_key:
		_nobody = false
	return not present_key().is_empty() and not _nobody

## The id of the one follower orders go to, or 0 for all.
func picked_id() -> int:
	if following == null:
		return 0
	if frames == null:
		_own_pick = following.current_id(_own_pick)
	var id: int = frames.picked if frames != null else _own_pick
	return id if id != 0 and FollowersState.bound(following.entry(id)) else 0

## The one follower orders go to as FollowersState has it, or an empty dictionary for all.
func one_entry() -> Dictionary:
	var id: int = picked_id()
	return following.entry(id) if id != 0 else {}

## The one follower orders go to, or an empty dictionary for all.
func one() -> Dictionary:
	return one_entry().get("member", {})

## Orders go to follower `id` alone, or with 0 to all.
func pick(id: int) -> void:
	if frames != null:
		frames.set_picked(id)
	else:
		_own_pick = id
	refresh()

## The `charmie.next` key: from all to the first follower, on to the next, and after the last back to all.
func next_one() -> void:
	if not playing() or not has_followers():
		return
	if frames != null:
		frames.next_follower()
	else:
		var ids: Array[int] = []
		for member: Dictionary in followers():
			ids.append(int(member.get("id", 0)))
		var at: int = ids.find(_own_pick)
		_own_pick = ids[at + 1] if at + 1 < ids.size() else 0
	refresh()

## A follower's label: the group's, or Room.Chars' where the column can tell whose figure is whose.
func label_of(member: Dictionary) -> String:
	if frames != null:
		return frames.follower_label(member)
	var entry: Dictionary = following.entry(int(member.get("id", 0))) if following != null else {}
	return str(entry["label"]) if not entry.is_empty() else GroupState.label_word(member)

## What stands after `order`: "followers" for all, the one's label, or "" for one that has none.
func address() -> String:
	var member: Dictionary = one()
	return "followers" if member.is_empty() else label_of(member)

## Whether the one follower is not in the group: the first button groups it.
func needs_group() -> bool:
	var entry: Dictionary = one_entry()
	return not entry.is_empty() and not bool(entry["grouped"])

## Whether the one follower, a member of the group, has no label yet: the first button labels it.
func needs_label() -> bool:
	var member: Dictionary = one()
	return not member.is_empty() and not needs_group() and label_of(member).is_empty()

## What the first button does instead of its order: GROUP_KEY, LABEL_KEY, or "" for the order.
func first_does() -> String:
	return GROUP_KEY if needs_group() else (LABEL_KEY if needs_label() else "")

## Whether anyone the orders go to is in the player's room, as far as is known.
func in_reach() -> bool:
	if following == null:
		return true
	var entry: Dictionary = one_entry()
	if not entry.is_empty():
		return bool(entry["here"])
	for other: Dictionary in followers():
		if following.can_order(int(other.get("id", 0))):
			return true
	return false

# -- What an order says -----------------------------------------------------------------------

## The names of everyone in the player's group, lowercased: nobody to order an attack on.
func own_side() -> PackedStringArray:
	var names: PackedStringArray = []
	if group != null:
		for id: int in group.members:
			names.append(RoomChars.bare_name(group.members[id]).to_lower())
	return names

## The Room.Chars id of the fight's target: the figure picked when that is nobody of the group, else the
## opponent; -1 for none.
func target_id() -> int:
	if targets == null or targets.chars == null:
		return -1
	var chars: RoomChars = targets.chars
	var side: PackedStringArray = own_side()
	if targets.selected >= 0 and chars.occupants.has(targets.selected) \
			and not RoomChars.bare_name(chars.occupants[targets.selected]).to_lower() in side:
		return targets.selected
	# The player's own pick is gone: the followers are sent at nobody until he picks again (no silent retarget).
	if targets.lost:
		return -1
	var opponent: int = targets.opponent_id() if targets.vitals != null else -1
	if opponent >= 0 and chars.occupants.has(opponent) and not RoomChars.bare_name(chars.occupants[opponent]).to_lower() in side:
		return opponent
	return -1

## What to type for the fight's target ("2.orc"), or "".
func target_word() -> String:
	var id: int = target_id()
	return targets.chars.exact_for(id) if id >= 0 else ""

## What an order is about, for the model: a follower's; Hit, Kill and Bash also say whether their target is a
## friend or one not to be angered (the rows friend and anger stop them until a deliberate second press).
func order_about(key: String) -> Dictionary:
	if not key in TARGET_ORDERS or targets == null:
		return ORDER_ABOUT
	var whom: Dictionary = ActionFacts.about(targets.chars, group, target_id(), -2, targets.friends)
	var facts: Dictionary = ORDER_ABOUT.duplicate()
	for fact: String in ["id", "friend", "anger", "title"]:
		if whom.has(fact):
			facts[fact] = whom[fact]
	return facts

## The player's own character as an order names it, or "" while MUME has not named it.
func own_word() -> String:
	var own: String = targets.vitals.character if targets != null and targets.vitals != null else ""
	if own.is_empty() and targets != null and targets.chars != null:
		own = targets.chars.own_name
	return own.strip_edges().to_lower()

## The first word of `LABELS` nobody carries: no member of the group and no figure in the room. "" when all do.
func free_label() -> String:
	var taken: PackedStringArray = []
	if group != null:
		for id: int in group.members:
			taken.append(GroupState.label_word(group.members[id]))
	if following != null:
		for entry: Dictionary in following.list():
			taken.append(str(entry["label"]))
	if targets != null and targets.chars != null:
		for id: int in targets.chars.occupants:
			taken.append_array(GroupState.room_labels(targets.chars.occupants[id]))
	for word: String in LABELS:
		if not word in taken:
			return word
	return ""

## `label <keyword> <word>` for the one follower that has no label, while its figure is in the room and a word is
## free; else "".
func label_command() -> String:
	var member: Dictionary = one()
	if member.is_empty() or frames == null or targets == null or targets.chars == null:
		return ""
	var occupant: int = frames.follower_occupant(member)
	var word: String = free_label()
	# A wild creature of the same name in the room: which figure is the follower is not known, so nothing is labelled.
	if occupant < 0 or word.is_empty() or not frames.figure_is_ours(member):
		return ""
	var keyword: String = targets.chars.target_for(occupant)
	return "label %s %s" % [keyword, word] if not keyword.is_empty() else ""

## `group <keyword>` for the one follower that is not in the group, while one figure in the room can only be it
## (GroupFrames.certain_occupant()); else "".
func group_command() -> String:
	var member: Dictionary = one()
	if member.is_empty() or frames == null or targets == null or targets.chars == null:
		return ""
	var occupant: int = frames.certain_occupant(member)
	var keyword: String = targets.chars.target_for(occupant) if occupant >= 0 else ""
	return "group %s" % keyword if not keyword.is_empty() else ""

## The room's door as a command names it, or "" with no door or nobody to ask. Only what `door` gives: a hidden
## door's name is never taken from the map here (MUME forbids automatic actions on hidden doors).
func door_word() -> String:
	return str(door.call()).strip_edges() if door.is_valid() else ""

## What a press of `key` sends now: the whole line, or "" while it cannot be said without a guess.
func command_of(key: String) -> String:
	var first: String = first_does()
	if not first.is_empty() and key == str(ORDERS[0]["key"]):
		return group_command() if first == GROUP_KEY else label_command()
	var who: String = address()
	if who.is_empty():
		return ""
	for order: Dictionary in ORDERS + DOOR_ORDERS:
		if str(order["key"]) != key:
			continue
		var line: String = "order %s %s" % [who, order["verb"]]
		if bool(order.get("door", false)):
			var leaf: String = door_word()
			return "%s %s" % [line, leaf] if not leaf.is_empty() else ""
		if bool(order.get("target", false)):
			var aim: String = target_word()
			return "%s %s" % [line, aim] if not aim.is_empty() else ""
		if bool(order.get("self", false)):
			var own: String = own_word()
			return "%s %s" % [line, own] if not own.is_empty() else ""
		return line
	return ""

## The wait a press of `key` begins: the order's own, or the label's or the grouping's while the first button
## labels or groups.
func wait_of(key: String) -> String:
	var first: String = first_does()
	return first if not first.is_empty() and key == str(ORDERS[0]["key"]) else key

func waiting(key: String) -> bool:
	return pending.has(key)

## Sends `command`, and says whether it went.
func dispatch(command: String) -> bool:
	if not send.is_valid():
		return false
	var went: Variant = send.call(command)
	return went == null or bool(went)

## A click on an order's button, or its key: the order, sent once; the button waits for MUME's answer. Nothing
## out of the game, without a follower, while it waits, or while the order cannot be said.
func press(key: String) -> bool:
	if not buttons.has(key) or not playing() or not has_followers():
		return false
	var wait: String = wait_of(key)
	var command: String = command_of(key)
	if command.is_empty() or waiting(wait):
		return false
	# An order is the model's to stop (and to let through on a second press); labelling and grouping, and a bar
	# without a model, keep the hard rule: nobody in reach, nothing sent.
	if model == null or wait != key:
		if not in_reach():
			return false
	elif key in TARGET_ORDERS and targets.aim_held(target_id()):
		# The room has just changed under the target: the count may be off (the fight's line says so).
		return false
	elif not model.press(action_of(key), order_about(key)):
		return false
	if not dispatch(command):
		return false
	var takes_target: bool = wait == key and key in ["hit", "kill", "bash"]
	pending[wait] = {"at": now(), "target": target_id() if takes_target else -1, "command": command}
	refresh()
	return true

# -- MUME's answers ---------------------------------------------------------------------------

## Whether `name` is one of the followers, by its name without the article.
func is_follower(name: String) -> bool:
	var wanted: String = RoomChars.bare_name({"name": name}).to_lower()
	if wanted.is_empty():
		return false
	for member: Dictionary in followers():
		if RoomChars.bare_name(member).to_lower() == wanted:
			return true
	return false

func answer(wait_keys: Array) -> void:
	var any: bool = false
	for key: Variant in wait_keys:
		any = pending.erase(key) or any
	if any:
		refresh()

## MMapper.Combat.Event `assist` by a follower answers Assist.
func on_assist(_phase: String, helper: String, _ally: String, _event: Dictionary) -> void:
	if is_follower(helper):
		answer(["assist"])

## A follower's `rescue`, done or failed, answers Rescue me.
func on_rescue(_phase: String, rescuer: String, _rescued: String, _event: Dictionary) -> void:
	if is_follower(rescuer):
		answer(["rescue"])

## A follower's bash answers Bash, its flight Flee.
func on_bash(event: Dictionary) -> void:
	if is_follower(str(event.get("actor", ""))):
		answer(["bash"])

func on_flee(event: Dictionary) -> void:
	if is_follower(str(event.get("actor", ""))):
		answer(["flee"])

## Room.Chars: a follower's position changing answers Stand, Rest, Sleep and Wake; the target's `fighting`
## changing, or a follower's, answers Hit and Kill; a label arriving answers Label it.
func on_occupant_updated(id: int, mob: Dictionary, changed: PackedStringArray) -> void:
	var ours: bool = is_follower(str(mob.get("name", ""))) and not RoomChars.is_player(mob)
	if "position" in changed and ours:
		answer(POSTURES)
	if "fighting" in changed:
		for key: String in ["hit", "kill"]:
			if pending.has(key) and (ours or int(pending[key]["target"]) == id):
				answer([key])
	if "labels" in changed and ours:
		answer([LABEL_KEY])

## Group.Update of a creature: its position answers the same four, its label Label it.
func on_member_updated(_id: int, member: Dictionary, changed: PackedStringArray) -> void:
	if not GroupState.is_npc(member):
		return
	if "position" in changed:
		answer(POSTURES)
	if "label" in changed:
		answer([LABEL_KEY])

## MUME's own answer to an order, from MMapper's followers package: the wait of the order it answers ends at once,
## whatever the answer; one that reached nobody or was not understood is said on the pill for NOTICE_SECONDS. The
## order answered is the pending one whose line is `order <who> <order>`, else the oldest pending one of that verb
## (an order typed by hand is answered too, and is nobody's wait). The refusing followers' lines flash in the
## group's column, which hears the same answer.
func on_reply(answer: Dictionary) -> void:
	var said: String = squeezed("order %s %s" % [answer.get("who", ""), answer.get("order", "")])
	var verb: String = str(answer.get("order", "")).strip_edges().get_slice(" ", 0).to_lower()
	var found: String = ""
	var by_verb: String = ""
	for key: String in pending:
		if key in [LABEL_KEY, GROUP_KEY]:
			continue
		if squeezed(str(pending[key].get("command", ""))) == said:
			found = key
			break
		if key == verb and by_verb.is_empty():
			by_verb = key
	if found.is_empty():
		found = by_verb
	if not found.is_empty():
		pending.erase(found)
	var words: String = str(NOTICES.get(str(answer.get("result", "")), ""))
	# Nobody here takes orders, in MUME's own word: the row goes until a follower to order arrives (wanted()).
	if str(answer.get("result", "")) == NOBODY_RESULT:
		_nobody = true
		_nobody_key = nobody_key()
	if not words.is_empty():
		notice = words
		notice_until = now() + NOTICE_SECONDS
	refresh()

## A line in lower case with single spaces, to compare what was sent with what MMapper says was ordered.
static func squeezed(line: String) -> String:
	return " ".join(line.to_lower().split(" ", false))

func settle_pending() -> void:
	for key: String in pending.keys():
		if now() - float(pending[key]["at"]) > AWAIT_SECONDS or (key == LABEL_KEY and not needs_label()) \
				or (key == GROUP_KEY and not needs_group()):
			pending.erase(key)
	if not notice.is_empty() and now() >= notice_until:
		notice = ""

# -- What the bar shows -----------------------------------------------------------------------

## "all", "only one", or for one without a label "only Black wolf · no label"; for NOTICE_SECONDS after an order
## that reached nobody, that.
func mode_text() -> String:
	if not notice.is_empty():
		return notice
	var found: Dictionary = order_answer()
	if str(found.get("status", "")) == ActionModel.BLOCKED and bool(found.get("verified", false)):
		return ActionModel.words_of(found)
	return whom_text()

## Whom the orders go to, as the pill says it.
func whom_text() -> String:
	var member: Dictionary = one()
	if member.is_empty():
		return ALL_TEXT
	var label: String = label_of(member)
	if not label.is_empty():
		return ONE_TEXT % label
	return (UNGROUPED_TEXT if needs_group() else UNLABELLED_TEXT) % GroupFrames.follower_name(member)

## Read afresh every frame, as the fight line: the target's word changes with whoever comes and goes.
## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.order_bar")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.order_bar")

func process_frame_work(_delta: float) -> void:
	refresh()

func refresh() -> void:
	listen()
	var show: bool = wanted()
	if show != visible:
		visible = show
		shown_changed.emit(show)
	if not show:
		if not pending.is_empty() or _shown != "" or not notice.is_empty():
			pending.clear()
			notice = ""
			_shown = ""
		return
	settle_pending()
	var first: String = first_does()
	var labelling: bool = not first.is_empty()
	var reach: bool = in_reach()
	var said: String = mode_text()
	var leaf: String = door_word()
	var at: String = target_word() if not address().is_empty() else ""
	var found: Dictionary = order_answer()
	var blocked: bool = said != whom_text() and notice.is_empty()
	var parts: PackedStringArray = [said, first, str(reach), ",".join(PackedStringArray(pending.keys())), leaf, at, whom_text(),
		str(found.get("status", "")), str(found.get("verified", ""))]
	var lines: Dictionary = {}
	for order: Dictionary in ORDERS + DOOR_ORDERS:
		var key: String = order["key"]
		lines[key] = command_of(key)
		parts.append(str(lines[key]))
		parts.append(key_of(key))
	var seen: String = "|".join(parts)
	if seen == _shown:
		return
	_shown = seen
	var single: bool = whom_text() != ALL_TEXT
	mode.text = said
	mode.add_theme_stylebox_override("normal", _mode_styles["one" if single else "all"])
	mode.add_theme_color_override("font_color", HudStyle.ink(null, &"warning") if not notice.is_empty() or blocked else (HudStyle.ink(null, &"title") if single else HudStyle.ink(null, &"text_dim")))
	aim.text = "→ " + at
	aim.visible = not at.is_empty()
	var all: Array[Dictionary] = ORDERS + DOOR_ORDERS
	for index: int in range(all.size()):
		var order: Dictionary = all[index]
		var key: String = order["key"]
		var button: OrderButton = buttons[key]
		var labels: bool = labelling and index == 0
		var wait: bool = waiting(first) if labels else waiting(key)
		button.show_words((GROUP_TEXT if first == GROUP_KEY else LABEL_TEXT) if labels else str(order["text"]), key_of(key))
		# With a model an order nobody is in reach of is dimmed and still takes the press; labelling and grouping do not.
		button.disabled = str(lines[key]).is_empty() or wait or (not reach and (model == null or labels))
		button.modulate.a = WAITING_ALPHA if wait else (1.0 if labels or button.disabled else ActionNotice.alpha_of(found))
		if bool(order.get("door", false)):
			button.visible = not leaf.is_empty()
