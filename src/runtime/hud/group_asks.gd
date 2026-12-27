class_name GroupAsks
extends Node

const GROUP_WORDS: String = "group"
const HAND_SECONDS: float = 90.0
const HEAD_LIFT: float = 0.15
const BESIDE: float = 18.0

var ctx: Contexts = null
var hands: Dictionary[String, Dictionary] = {}
var followers_seen: PackedStringArray = []
var now: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
var spot_of: Callable = default_spot

func _init() -> void:
	name = "GroupAsks"

func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts

func _ready() -> void:
	if ctx == null:
		return
	if ctx.session.link != null:
		ctx.session.router().on(Protocol.MMAPPER_ROOM_HAND_RAISED, on_package)
	if ctx.session.group != null:
		followers_seen = ctx.session.group.following.players.duplicate()
		ctx.session.group.following.changed.connect(on_followers)

func on_package(package: String, payload: Variant) -> void:
	if package == Protocol.MMAPPER_ROOM_HAND_RAISED and payload is Dictionary:
		hand_raised(payload)

func hand_raised(payload: Dictionary) -> void:
	if ctx == null or ctx.session.group == null:
		return
	var given: String = str(payload.get("name", "")).strip_edges()
	if given.is_empty():
		given = str(payload.get("keyword", "")).strip_edges()
	offer(ctx.session.group.add_word(given), given, "hand")

func on_followers() -> void:
	var now_following: PackedStringArray = ctx.session.group.following.players
	for name: String in now_following:
		if not followers_seen.has(name):
			offer(ctx.session.group.add_word(name), name, "follow")
	for key: String in hands.keys():
		if str(hands[key].get("by", "")) == "follow" and not now_following.has(str(hands[key]["name"])):
			drop(key)
	followers_seen = now_following.duplicate()

func offer(keyword: String, given: String, by: String) -> void:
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
	hands[key].merge({"keyword": keyword, "name": given if not given.is_empty() else keyword, "at": float(now.call()), "by": by}, true)
	place()

func group_them(key: String) -> void:
	if not hands.has(key):
		return
	var given: String = str(hands[key]["name"])
	drop(key)
	if ctx == null or ctx.session.group == null:
		return
	var command: String = ctx.session.group.add_command(given)
	if not command.is_empty():
		ctx.commands.send_to_mume(command)

func drop(key: String) -> void:
	if hands.has(key):
		(hands[key]["button"] as Button).queue_free()
		hands.erase(key)

func grouped(keyword: String) -> bool:
	return ctx != null and ctx.session.group != null and ctx.session.group.member_called(keyword) != 0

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

func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.group_asks")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.group_asks")

func process_frame_work(_delta: float) -> void:
	place()

func place() -> void:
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
