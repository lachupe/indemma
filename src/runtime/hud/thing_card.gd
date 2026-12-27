class_name ThingCard
extends Control

# The thing card (docs/current/hud-and-input.md, "Room card, thing card and examine dialog"): the hover card pinned. One small card beside one subject
# of the body's room -- a figure, by its Room.Chars id, or a thing, by its index in the room's contents -- with
# the lines the hover card shows for a figure (HoverCard.describe()), MUME's own sentence for it, and what can be
# asked of it as small buttons: words only, what a press does in its Alt hint (KeyHints), no tooltips.
#
# The verbs are SubjectVerbs', the one list the right-click room menu shows too (RoomMenu.add_figure_items(), the
# container's entries): figure_verbs() and thing_verbs() make it here for both, and take_figure() and take_thing()
# are what a press does in either place. A verb that sends asks the action model first (Contexts.Commands.press():
# the reason of a press it stopped stands on the line over the band) and goes through the one sender; Ask, Say
# and Tell put their words on the command line with the caret after them and send nothing; a mark writes to the
# player's own list and sends nothing. Opening a card sends nothing, with the one exception below. While this
# client only observes every verb that sends or types is off.
#
# A keeper's card (docs/current/hud-and-input.md, "Room card, thing card and examine dialog") is this card with his role's verbs first, in a row of their own
# (SubjectVerbs.keeper(); the roles are the explorer's keeper_roles(): in Discovery mode only those seen in play;
# none for a keeper who fights the player). Trade and Practise open the role's window (NotableMobs.open_keeper()),
# which asks as it always did. An innkeeper's has the inn's price in MUME's words (TradeState.offer_line(), of the
# offer made in this room this visit) and one rent button (FIX.241, the user 2026-10-17): "Rent" asks the price
# (`inn.offer`); once the price that press asked has come the same button reads "Rent now", with the inn's warning
# one muted line under the price, and a press on it rents (`inn.rent`, asked as the inn's dialog asks it once
# confirmed), unless it comes within ARM_GUARD of its change, so that a double click on Rent does not rent. The card
# grows upward, so that the button stays under the pointer. Closing the card, or leaving the
# room, puts the button back to "Rent". A dim line says what stands in the way: that the price is being asked, or why
# it came to nothing (TradeState's own words). Nothing is asked again by itself.
# The exception: a direct click on an innkeeper, in the scene or on his row, asks the price where none is known
# for this room this visit, once a visit (price_on_click()): the click is the press. Never Tab, a hover, the
# menu's opening, entering the room or the card going up again. All of a keeper's verbs are off, with the reason
# in a dim line, while nothing may be asked (TradeState.refusal(): observing, a fight, a pass phrase being typed,
# an MMapper that does not trade).
#
# When. A left click on a figure in the scene or on its row of the room card picks it (InputController.
# select_figure()) and opens its card, unless the character is fighting: then the click only picks, since the
# fight's verbs are in the band. A thing's row, and a left click on a container or a corpse in the scene, open
# its card in a fight too: looting in a fight is real play. No card while the pointer is taken (looking out of
# the character's eyes with the crosshair), with Shift or Space held (the click then pans, or escapes), or while
# the large map is open.
#
# Where. Beside the subject's place on screen, on the side away from the player's figure, inside the world's part
# of the screen (place()); placed once, at opening, and not following the camera. One card at a time. It closes
# on a second click on the same subject, a click anywhere else, Escape, the camera moving (view_moved(), as the
# hover card knows it; in a fight, where the view jolts and eases by itself, once the subject has drifted DRIFT
# from where the card was put beside it), the subject leaving, the room changing, the view leaving the body's
# room, and, for a figure's card, a fight starting; a click on another subject moves it. It takes only the clicks on itself.
# Its lines and verbs follow the subject's state, made again every REFRESH_SECONDS when what they are made from
# has changed. While it is up the hover card stays down: this control is visible only then, and the hover card
# yields to whatever else stands on its layer (HoverCard.window_open()).
#
# It stands on the HUD's popup layer (Hud.add_overlay()); the explorer binds it (bind()). step() is the frame's
# work with the time given, so that a test drives it without waiting.

const ContainerViewScript = preload("res://src/runtime/features/container_view.gd")
const NotableMobsScript = preload("res://src/runtime/features/notable_mobs.gd")

## The kinds of subject.
const FIGURE: StringName = &"figure"
const THING: StringName = &"thing"
const WIDTH: float = HoverCard.WIDTH
const EDGE: float = HoverCard.EDGE
## What is left between the subject and the card.
const GAP: float = 14.0
## How far round a figure's middle line its body is taken to reach on screen, as a share of its height, and the
## least, in pixels: about half its nameplate, so that the card stands clear of the name too.
const BODY_SHARE: float = 0.22
const BODY_LEAST: float = 30.0
## Between two verbs, and between two rows of them.
const VERB_GAP: int = 4
## The most a row of verbs is wide: room for the three marks side by side.
const VERB_WIDTH: float = 296.0
## The colour of a verb that is off, and of the marks' row, which is dimmer than the verbs'.
const OFF_COLOUR := Color(0.62, 0.68, 0.72, 0.4)
const MARK_TOKEN: StringName = &"text_dim"
const REFRESH_SECONDS: float = HoverCard.REFRESH_SECONDS
## How far its subject may drift on screen under a card that is up in a fight before the card goes, in pixels.
const DRIFT: float = 24.0
## How long after the button became "Rent now" a press on it is ignored, in seconds: a double click must not rent.
const ARM_GUARD: float = 0.4
## What an innkeeper's card says while MMapper asks the price, and while it rents.
const ASKING: String = "asking the price…"
const RENTING: String = "renting…"
## What it says where MMapper finished asking and no price came.
const NO_PRICE: String = "No price was named."

## The card went up for a subject, moved to another, or was put away (`kind` &"" then).
signal changed(kind: StringName, key: int)

var ctx: Contexts = null
var occupants: RoomOccupants = null
var targets: TargetState = null
var friends: FriendRules = null
## Puts a command on the command line, the caret after it, and gives it the focus (ConsolePanel.propose()).
var propose: Callable = Callable()
## The container view (src/runtime/features/container_view.gd), which knows the room's contents and where a container is
## drawn; null where none joined.
var containers: ContainerViewScript = null
## The pile the room's plain things lie in (GroundItemsView.pile), beside which a plain thing's card stands.
var pile: Node3D = null
## Whether a key that gives the click another meaning is down (Space: the click escapes).
var held: Callable = Callable()
## The notables (src/runtime/features/notable_mobs.gd), who name a keeper and open his window; null where none joined.
var keepers: NotableMobsScript = null
## The roles a figure is shown to keep, as (id, its Room.Chars record) -> Array[String]: the explorer's
## keeper_roles(), which in Discovery mode gives only those seen in play.
var roles: Callable = Callable()
## The trade windows, through whose TradeState the inn's price is asked and kept; null where none joined.
var trade: TradeWindows = null
## The card MUME's reply to the player's own Examine of a figure brings up (FEAT.33); null where none joined.
var examine_popup: ExaminePopup = null
## The seconds a press is timed by; a test puts its own clock here.
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0

var card := PanelContainer.new()
var column := VBoxContainer.new()
## The subject the card is up for: its kind (&"" while the card is down) and its id or index.
var kind: StringName = &""
var key: int = -1
## The verbs on the card, as SubjectVerbs made them, and their buttons, one for one.
var verbs: Array[Dictionary] = []
var buttons: Array[Button] = []

## A thing's line when its card went up: the same index with another line is another thing.
var _line: String = ""
## The body's room when the card went up.
var _room: String = ""
## The camera, its place and its lens when the card went up (view_moved()).
var _camera: Camera3D = null
var _place := Transform3D()
var _lens := Vector4.ZERO
## Where the subject was on screen when the card went up (subject_rect()).
var _stood := Rect2()
var _refresh: float = 0.0
## What the card's lines and verbs were made from, to make them again only when it changes.
var _shown_from: int = 0
## The subject a press beside the card just put it away from, and in which frame: the same press, where it is a
## click on that subject, is the second click that closes, and does not open the card again.
var _dismissed: Array = []
var _dismissed_frame: int = -1
## The inn's price as asked from here, for one visit of one room (TradeState.visit): whether a direct click asked
## it already, whom it was last asked of, the request that is on its way ({id, action}, or {}), and why the last
## one came to nothing.
var _visit: int = -1
var _asked: bool = false
var _asked_of: int = -1
var _pending: Dictionary = {}
var _late: Dictionary = {}
var _note: String = ""
var _armed: bool = false
var _armed_at: float = 0.0

func _init() -> void:
	name = "ThingCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	card.name = "Card"
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 6.0, true))
	HudStyle.keep_keys_away(card)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 1)
	card.add_child(column)
	add_child(card)

## Takes in what the card reads and asks: the typed contexts (the link, Room.Chars, the group, the HUD, the
## sender and the action model's press), the room's figures, the fight, the friend rules and the way a command is
## put on the command line.
func bind(contexts: Contexts, figures: RoomOccupants, fight: TargetState, rules: FriendRules, line: Callable) -> void:
	ctx = contexts
	occupants = figures
	targets = fight
	friends = rules
	propose = line

## Takes in what a keeper's card reads and asks: the notables, the trade windows (either may be null) and the way
## a figure's roles are read.
func bind_keepers(notables: NotableMobsScript, windows: TradeWindows, kept: Callable) -> void:
	keepers = notables
	trade = windows
	roles = kept
	if windows != null:
		windows.state.operation_changed.connect(on_operation)
		windows.state.inn_offer_changed.connect(on_offer)
		windows.state.support_changed.connect(shown_again)

# -- What is known --------------------------------------------------------------------------------------------

func chars() -> RoomChars:
	return ctx.session.room_chars if ctx != null else null

func hud() -> Hud:
	return ctx.ui.hud if ctx != null else null

## Whether this client drives the session: an observer's commands are refused, so none is offered.
func driving() -> bool:
	return ctx != null and ctx.session.gate.driving()

## Whether the pointer is taken: looking out of the character's eyes with the crosshair, where there is no
## pointer to put a card beside.
func pointer_taken() -> bool:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return true
	return ctx != null and ctx.body.look != null and ctx.body.look.looking

## The room's contents as MMapper last gave them (RoomContents), or null: none where no container view joined,
## nor while its objects are another room's.
func contents() -> Node:
	if containers == null or not is_instance_valid(containers) or not containers.belongs():
		return null
	return containers.contents

## The object at `index` of the room's contents, or {}.
func object_at(index: int) -> Dictionary:
	var held_by: Node = contents()
	return held_by.object_at(index) if held_by != null else {}

# -- The verbs: one list for the card and for the room menu ---------------------------------------------------

## What can be asked of the figure `id` (SubjectVerbs.figure()); none for one Room.Chars does not name.
func figure_verbs(id: int) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	var room: RoomChars = chars()
	if room == null or friends == null or not room.occupants.has(id):
		return none
	var mob: Dictionary = room.occupants[id]
	var frames: GroupFrames = hud().group if hud() != null else null
	var offers: Array[Dictionary] = frames.figure_offers(id) if frames != null else none
	var named: String = str(mob.get("name", ""))
	var kept: Array[String] = roles_of(id)
	var first: Array[Dictionary] = SubjectVerbs.keeper(kept, inn_facts(id), keeper_refusal()) if not kept.is_empty() else none
	if is_mount(mob):
		first = first.duplicate()
		first.append_array(SubjectVerbs.mount(room.exact_for(id), driving()))
		if is_led_mount(id):
			first.append(SubjectVerbs.abandon(driving()))
	return SubjectVerbs.figure(mob, room.exact_for(id), offers, friends.mark_of(named),
		friends.unmarked_verdict(room, ctx.session.group, id), driving(), first)

## Whether the figure `id` is a mount the player is leading now: a bound follower of kind mount (MMapper.Char.Followers)
## that is this figure, and not the one ridden.
func is_led_mount(id: int) -> bool:
	var room: RoomChars = chars()
	var group: GroupState = ctx.session.group
	if room == null or group == null or room.is_own_mount(id):
		return false
	var own: Dictionary[int, int] = group.own_figures(room)
	if not own.has(id):
		return false
	var item: Dictionary = group.following.entry(own[id])
	return FollowersState.bound(item) and str(item.get("kind", "")) == FollowersState.MOUNT

## Whether the figure is a mount by the mob database (FEAT.58 decision 9): never a player, never by its name.
func is_mount(mob: Dictionary) -> bool:
	if RoomChars.is_player(mob) or occupants == null or occupants.database == null:
		return false
	return occupants.database.is_mount(MobDatabase.key_of(str(mob.get("name", ""))))

## What can be done with the thing at `index` of the room's contents: a container's or a corpse's verbs (SubjectVerbs.container(),
## through the container view), a plain thing's (SubjectVerbs.thing(), a fixture's own); none for an index MMapper's contents lack.
func thing_verbs(index: int) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	var object: Dictionary = object_at(index)
	if object.is_empty():
		return none
	if object.get("container") == true:
		return containers.verbs_at(index)
	var target: String = LootRows.plain_target(contents().objects, index, ctx.session.readers.classifier())
	return FixtureVerbs.of(object, target, ctx.session.readers, driving())

## A verb of the figure `id` taken, at a press on the card or in the room menu. Says whether it did anything.
func take_figure(id: int, verb: Dictionary) -> bool:
	var room: RoomChars = chars()
	if room == null or not room.occupants.has(id) or not bool(verb.get("enabled", false)):
		return false
	match verb["kind"]:
		SubjectVerbs.MARK:
			var named: String = str(room.occupants[id].get("name", ""))
			var word: String = str(verb["mark"])
			if word == SubjectVerbs.CLEAR:
				# A mark is taken away; with none, the rules' own verdict is overruled: never a friend.
				word = "" if not friends.mark_of(named).is_empty() else FriendRules.FOE
			friends.mark(named, word)
			return true
		SubjectVerbs.LINE:
			return put_on_line(str(verb["command"]))
		SubjectVerbs.WINDOW:
			# The window asks MUME as it opens (the list, the table): the model is asked as for a send.
			if keepers == null or not ctx.commands.press(verb["action"], about(id)):
				return false
			close()
			return keepers.open_keeper(str(verb["command"]), {"id": id, "name": keepers.keeper_name(room.occupants[id])})
		SubjectVerbs.REQUEST:
			return rent_now(id) if str(verb["command"]) == "inn.rent" else rent_pressed(id)
		_:
			if not ctx.commands.press(verb["action"], about(id)):
				return false
			if verb.has("offer"):
				return hud().group.do_offer(verb["offer"])
			if verb["id"] == &"examine":
				return examine_popup != null and examine_popup.request_examine(str(verb["command"]), id)
			return ctx.commands.send_to_mume(str(verb["command"]))

func examine_dialog(id: int) -> bool:
	if examine_popup == null or not chars().occupants.has(id):
		return false
	for verb: Dictionary in figure_verbs(id):
		if verb["id"] == &"examine":
			examine_popup.examine_allowed = bool(verb["enabled"])
			take_figure(id, verb)
	examine_popup.open_figure(id)
	return examine_popup.up()

## What is known of the figure `id`, for the action model (ActionFacts.about()).
func about(id: int) -> Dictionary:
	var opponent: int = -1
	if ctx.session.gate.in_fight_self():
		opponent = targets.opponent_id() if targets.opponent_id() >= 0 else -2
	return ActionFacts.about(chars(), ctx.session.group, id, opponent, friends)

## A verb of the thing at `index` taken. `line` is the thing's line when the card or the menu was opened: the
## command goes only to the same thing.
func take_thing(index: int, line: String, verb: Dictionary) -> bool:
	var object: Dictionary = object_at(index)
	if object.is_empty() or str(object.get("line", "")) != line or not bool(verb.get("enabled", false)):
		return false
	if verb["kind"] == SubjectVerbs.LINE:
		return put_on_line(str(verb["command"]))
	if object.get("container") == true:
		return containers.act(index, line, verb)
	return ctx.commands.press(verb["action"]) and ctx.commands.send_to_mume(str(verb["command"]))

## Puts `words` on the command line with the caret after them; the card goes, since the player now types.
func put_on_line(words: String) -> bool:
	if not propose.is_valid() or words.is_empty():
		return false
	close()
	propose.call(words)
	return true

# -- A keeper's card ----------------------------------------------------------------------------------------------

func trade_state() -> TradeState:
	return trade.state if trade != null else null

## The roles the figure `id` is shown to keep (`roles`), or none: nobody Room.Chars does not name, and no keeper
## who fights the player, of whom nothing is asked.
func roles_of(id: int) -> Array[String]:
	var kept: Array[String] = []
	var room: RoomChars = chars()
	if not roles.is_valid() or room == null or not room.occupants.has(id):
		return kept
	var mob: Dictionary = room.occupants[id]
	if RoomChars.fights_you(mob) or (ctx.session.gate.in_fight_self() and targets.opponent_id() == id):
		return kept
	kept.assign(roles.call(id, mob))
	return kept

## Why nothing may be asked of a keeper now, in TradeState's own words (refusal(): not connected, observing, an
## MMapper that does not trade, a pass phrase being typed, a fight), or "".
func keeper_refusal() -> String:
	var state: TradeState = trade_state()
	return state.refusal() if state != null else "No trade windows in this build."

## Whether a request of `action` made from here is on its way.
func awaiting(action: String) -> bool:
	return str(_pending.get("action", "")) == action

## What was asked from here belongs to one visit of one room: in another, nothing of it is left.
func sync_visit() -> void:
	var state: TradeState = trade_state()
	if state == null or state.visit == _visit:
		return
	_visit = state.visit
	_asked = false
	_asked_of = -1
	_pending = {}
	_late = {}
	_note = ""

## The figure of the room a keeper's name in one of MUME's answers means ("The innkeeper" for "an innkeeper",
## "Barliman" for Barliman Butterbur), as its Room.Chars id, or -1.
func figure_named(keeper: String) -> int:
	var wanted: PackedStringArray = RoomSpots.name_words(keeper)
	var room: RoomChars = chars()
	if wanted.is_empty() or room == null:
		return -1
	for id: int in room.order:
		var mob: Dictionary = room.occupants.get(id, {})
		if not mob.is_empty() and not RoomChars.is_player(mob) \
				and RoomSpots.phrase_at(RoomSpots.name_words(RoomChars.bare_name(mob)), wanted) >= 0:
			return id
	return -1

## The inn's offer as the card of the figure `id` shows it, or {}: the one made in this room this visit
## (TradeState.offer_here()), on the card of the keeper it names; where it names nobody of the room, on the card
## of the one the price was asked of from here; and where it was asked of nobody here (typed, or asked from the
## inn's dialog), on any innkeeper's.
func offer_of(id: int) -> Dictionary:
	var state: TradeState = trade_state()
	var offer: Dictionary = state.offer_here() if state != null else {}
	if offer.is_empty():
		return offer
	sync_visit()
	var whose: int = figure_named(str(offer.get("keeper", "")))
	if whose < 0 and chars().occupants.has(_asked_of):
		whose = _asked_of
	return offer if whose < 0 or whose == id else {}

## What SubjectVerbs.keeper() is told of the inn for the figure `id`: whether its price is known, whether Rent
## was pressed on his card, and whether the price or the renting is being asked.
func inn_facts(id: int) -> Dictionary:
	sync_visit()
	return {"priced": not offer_of(id).is_empty(), "armed": _armed and kind == FIGURE and key == id,
		"asking": awaiting("inn.offer"), "renting": awaiting("inn.rent")}

## A direct click on an innkeeper, in the scene or on his row of the room card, asks the inn's price where none
## is known for this room this visit: once a visit, whatever comes of it, the click being the press (MUME's rule
## on robots: nothing is sent without one). Not Tab, a hover, the menu's opening, entering the room, nor the card
## going up again: after the first, only Price asks.
func price_on_click(id: int) -> void:
	var state: TradeState = trade_state()
	if state == null or not SubjectVerbs.INNKEEPER in roles_of(id):
		return
	sync_visit()
	if _asked or not _pending.is_empty() or not state.offer_here().is_empty():
		return
	_asked = true
	# A click on the innkeeper, not on Price: the card asks by itself, said in the Log (FIX.213).
	ask_price(id, false, false, AutoCommands.SOURCE_INN)

## Asks the inn's price of the innkeeper `id` (`inn.offer`), as the inn's dialog's Offer asks it
## (TradeWindow.ask(), TradeState.request()), once the action model allows it. With `shown` the card goes up for
## him first where it may (the menu's Price: the answer is read on the card). While nothing may be asked
## (keeper_refusal(): observing, a fight) nothing is, and the card says why for as long as it holds; where
## another request is on its way, the dim line says so.
func ask_price(id: int, shown: bool = false, arming: bool = false, auto_source: String = "") -> bool:
	var state: TradeState = trade_state()
	if state == null or awaiting("inn.offer"):
		return false
	if shown and not (kind == FIGURE and key == id):
		open(FIGURE, id)
	sync_visit()
	_asked_of = id
	_note = ""
	var sent: String = ""
	if state.refusal().is_empty() and ctx.commands.press(&"offer", about(id)):
		sent = trade.ensure_inn().ask("inn.offer", {}, auto_source, "offer")
		if sent.is_empty():
			_note = state.last_refusal
		else:
			_late = {}
			_pending = {"id": sent, "action": "inn.offer", "arm": arming, "of": id}
	shown_again()
	return not sent.is_empty()

## Rent pressed (FIX.241): asks the inn's price on his card (ask_price()); once it comes the button reads "Rent now"
## (arm()). From the menu the card goes up for him first; where it cannot (the pointer taken), the inn's dialog opens
## instead, which asks before it rents too.
func rent_pressed(id: int) -> bool:
	if not (kind == FIGURE and key == id) and not open(FIGURE, id):
		return keepers != null and keepers.open_keeper(SubjectVerbs.INNKEEPER, {"id": id, "name": keepers.keeper_name(chars().occupants[id])})
	return ask_price(id, false, true)

## The price a press on Rent asked has come: the same button reads "Rent now", the inn's warning one muted line under
## the price; the card grows upward (resize()), so that the button stays where it was pressed.
func arm(id: int) -> bool:
	if not (kind == FIGURE and key == id) or offer_of(id).is_empty():
		return false
	_armed = true
	_armed_at = float(clock.call())
	shown_again()
	return true

## "Rent now" pressed: rents (`inn.rent`), asked as the inn's dialog asks it once its own "Rent now" was pressed
## (InnDialog.confirmed() calls the same TradeWindow.ask()), once the action model allows it. Only on the card
## that is up for him with Rent pressed, and not within ARM_GUARD of that press: the second click of a double
## click on Rent does nothing.
func rent_now(id: int) -> bool:
	var state: TradeState = trade_state()
	if state == null or not _armed or kind != FIGURE or key != id or offer_of(id).is_empty():
		return false
	if float(clock.call()) - _armed_at < ARM_GUARD:
		return false
	if not state.refusal().is_empty() or not ctx.commands.press(&"rent", about(id)):
		return false
	_armed = false
	_note = ""
	var sent: String = trade.ensure_inn().ask("inn.rent")
	if sent.is_empty():
		_note = state.last_refusal
	else:
		_late = {}
		_pending = {"id": sent, "action": "inn.rent"}
	shown_again()
	return not sent.is_empty()

## TradeState.operation_changed: the request made from here ended. Why it came to nothing is kept for the dim
## line; nothing is asked again.
func on_operation(op: Dictionary) -> void:
	var asked: Dictionary = _pending if not _pending.is_empty() else _late
	if asked.is_empty() or str(op.get("id", "")) != str(asked["id"]):
		return
	var how: String = str(op.get("status", ""))
	if not how in TradeState.FINISHED:
		return
	var action: String = str(asked["action"])
	var arming: bool = bool(asked.get("arm", false))
	var of: int = int(asked.get("of", -1))
	_pending = {}
	_late = asked.merged({"arm": false}, true) if bool(op.get("given_up", false)) else {}
	_note = ""
	if how != "done":
		_note = failure_words(op)
	elif action == "inn.offer" and trade_state().offer_here().is_empty():
		_note = NO_PRICE
	elif action == "inn.offer" and arming and arm(of):
		return
	shown_again()

static func failure_words(op: Dictionary) -> String:
	if TradeState.is_unsupported(op):
		return "MMapper does not do this yet."
	if TradeState.may_have_gone_through(op):
		return TradeState.unclear_words(op)
	var reason: String = TradeState.reason_words(op)
	return reason if not reason.is_empty() else "MMapper answered: %s." % str(op.get("status", ""))

## TradeState.inn_offer_changed: a price came (or went with its room).
func on_offer() -> void:
	if trade_state() != null and not trade_state().offer_here().is_empty():
		_note = ""
	shown_again()

## The card's lines and verbs made again at once, where it is up: something they are made from changed.
func shown_again() -> void:
	if up() and visible:
		_refresh = REFRESH_SECONDS
		fill()

## A keeper's lines, under the figure's: for an innkeeper the price, in MUME's words, and what the inn holds
## back; then, dim, the one thing that stands in the way: why nothing may be asked now, or for an innkeeper that
## the price is being asked, that the room is being rented, or why the last asking came to nothing.
func keeper_lines(id: int) -> Array[Dictionary]:
	var said: Array[Dictionary] = []
	var kept: Array[String] = roles_of(id)
	if kept.is_empty():
		return said
	var inn: bool = SubjectVerbs.INNKEEPER in kept
	if inn and not offer_of(id).is_empty():
		HoverCard.add(said, TradeState.offer_line(offer_of(id)), HudStyle.BODY_SIZE, &"text")
		var held_back: String = str(TradeState.offer_words(offer_of(id))["confiscated"])
		if not held_back.is_empty():
			HoverCard.add(said, "Confiscated: %s" % held_back, HudStyle.SMALL_SIZE, &"warning")
		# While the button reads "Rent now": what renting does, one muted line under the price (FIX.241).
		if _armed and kind == FIGURE and key == id:
			HoverCard.add(said, TradeWindows.InnDialogScript.RENT_WARNING, HudStyle.SMALL_SIZE, &"text_dim")
	var why: String = keeper_refusal()
	if not why.is_empty():
		HoverCard.add(said, why, HudStyle.SMALL_SIZE, &"text_dim")
	elif inn:
		sync_visit()
		HoverCard.add(said, ASKING if awaiting("inn.offer") else (RENTING if awaiting("inn.rent") else _note), HudStyle.SMALL_SIZE, &"text_dim")
	return said

# -- Opening and closing ----------------------------------------------------------------------------------------

## Whether a click may open a card of `wanted` kind now: never while the pointer is taken, with Shift or Space
## held, while the large map is open or the view is not in the body's room; a figure's not in a fight.
func may_open(wanted: StringName) -> bool:
	if ctx == null or occupants == null or not occupants.visible or camera() == null:
		return false
	if pointer_taken() or Input.is_key_pressed(KEY_SHIFT) or (held.is_valid() and bool(held.call())):
		return false
	if hud() != null and hud().map_large:
		return false
	return wanted == THING or not ctx.session.gate.in_fight_self()

## A left click on the figure `id`, in the scene or on its row: its card goes up, or moves to it; a second click
## on the one the card is up for puts it away. Says whether its card is up now. On an innkeeper it may ask the
## inn's price (price_on_click()).
func click_figure(id: int) -> bool:
	return click(FIGURE, id)

func select_figure(id: int) -> void:
	click_figure(id)

## A left click on the thing at `index`: on its row, or on a container in the scene.
func click_thing(index: int) -> bool:
	return click(THING, index)

func click(wanted: StringName, which: int) -> bool:
	if _dismissed == [wanted, which] and _dismissed_frame == Engine.get_process_frames():
		return false
	if kind == wanted and key == which:
		close()
		return false
	return open(wanted, which, true)

## Puts the card up for a subject, or moves it there, where it may be up (may_open()) and the subject has verbs;
## puts it away otherwise. `direct` says that a click on the subject itself asked for it (click()). Says whether
## it is up now.
func open(wanted: StringName, which: int, direct: bool = false) -> bool:
	if not may_open(wanted):
		close()
		return false
	if (figure_verbs(which) if wanted == FIGURE else thing_verbs(which)).is_empty():
		close()
		return false
	_armed = false
	if direct and wanted == FIGURE:
		price_on_click(which)
	kind = wanted
	key = which
	_line = str(object_at(which).get("line", "")) if wanted == THING else ""
	_room = ctx.body.room()
	_shown_from = 0
	_refresh = REFRESH_SECONDS
	_camera = null
	view_moved(camera())
	fill()
	# Moved to another subject while up: opened now, for Close dialog's order (DialogStack, FIX.233).
	if visible:
		DialogStack.raise(self)
	visible = true
	place()
	_stood = subject_rect()
	changed.emit(kind, key)
	return true

## Whether the card is up.
func up() -> bool:
	return kind != &""

func close() -> void:
	_armed = false
	if not up():
		return
	kind = &""
	key = -1
	visible = false
	changed.emit(kind, key)

## The container drawn under `point` of the screen, as its index in the room's contents, or -1: what a left
## click in the scene opens a thing's card on.
func container_at(point: Vector2) -> int:
	return containers.index_at(point) if containers != null and is_instance_valid(containers) else -1

func camera() -> Camera3D:
	return get_viewport().get_camera_3d() if is_inside_tree() else null

## Whether the view moved since the card went up: another camera, or the camera's place or lens changed by more
## than rounding (as HoverCard.view_moved()).
func view_moved(through: Camera3D) -> bool:
	if through == null:
		return true
	var at: Transform3D = through.global_transform
	var lens := Vector4(through.fov, through.size, through.h_offset, through.v_offset)
	if through == _camera and at.is_equal_approx(_place) and lens.is_equal_approx(_lens):
		return false
	_camera = through
	_place = at
	_lens = lens
	return true

## Why the card that is up must go now, or "": the camera moved, the room changed, the view left the body's room,
## the subject left, the pointer was taken, the large map opened, or, for a figure's card, a fight began.
func stale() -> String:
	if ctx == null or occupants == null or not is_instance_valid(occupants) or not occupants.visible:
		return "not observed"
	if ctx.body.room() != _room:
		return "another room"
	if pointer_taken() or (hud() != null and hud().map_large):
		return "pointer taken"
	if kind == FIGURE:
		if chars() == null or not chars().occupants.has(key):
			return "left"
		if ctx.session.gate.in_fight_self():
			return "a fight"
	elif str(object_at(key).get("line", "")) != _line or object_at(key).is_empty():
		return "left"
	if ctx.session.gate.in_fight_self():
		# A fight moves the view by itself (a hard blow's jolt, an earthquake, the framing easing in), and a thing's
		# card is for looting in one: it goes only once its subject is no longer where the card was put beside it.
		var now: Rect2 = subject_rect()
		if _stood.has_area() and (not now.has_area() or now.get_center().distance_to(_stood.get_center()) > DRIFT):
			return "the camera moved"
	elif view_moved(camera()):
		return "the camera moved"
	return ""

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.thing_card")
	process_frame_work(delta)
	FrameBudget.end(&"hud.thing_card")

func process_frame_work(delta: float) -> void:
	step(delta)

func step(delta: float) -> void:
	if not up():
		return
	if not stale().is_empty():
		close()
		return
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = REFRESH_SECONDS
		fill()

func _input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or not up():
		return
	if not button.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		return
	if card.get_global_rect().has_point((make_input_local(button) as InputEventMouseButton).position):
		return
	_dismissed = [kind, key]
	_dismissed_frame = Engine.get_process_frames()
	close()

## Escape puts the card away, ahead of what Escape does to the view (InputController.escape()).
func _unhandled_key_input(event: InputEvent) -> void:
	var pressed := event as InputEventKey
	if pressed != null and pressed.pressed and not pressed.echo and pressed.keycode == KEY_ESCAPE and up():
		close()
		get_viewport().set_input_as_handled()

# -- What the card says -----------------------------------------------------------------------------------------

## Whether what players wrote down is shown: not in Discovery mode, where the Mobs panel leaves it out too.
func written_shown() -> bool:
	if hud() == null:
		return true
	for panel: Control in hud().side:
		if panel is MobPanel:
			return not (panel as MobPanel).discovery_mode
	return true

## The card's lines for the subject, each {text, size, colour}: for a figure the hover card's (HoverCard.describe())
## with MUME's sentence for it under its name, and for a keeper his own last (keeper_lines()); for a thing its
## name, MUME's line for it, and for a container what is known of it and what it was last seen to hold.
func lines() -> Array[Dictionary]:
	var said: Array[Dictionary] = []
	if kind == FIGURE:
		var room: RoomChars = chars()
		var mob: Dictionary = room.occupants.get(key, {})
		var entry: Dictionary = {}
		if not RoomChars.is_player(mob) and occupants.database != null:
			entry = occupants.database.entry(MobDatabase.key_of(str(mob.get("name", ""))))
		var group: GroupState = ctx.session.group
		var member: Dictionary = group.member_of(group.whose_figure(room, key)) if group != null else {}
		said = HoverCard.describe(mob, entry, member, HoverCard.fighting_words(mob, room), written_shown(), HoverCard.developer_on(hud()))
		var sentence: String = AnsiText.strip(str(mob["desc"])).strip_edges() if mob.get("desc") is String else ""
		# FEAT.437 (the dialogs review, page 7: "identity, condition and one verb first"): MUME's sentence after what the
		# figure is and how it stands, not between them.
		if not sentence.is_empty():
			said.append({"text": sentence, "size": HudStyle.SMALL_SIZE, "colour": &"text_dim"})
		var standing: String = standing_words(key)
		if not standing.is_empty():
			said.append({"text": standing, "size": HudStyle.SMALL_SIZE, "colour": MARK_TOKEN})
		said.append_array(keeper_lines(key))
		return said
	var object: Dictionary = object_at(key)
	var named: String = InfoBar.thing_name(object)
	HoverCard.add(said, HoverCard.first_up(named), HudStyle.BODY_SIZE, &"title")
	var note: String = ItemNotes.note_for_object(object)
	if not note.is_empty():
		HoverCard.add(said, note, HudStyle.SMALL_SIZE, &"accent")
	var line: String = AnsiText.strip(str(object.get("line", ""))).strip_edges()
	if line.trim_suffix(".") != named:
		HoverCard.add(said, line, HudStyle.SMALL_SIZE, &"text_dim")
	var count: int = int(object.get("count", 1))
	if count > 1:
		HoverCard.add(said, "%d of them" % count, HudStyle.SMALL_SIZE, &"text")
	if object.get("container") == true:
		HoverCard.add(said, HoverCard.first_up(GroundItems.state_words(object.get("state", {})).trim_prefix(" (").trim_suffix(")")),
			HudStyle.SMALL_SIZE, &"text")
		var looked: Dictionary = contents().looked_into(key)
		if looked.has("items"):
			var holds: PackedStringArray = []
			for item: Variant in looked["items"]:
				holds.append(str((item as Dictionary).get("text", "")))
			HoverCard.add(said, HoverCard.clipped("Holds: " + ", ".join(holds)) if not holds.is_empty() else "Seen empty",
				HudStyle.SMALL_SIZE, &"text")
	return said

func standing_words(id: int) -> String:
	var room: RoomChars = chars()
	if room == null or friends == null or not room.occupants.has(id):
		return ""
	var found: Dictionary = friends.verdict_of(room, ctx.session.group, id)
	var verdict: String = str(found.get("verdict", ""))
	var marked: String = friends.mark_of(str(room.occupants[id].get("name", "")))
	if verdict.is_empty():
		return "Your mark: not a friend" if marked == FriendRules.FOE else ""
	var why: String = "your mark" if found["reason"] == "marked" else str(found["reason"])
	return "%s (%s): an attack by button or key takes a second press" % [FriendRules.WORDS[verdict], why]

## Writes the card's lines and verbs for the subject, when what they are made from has changed.
func fill() -> void:
	var said: Array[Dictionary] = lines()
	var fresh: Array[Dictionary] = figure_verbs(key) if kind == FIGURE else thing_verbs(key)
	var from: int = [said, fresh].hash()
	if from == _shown_from:
		return
	_shown_from = from
	verbs = fresh
	buttons.clear()
	for child: Node in column.get_children():
		column.remove_child(child)
		child.queue_free()
	for line: Dictionary in said:
		var label := HudStyle.label(str(line["text"]), int(line["size"]), line["colour"])
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# A short card is as narrow as its longest line; only a line longer than WIDTH wraps.
		var font: Font = label.get_theme_font("font")
		if font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(line["size"])).x > WIDTH:
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.custom_minimum_size.x = WIDTH
		column.add_child(label)
	for index: int in range(verbs.size()):
		var verb: Dictionary = verbs[index]
		var button := Button.new()
		HudStyle.soft_button(button, str(verb["text"]))
		if verb["kind"] == SubjectVerbs.MARK:
			HudStyle.tint(button, MARK_TOKEN)
		button.add_theme_color_override("font_disabled_color", OFF_COLOUR)
		button.disabled = not bool(verb["enabled"])
		KeyHints.set_hint(button, str(verb["hint"]))
		button.pressed.connect(press.bind(index))
		buttons.append(button)
	# The verbs in rows no wider than the card: the first one that may be pressed alone and primary (FEAT.437, "one verb
	# first"), then a keeper's role's in rows of their own, then the others, then the marks.
	var parts: Array = SubjectVerbs.rows(verbs)
	var lead: int = lead_verb()
	if lead >= 0:
		HudStyle.set_role(buttons[lead], &"primary")
	var at: int = 0
	for part: Array in parts:
		var row: HBoxContainer = null
		var used: float = 0.0
		for i: int in range(part.size()):
			var wide: float = verb_width(buttons[at])
			if row == null or used + VERB_GAP + wide > VERB_WIDTH or at == lead or at == lead + 1:
				row = HBoxContainer.new()
				row.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_theme_constant_override("separation", VERB_GAP)
				var gapped := MarginContainer.new()
				gapped.mouse_filter = Control.MOUSE_FILTER_IGNORE
				gapped.add_theme_constant_override("margin_top", VERB_GAP)
				gapped.add_child(row)
				column.add_child(gapped)
				used = -float(VERB_GAP)
			row.add_child(buttons[at])
			used += VERB_GAP + wide
			at += 1
	if visible:
		resize()

## The verb the card leads with, lit: the first of the first row that may be pressed now, where it is a keeper's role's or a
## container's (Look in, Open, Get from); -1 for none, Examine included.
func lead_verb() -> int:
	var ordered: Array = SubjectVerbs.rows(verbs)
	if ordered.is_empty():
		return -1
	for one: Dictionary in ordered[0]:
		if bool(one.get("enabled", false)) and one.get("kind") != SubjectVerbs.MARK:
			# FIX.776 T1: lit only for a keeper's role or a container's verb; plain Examine leads unlit, with no row of
			# its own.
			if bool(one.get("role", false)) or SubjectVerbs.CONTAINER.has(StringName(one.get("id", &""))) and one.get("id") != &"examine":
				return verbs.find(one)
			return -1
	return -1

## How wide a verb's button is: its word in the small type with the button's margins. Measured, since a button
## that is not in the tree yet does not know its size.
static func verb_width(button: Button) -> float:
	var style: StyleBox = HudStyle.theme_box(button, &"normal")
	return ceilf(button.get_theme_font("font").get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, HudStyle.SMALL_SIZE).x) \
		+ style.get_margin(SIDE_LEFT) + style.get_margin(SIDE_RIGHT)

## A press on the verb at `index` of the card.
func press(index: int) -> void:
	if index < 0 or index >= verbs.size() or not up():
		return
	if kind == FIGURE:
		take_figure(key, verbs[index])
	else:
		take_thing(key, _line, verbs[index])
	if up():
		# What the press changed (a mark, a wait for MUME's word) shows at once.
		_refresh = REFRESH_SECONDS
		fill()

## What the card says, its lines one under the other; "" while it is put away.
func text() -> String:
	if not up():
		return ""
	var said: PackedStringArray = []
	for child: Node in column.get_children():
		if child is Label and not child.is_queued_for_deletion():
			said.append((child as Label).text)
	return "\n".join(said)

## The card's button for the verb `id` ("examine", "mark.friend"), or null.
func button_of(id: StringName) -> Button:
	for index: int in range(verbs.size()):
		if verbs[index]["id"] == id and index < buttons.size():
			return buttons[index]
	return null

# -- Where the card stands --------------------------------------------------------------------------------------

## Where a figure's body is on screen through `through`: round its middle line from its feet to its head, or an
## empty rectangle for one that is not drawn or is behind the camera.
static func figure_rect(view: Node3D, through: Camera3D) -> Rect2:
	if view == null or not is_instance_valid(view) or not view.is_inside_tree() or not view.visible or through == null:
		return Rect2()
	var rect := Rect2()
	for height: float in [0.0, 0.9, 1.8]:
		var point: Vector3 = view.global_position + Vector3(0.0, height, 0.0)
		if through.is_position_behind(point):
			return Rect2()
		var at: Vector2 = through.unproject_position(point)
		rect = Rect2(at, Vector2.ZERO) if is_zero_approx(height) else rect.expand(at)
	var reach: float = maxf(rect.size.y * BODY_SHARE, BODY_LEAST)
	return rect.grow_individual(reach, 0.0, reach, 0.0)

## Where the subject is on screen: a figure's body, a container's extent, for a plain thing the pile it lies in;
## an empty rectangle for one with no place in the scene.
func subject_rect() -> Rect2:
	var through: Camera3D = camera()
	if kind == FIGURE:
		return figure_rect(occupants.view_of(key), through)
	var drawn: Rect2 = containers.screen_rect_of(key, through) if containers != null and is_instance_valid(containers) else Rect2()
	if drawn.has_area() or object_at(key).get("container") == true: return drawn # a container, or a fixture's prop (FEAT.189)
	if pile != null and is_instance_valid(pile) and pile.is_visible_in_tree() and pile.has_meta("extent") and through != null:
		return PropTooltip.screen_rect(through, pile.global_transform, pile.get_meta("extent"))
	return Rect2()

## Where the player's own figure is on screen; empty while it is not drawn (looking out of its eyes).
func player_rect() -> Rect2:
	return figure_rect(ctx.body.actor, camera()) if ctx != null and not ctx.body.first_person() else Rect2()

## The world's part of the screen: what the HUD leaves of it above the bottom window and the band over it.
func world_rect() -> Rect2:
	var whole: Rect2 = get_viewport().get_visible_rect() if is_inside_tree() else Rect2()
	var board: Hud = hud()
	if board == null or not board.free_rect.has_area():
		return whole
	var bounds: Rect2 = board.free_rect
	if board.bars.visible:
		bounds.end.y = minf(bounds.end.y, board.bars.position.y - EDGE)
	return bounds

## Puts the card where it stays: beside the subject, on the side away from the player's figure.
func place() -> void:
	var board: Hud = hud()
	# What the card should leave in sight where it can: the minimap, the player's frame, the room's other figures.
	var avoid: Array[Rect2] = []
	if board != null: avoid.assign([board.map_corner, board.frame.get_global_rect()])
	for id: int in occupants.views:
		if kind != FIGURE or id != key:
			avoid.append(figure_rect(occupants.views[id], camera()))
	card.reset_size()
	var extent: Vector2 = card.get_combined_minimum_size()
	card.size = extent
	var grow := Vector2(0.0, 64.0 if kind == FIGURE and SubjectVerbs.INNKEEPER in roles_of(key) else 0.0)
	card.position = beside(extent + grow, subject_rect(), player_rect(), world_rect(), avoid) + grow

## The card's size again after its lines changed, kept where it stands and inside the world's part of the screen. An
## innkeeper's card keeps its bottom edge, with room above it from place() (FIX.347): its lines ("asking the price…", the
## price, the inn's warning) come and go above the verbs, so that Rent stays under the pointer that pressed it (FIX.241).
func resize() -> void:
	var bottom: float = card.position.y + card.size.y
	card.reset_size()
	var extent: Vector2 = card.get_combined_minimum_size()
	card.size = extent
	var corner: Vector2 = card.position
	if kind == FIGURE and SubjectVerbs.INNKEEPER in roles_of(key):
		corner.y = bottom - extent.y
	card.position = clamped(corner, extent, world_rect())

static func clamped(corner: Vector2, extent: Vector2, bounds: Rect2) -> Vector2:
	return Vector2(clampf(corner.x, bounds.position.x + EDGE, maxf(bounds.position.x + EDGE, bounds.end.x - EDGE - extent.x)),
		clampf(corner.y, bounds.position.y + EDGE, maxf(bounds.position.y + EDGE, bounds.end.y - EDGE - extent.y)))

## Where a card of `extent` stands for a subject drawn in `subject` with the player's figure in `player`, inside
## `bounds`: beside the subject at the height of its middle, on the side away from the player; where that leaves
## the bounds or covers one of the two, over or under the subject, then on the other side. The first place that
## covers neither the subject nor the player's figure nor any of `avoid` is taken; where none is clear, the one
## that covers least, the subject and the player's middle counting most. A subject with no place in the scene (an empty `subject`) has its card in the bounds' lower
## right corner, over the room card that lists it.
static func beside(extent: Vector2, subject: Rect2, player: Rect2, bounds: Rect2, avoid: Array[Rect2] = []) -> Vector2:
	if not subject.has_area():
		return clamped(bounds.end - extent, extent, bounds)
	var middle: Vector2 = subject.get_center()
	var right: bool = not player.has_area() or middle.x >= player.get_center().x
	var sides: Array[float] = [subject.end.x + GAP, subject.position.x - GAP - extent.x]
	if not right:
		sides.reverse()
	var heights: Array[float] = [middle.y - extent.y * 0.5, subject.position.y - GAP - extent.y, subject.end.y + GAP]
	var corners: Array[Vector2] = []
	for x: float in sides:
		corners.append(Vector2(x, heights[0]))
	for y: float in [heights[1], heights[2]]:
		corners.append(Vector2(middle.x - extent.x * 0.5, y))
		for x: float in sides:
			corners.append(Vector2(x, y))
	var best := Vector2.ZERO
	var least: float = INF
	for corner: Vector2 in corners:
		var at: Vector2 = clamped(corner, extent, bounds)
		var taken := Rect2(at, extent)
		# The places in their order: a later one is taken only where an earlier one covers something.
		var cost: float = corners.find(corner) * 0.01
		if taken.has_point(middle):
			cost += 100.0
		if player.has_area() and taken.has_point(player.get_center()):
			cost += 100.0
		if taken.intersects(subject):
			cost += 10.0
		if player.has_area() and taken.intersects(player):
			cost += 5.0
		for other: Rect2 in avoid:
			if other.has_area() and taken.intersects(other):
				cost += 5.0
		if cost < least:
			least = cost
			best = at
	return best
