class_name GroupAsks
extends Node

# Two small asks of the group (FEAT.42; the user, 2026-10-15, reviewing their Powwow setup: "We need a button for group
# tell in Indemma", and instead of Powwow's auto-grouping "Add a button 'group' when someone raises his hand in a room?
# Right next to him."):
#
#   - "gtell", a small plain button just under the group's column (GroupFrames) while the player has a group: it opens
#     the Prompted field labelled "gtell:", and Enter sends `tell group <text>` (MUME's group tell: "tell group ok"
#     answered "You tell the group 'ok'", storage/logs-survey);
#   - "group", a small button beside a player in the room who raised a hand (MMapper.Room.HandRaised: MUME's `raise`
#     social, "Tipp raises his hand."): a click sends `group <keyword>`. Nothing groups anybody by itself. The button
#     goes when they are grouped, leave the room's figures, are clicked, or after HAND_SECONDS.
#
# No tooltips; both buttons are the HUD's muted small ones.

const GTELL_WORDS: String = "gtell"
const GTELL_COMMAND: String = "#prompt gtell: tell group $0"
const GROUP_WORDS: String = "group"
## How long a raised hand keeps its button, in seconds.
const HAND_SECONDS: float = 90.0
## Above the figure's head, in metres, and how far right of its middle, in pixels.
const HEAD_LIFT: float = 0.15
const BESIDE: float = 18.0
const GAP: float = 4.0

var ctx: Contexts = null
var gtell := Button.new()
## Raised hands by keyword, lower case: {"keyword", "name", "at" (ticks seconds), "button"}.
var hands: Dictionary[String, Dictionary] = {}
## The seconds clock, replaced by a test.
var now: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
## Where the head of the room's figure called `keyword` is on screen, or null while none is to be seen:
## (keyword: String) -> Variant. The room's figures through the camera unless a test sets another.
var spot_of: Callable = default_spot

func _init() -> void:
	HeldNodes.own(self)
	name = "GroupAsks"

func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts

func _ready() -> void:
	HudStyle.bare_button(gtell, GTELL_WORDS, HudStyle.TINY_SIZE)
	gtell.name = "GroupTell"
	gtell.visible = false
	gtell.focus_mode = Control.FOCUS_NONE
	gtell.pressed.connect(ask_gtell)
	if ctx == null:
		return
	if ctx.ui.hud != null:
		ctx.ui.hud.mount(gtell, Hud.Mount.ROOT)
	if ctx.session.link != null:
		ctx.session.router().on(Protocol.MMAPPER_ROOM_HAND_RAISED, on_package)

func on_package(package: String, payload: Variant) -> void:
	if package == Protocol.MMAPPER_ROOM_HAND_RAISED and payload is Dictionary:
		hand_raised(payload)

## The gtell button's press: the Prompted field for a group tell.
func ask_gtell() -> void:
	if ctx != null:
		ctx.commands.run(GTELL_COMMAND)

## A hand raised in the room (MMapper.Room.HandRaised's payload): a "group" button for it, unless they are grouped.
func hand_raised(payload: Dictionary) -> void:
	var keyword: String = str(payload.get("keyword", "")).strip_edges()
	if keyword.is_empty() or grouped(keyword):
		return
	var key: String = keyword.to_lower()
	if not hands.has(key):
		var button := Button.new()
		HudStyle.soft_button(button, GROUP_WORDS, HudStyle.TINY_SIZE, 4)
		button.name = "GroupHand_" + keyword
		button.focus_mode = Control.FOCUS_NONE
		button.visible = false
		button.pressed.connect(group_them.bind(key))
		if ctx != null and ctx.ui.hud != null:
			ctx.ui.hud.mount(button, Hud.Mount.ROOT)
		else:
			add_child(button)
		hands[key] = {"button": button}
	hands[key].merge({"keyword": keyword, "name": str(payload.get("name", keyword)), "at": float(now.call())}, true)
	place()

## The "group" button's click: `group <keyword>`, sent as the player's own command.
func group_them(key: String) -> void:
	if not hands.has(key):
		return
	var keyword: String = str(hands[key]["keyword"])
	drop(key)
	if ctx != null:
		ctx.commands.send_to_mume("group " + keyword)

func drop(key: String) -> void:
	if hands.has(key):
		(hands[key]["button"] as Button).queue_free()
		hands.erase(key)

## Whether the one called `keyword` is a member of the group already.
func grouped(keyword: String) -> bool:
	return ctx != null and ctx.session.group != null and ctx.session.group.member_called(keyword) != 0

## Whether the player has a group: a member besides the player and the creatures.
func has_group() -> bool:
	if ctx == null or ctx.session.group == null:
		return false
	for member: Dictionary in ctx.session.group.members.values():
		if not GroupState.is_you(member) and str(member.get("type", "")).to_lower() != "npc":
			return true
	return false

## The room's figure of the one whose name begins with `keyword`, or null.
func figure_of(keyword: String) -> EntityView:
	var occupants: RoomOccupants = ctx.session.occupants if ctx != null else null
	if occupants == null or occupants.chars == null:
		return null
	var wanted: String = keyword.to_lower()
	for id: int in occupants.views:
		var given: String = RoomOccupants.who(occupants.mob_of(id))
		if given == wanted or given.begins_with(wanted + " "):
			var view: EntityView = occupants.views[id]
			if view != null and is_instance_valid(view) and view.is_inside_tree() and view.visible:
				return view
	return null

func default_spot(keyword: String) -> Variant:
	var view: EntityView = figure_of(keyword)
	if view == null:
		return null
	var camera: Camera3D = view.get_viewport().get_camera_3d() if view.is_inside_tree() else null
	if camera == null:
		return null
	var head: Vector3 = view.global_position + Vector3(0.0, view.figure_height() + HEAD_LIFT, 0.0)
	if camera.is_position_behind(head):
		return null
	return camera.unproject_position(head)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.group_asks")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.group_asks")

func process_frame_work(_delta: float) -> void:
	place()

## Lays both out for this frame.
func place() -> void:
	var frames: GroupFrames = ctx.ui.hud.group if ctx != null and ctx.ui.hud != null else null
	gtell.visible = frames != null and frames.is_visible_in_tree() and has_group()
	if gtell.visible:
		var rect: Rect2 = frames.get_global_rect()
		gtell.reset_size()
		gtell.global_position = Vector2(rect.position.x, rect.end.y + GAP)
	var at: float = float(now.call())
	for key: String in hands.keys():
		var hand: Dictionary = hands[key]
		if at - float(hand["at"]) > HAND_SECONDS or grouped(str(hand["keyword"])):
			drop(key)
			continue
		var button: Button = hand["button"]
		var spot: Variant = spot_of.call(str(hand["keyword"]))
		button.visible = spot is Vector2
		if button.visible:
			button.reset_size()
			button.global_position = (spot as Vector2) + Vector2(BESIDE, -button.size.y * 0.5)

func _exit_tree() -> void:
	# Without a HUD (a test) the gtell button was never put anywhere.
	if gtell.get_parent() == null:
		gtell.free()
