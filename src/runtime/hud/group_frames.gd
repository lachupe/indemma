class_name GroupFrames
extends Control

signal assist_requested(word: String)
signal follower_picked(id: int)
signal manage_requested(id: int)
signal block_moved

const CARD_WIDTH: float = 200.0
const CARD_HEIGHT: float = 58.0
const CARD_PORTRAIT: float = 50.0
const CARD_GAP: float = 14.0
const SMALL_WIDTH: float = 130.0
const SMALL_NAME: float = 14.0
const SMALL_LINE: float = 3.0
const SMALL_ROWS: int = 4
const SMALL_GAP: float = 6.0
const CHIP_HEIGHT: float = 18.0
const CHIP_GAP: float = 6.0
const MORE_TEXT: String = "+%d"
const WAITING_TEXT_ONE: String = "%s joined · show"
const WAITING_MOST: int = 3
const WAITING_MORE_TEXT: String = "%d waiting"
const HIDE_SECONDS: float = 8.0
const HIDE_SIDE: float = 16.0
const FOLLOWERS_WIDTH: float = 246.0
const GAP: float = 4.0
const LINE_HEIGHT: float = 16.0
const THIN_HP: float = 6.0
const THIN_BAR: float = 4.0
const COMPACT_NAME: float = 14.0
const WORDS_HEIGHT: float = 15.0
const CARD_ROWS: float = COMPACT_NAME + 3.0 + THIN_HP + THIN_BAR * 2.0 + 4.0 + 1.0 + WORDS_HEIGHT
const AWAY_ALPHA: float = 0.45
const MENU_SHOWN: int = 0
const MENU_WINDOW: int = 90
const MENU_RESET: int = 91
const MENU_TOGGLE: int = 100
const MENU_BOND: int = 300
const LEADS_TEXT: String = "leads"
const FOLLOWING_TEXT: String = "following"
const PROTECTED_TEXT: String = "protected"
const WAITING_TEXT: Dictionary[String, String] = {"follow": "follow…", "protect": "protect…"}
const FOLLOWER_HEAD: float = 14.0
const FOLLOWER_HEIGHT: float = 22.0
const FOLLOWER_TEXT: float = 15.0
const FOLLOWER_BAR: float = 3.0
const FOLLOWER_GAP: float = 2.0
const FOLLOWERS_TITLE: String = "Followers"
const PICKED_MARK: float = 3.0
const FOLLOWING_TOKEN: StringName = &"good"
const LOST_TOKEN: StringName = &"partial"
const GONE_TOKEN: StringName = &"off"
const PIP: float = 2.5
const REFUSED_TEXT: String = "refused"
const COUNT_TEXT: String = "×%d"
const UNGROUPED_TEXT: String = "not grouped"
const ALL_LOST_TEXT: String = "all lost"
const FLASH_SECONDS: float = 1.0
const DRAG_START: float = 6.0
const LIFTED: int = 4
const RESET_TEXT: String = "Reset place and order"
const PERIL_EDGE: float = 1.0
const PERIL_EDGE_WORSE: float = 2.0
const PERIL_BEAT: float = 1.2
const PERIL_LEAST: float = 0.35
const COLOUR_EDGE: float = 3.0
const CHOICE_WORDS: Dictionary = {&"auto": "Auto", &"core": "Core", &"small": "Small", &"hidden": "Hidden"}

class CoreCard extends Control:
	var sanctuary: String = ""
	var state: String = ""
	var member_id: int = 0
	var colour := GroupState.NO_COLOUR
	var peril: int = 0
	var chosen: bool = false
	var targeted: bool = false
	var who: String = ""
	var scale_by: float = 1.0
	var portrait := UnitFrame.Portrait.new()
	var looks: PlayerLooks = null
	var introduced: bool = false
	var hp := VitalBar.new()
	var mana := VitalBar.new()
	var moves := VitalBar.new()

	func _init() -> void:
		name = "CoreCard"
		HudStyle.on_theme(self, queue_redraw)
		mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(portrait)
		for pair: Array in [[hp, &"hp", "HitPoints"], [mana, &"mana", "Mana"], [moves, &"moves", "Moves"]]:
			var bar: VitalBar = pair[0]
			bar.name = pair[2]
			bar.configure_token(pair[1], "")
			bar.show_text = false
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(bar)
		hp.segments = UnitFrame.SEGMENTS

	static func extent(by: float) -> Vector2:
		return Vector2(roundf(CARD_WIDTH * by), maxf(roundf(CARD_HEIGHT * by), CARD_ROWS + 2.0))

	func layout_for(by: float) -> void:
		scale_by = by
		var pad: float = UnitFrame.PAD
		var whole: Vector2 = extent(by)
		var side: float = roundf(CARD_PORTRAIT * by)
		portrait.position = Vector2(pad, (whole.y - side) * 0.5)
		portrait.size = Vector2.ONE * side
		var left: float = portrait.get_rect().end.x + 8.0
		var width: float = whole.x - left - pad
		hp.position = Vector2(left, name_top() + COMPACT_NAME + 3.0)
		hp.size = Vector2(width, THIN_HP)
		mana.position = Vector2(left, hp.position.y + THIN_HP + 2.0)
		mana.size = Vector2(width, THIN_BAR)
		moves.position = Vector2(left, mana.position.y + THIN_BAR + 2.0)
		moves.size = Vector2(width, THIN_BAR)
		size = whole
		queue_redraw()

	func name_top() -> float:
		return floorf((extent(scale_by).y - CARD_ROWS) * 0.5)

	func name_row() -> Rect2:
		return Rect2(hp.position.x, name_top(), size.x - hp.position.x - UnitFrame.PAD, COMPACT_NAME)

	func words_row() -> Rect2:
		return Rect2(hp.position.x, moves.position.y + THIN_BAR + 1.0, hp.size.x, WORDS_HEIGHT)

	func show_member(member: Dictionary, first: bool) -> void:
		GroupFrames.show_pools([hp, mana, moves], member, first)
		hp.grade(GroupState.pool_word(member, "hp"), CharVitals.number(member.get("hp"), 1.0))
		who = GroupFrames.name_of(member)
		KeyHints.set_hint(self, GroupFrames.health_hint(who, member))
		var race: String = str(member.get("race", ""))
		if race != portrait.race or portrait.texture == null:
			portrait.set_race(race)
		var chosen: String = looks.avatar_of(str(member.get("name", "")), portrait.race_id(race)) if looks != null else ""
		if chosen.is_empty():
			if introduced:
				portrait.set_race(race)
			portrait.find_avatar(str(member.get("sex", "")), str(member.get("class", "")), who)
		elif chosen != portrait.avatar_id:
			portrait.set_avatar(chosen)
		introduced = not chosen.is_empty()
		queue_redraw()

	func _draw() -> void:
		draw_style_box(HudStyle.panel(Color(HudStyle.ink(self, &"surface_corner"), HudFade.GROUP_ALPHA), UnitFrame.PAD), Rect2(Vector2.ZERO, size))
		if targeted:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-1.0), HudStyle.ink(self, &"danger"), false, 2.0)
		elif chosen:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-1.0), HudStyle.ink(self, &"focus"), false, 2.0)
		GroupFrames.draw_name_line(self, name_row(), who, state, sanctuary)
		GroupFrames.draw_peril(self, peril)

class SmallLine extends Control:
	var sanctuary: String = ""
	var state: String = ""
	var member_id: int = 0
	var colour := GroupState.NO_COLOUR
	var peril: int = 0
	var chosen: bool = false
	var targeted: bool = false
	var who: String = ""
	var hp := VitalBar.new()
	var mana := VitalBar.new()
	var moves := VitalBar.new()

	func _init() -> void:
		name = "SmallLine"
		HudStyle.on_theme(self, queue_redraw)
		mouse_filter = Control.MOUSE_FILTER_STOP
		for pair: Array in [[hp, &"hp", "HitPoints"], [mana, &"mana", "Mana"], [moves, &"moves", "Moves"]]:
			var bar: VitalBar = pair[0]
			bar.name = pair[2]
			bar.configure_token(pair[1], "")
			bar.show_text = false
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(bar)

	static func extent(by: float) -> Vector2:
		return Vector2(roundf(SMALL_WIDTH * by), 2.0 + SMALL_NAME + 1.0 + (SMALL_LINE + 1.0) * 3.0 + WORDS_HEIGHT + 1.0)

	func layout_for(by: float) -> void:
		var whole: Vector2 = extent(by)
		var left: float = UnitFrame.PAD
		var width: float = whole.x - UnitFrame.PAD * 2.0
		var y: float = 2.0 + SMALL_NAME + 1.0
		for bar: VitalBar in [hp, mana, moves]:
			bar.position = Vector2(left, y)
			bar.size = Vector2(width, SMALL_LINE)
			y += SMALL_LINE + 1.0
		size = whole
		queue_redraw()

	func name_row() -> Rect2:
		return Rect2(UnitFrame.PAD, 2.0, size.x - UnitFrame.PAD * 2.0, SMALL_NAME)

	func words_row() -> Rect2:
		return Rect2(UnitFrame.PAD, moves.position.y + SMALL_LINE + 1.0, hp.size.x, WORDS_HEIGHT)

	func show_member(member: Dictionary, first: bool) -> void:
		GroupFrames.show_pools([hp, mana, moves], member, first)
		hp.grade(GroupState.pool_word(member, "hp"), CharVitals.number(member.get("hp"), 1.0))
		who = GroupFrames.name_of(member)
		KeyHints.set_hint(self, GroupFrames.health_hint(who, member))
		queue_redraw()

	func _draw() -> void:
		draw_style_box(HudStyle.panel(Color(HudStyle.ink(self, &"surface_corner"), HudFade.GROUP_ALPHA), UnitFrame.PAD), Rect2(Vector2.ZERO, size))
		if targeted:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-1.0), HudStyle.ink(self, &"danger"), false, 2.0)
		elif chosen:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-1.0), HudStyle.ink(self, &"focus"), false, 2.0)
		GroupFrames.draw_name_line(self, name_row(), who, state, sanctuary)
		GroupFrames.draw_peril(self, peril)

class Chip extends Control:
	var words: String = ""
	var member_id: int = 0
	var member_name: String = ""

	func _init() -> void:
		name = "Chip"
		HudStyle.on_theme(self, queue_redraw)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func show_words(said: String) -> void:
		words = said
		var font: Font = get_theme_default_font()
		size = Vector2(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE).x + UnitFrame.PAD * 3.0, CHIP_HEIGHT)
		queue_redraw()

	func _draw() -> void:
		draw_style_box(HudStyle.panel(Color(HudStyle.ink(self, &"surface_corner"), HudFade.GROUP_ALPHA), CHIP_HEIGHT * 0.5), Rect2(Vector2.ZERO, size))
		var font: Font = get_theme_default_font()
		var baseline: float = (size.y + font.get_ascent(HudStyle.TINY_SIZE) - font.get_descent(HudStyle.TINY_SIZE)) * 0.5
		draw_string(font, Vector2(UnitFrame.PAD * 1.5, baseline), words, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE, HudStyle.ink(self, &"text"))

class FollowerLine extends Control:
	var member_id: int = 0
	var colour := GroupState.NO_COLOUR
	var picked: bool = false
	var who: String = ""
	var label: String = ""
	var stance: String = ""
	var state: String = FollowersState.FOLLOWING
	var status: String = ""
	var note: String = ""
	var grouped: bool = true
	var away: bool = false
	var flashing: bool = false
	var peril: int = 0
	var chosen: bool = false
	var targeted: bool = false
	var went: String = ""
	var hp := VitalBar.new()

	func _init() -> void:
		name = "FollowerLine"
		mouse_filter = Control.MOUSE_FILTER_STOP
		hp.name = "HitPoints"
		hp.configure_token(&"hp", "")
		hp.show_text = false
		hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hp)

	func layout_for(width: float) -> void:
		hp.position = Vector2(UnitFrame.PAD, 1.0 + FOLLOWER_TEXT + 1.0)
		hp.size = Vector2(width - UnitFrame.PAD * 2.0, FOLLOWER_BAR)
		size = Vector2(width, FOLLOWER_HEIGHT)
		queue_redraw()

	func show_follower(entry: Dictionary, label_word: String, first: bool) -> void:
		var member: Dictionary = entry["member"]
		var said: String = GroupState.pool_word(member, "hp")
		var fraction: float = GroupFrames.follower_fraction(member)
		hp.set_state(fraction, said.capitalize(), "", fraction >= 0.0 and CharVitals.pool_figures(member, "hp").is_empty(), "")
		if first:
			hp.settle()
		hp.grade(said, CharVitals.number(member.get("hp"), 1.0))
		who = GroupFrames.follower_name(member)
		label = label_word
		var position_word: String = str(member.get("position", "")).to_lower()
		stance = "" if position_word in ["", "standing", "fighting"] else position_word
		state = str(entry["state"])
		grouped = bool(entry["grouped"])
		note = "" if grouped else UNGROUPED_TEXT
		away = FollowersState.bound(entry) and not bool(entry["here"])
		status = GroupFrames.status_of(entry)
		hp.visible = grouped or fraction >= 0.0
		hp.modulate.a = AWAY_ALPHA if away else 1.0
		tooltip_text = ""
		queue_redraw()

	func text() -> String:
		return who if label.is_empty() else "%s · %s" % [who, label]

	func state_colour() -> Color:
		match state:
			FollowersState.REFUSING:
				return HudStyle.ink(self, &"warning")
			FollowersState.LOST:
				return HudStyle.ink(self, LOST_TOKEN)
			FollowersState.LEFT, FollowersState.DEAD:
				return HudStyle.ink(self, GONE_TOKEN)
		return HudStyle.ink(self, &"warning" if not status.is_empty() else FOLLOWING_TOKEN)

	func _draw() -> void:
		draw_style_box(HudStyle.panel(Color(HudStyle.ink(self, &"surface_corner"), HudFade.GROUP_ALPHA), UnitFrame.PAD), Rect2(Vector2.ZERO, size))
		if targeted:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-1.0), HudStyle.ink(self, &"danger"), false, 2.0)
		elif chosen:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-1.0), HudStyle.ink(self, &"focus"), false, 2.0)
		if flashing or picked:
			draw_style_box(HudStyle.panel(HudStyle.ground(self, &"partial" if flashing else &"accent", HudStyle.FLASH_ALPHA if flashing else HudStyle.PICKED_ALPHA), UnitFrame.PAD), Rect2(Vector2.ZERO, size))
		GroupFrames.draw_colour(self, colour, peril)
		var left: float = UnitFrame.PAD
		if picked:
			var edge: float = GroupFrames.colour_rect(size, peril).end.x + 1.0 if colour.a > 0.0 else 0.0
			draw_rect(Rect2(edge, 2.0, PICKED_MARK, size.y - 4.0), HudStyle.ink(self, &"title"))
			left += edge
			left += PICKED_MARK
		var font: Font = get_theme_default_font()
		var baseline: float = 1.0 + (FOLLOWER_TEXT + font.get_ascent(HudStyle.SMALL_SIZE) - font.get_descent(HudStyle.SMALL_SIZE)) * 0.5
		var right: float = size.x - UnitFrame.PAD
		var dim: float = AWAY_ALPHA if away else 1.0
		var centre := Vector2(left + PIP, 1.0 + FOLLOWER_TEXT * 0.5 + 0.5)
		if grouped:
			draw_circle(centre, PIP, state_colour())
		else:
			draw_arc(centre, PIP - 0.5, 0.0, TAU, 16, state_colour(), 1.0, true)
		left += PIP * 2.0 + 4.0
		var said: String = hp.word.to_lower() if hp.known else ""
		var lying: String = "" if stance == status else stance
		for part: Array in [[said, Color(HudStyle.ink(null, &"danger") if hp.danger or hp.dying else HudStyle.ink(null, &"text_dim"), dim)], [lying, Color(HudStyle.ink(null, &"text_dim"), dim)],
				[status, state_colour()], [note, HudStyle.ink(null, &"text_dim")]]:
			var words: String = part[0]
			if words.is_empty():
				continue
			var width: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE).x
			draw_string(font, Vector2(right - width, baseline), words, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE, part[1])
			right -= width + 6.0
		var tail: String = "" if label.is_empty() else " · " + label
		var tail_width: float = font.get_string_size(tail, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x if not tail.is_empty() else 0.0
		var shown: String = UnitFrame.fitted(font, who, maxf(right - left - tail_width, 12.0))
		draw_string(font, Vector2(left, baseline), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE,
			Color(HudStyle.ink(null, &"title") if picked else HudStyle.ink(null, &"text"), dim))
		if not tail.is_empty():
			var at: float = left + font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x
			draw_string(font, Vector2(at, baseline), tail, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE, Color(HudStyle.ink(null, &"title"), dim))
		GroupFrames.draw_peril(self, peril)

class FollowerBlock extends Control:
	var title: String = FOLLOWERS_TITLE
	var warning: String = ""

	func _init() -> void:
		name = "Followers"
		mouse_filter = Control.MOUSE_FILTER_STOP
		visible = false

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		var baseline: float = (FOLLOWER_HEAD + font.get_ascent(HudStyle.TINY_SIZE) - font.get_descent(HudStyle.TINY_SIZE)) * 0.5
		draw_string_outline(font, Vector2(UnitFrame.PAD, baseline), title, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE, 3,
			HudStyle.ink(self, &"shadow"))
		draw_string(font, Vector2(UnitFrame.PAD, baseline), title, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE, HudStyle.ink(self, &"text_dim"))
		if not warning.is_empty():
			var at: float = UnitFrame.PAD + font.get_string_size(title + " · ", HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE).x
			draw_string_outline(font, Vector2(at, baseline), warning, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE, 3, HudStyle.ink(self, &"shadow"))
			draw_string(font, Vector2(at, baseline), warning, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE, HudStyle.ink(self, LOST_TOKEN))

var view := GroupView.new()
var looks: PlayerLooks = null
var state: GroupState
var followers: FollowersState
var targets: TargetState
var avatar: AvatarState
var player_room: int = 0
var column_width: float = 246.0
var room_below: float = 600.0
var items: Dictionary[int, Control] = {}
var tiers: Dictionary[int, StringName] = {}
var shown: Array[int] = []
var _delivering: bool = false
var _stale: bool = false
var left_out: int = 0
var more: Chip
var waiting_chips: Array[Chip] = []
var hide_buttons: Dictionary[int, Button] = {}
var joined_at: Dictionary[int, float] = {}
var followers_block := FollowerBlock.new()
var follower_items: Dictionary[int, FollowerLine] = {}
var follower_shown: Array[int] = []
var followers_left_out: int = 0
var picked: int = 0
var flash_until: Dictionary[int, float] = {}
var _due: float = INF
var _hide_due: float = INF
var hide_timer := Timer.new()
var notes: Dictionary[int, Label] = {}
var tags: Dictionary[int, Label] = {}
var send: Callable
var menu_offers: Array[Dictionary] = []
var edges: Dictionary[int, ColorRect] = {}
var _pulsing: bool = false
var players_room: float = 600.0
var _chars: RoomChars
var menu := PopupMenu.new()
var menu_for: int = 0
var menu_names: PackedStringArray = []
var confirm := ConfirmationDialog.new()
var confirming: Dictionary = {}
var _ridden: Dictionary[int, bool] = {}
var home := Vector2.ZERO
var held_id: int = 0
var held_card: Control
var held_at := Vector2.ZERO
var held_corner := Vector2.ZERO
var pointer_at := Vector2.ZERO
var dragging: bool = false
var lifted_by := Vector2.ZERO
var drop_mark := Panel.new()
var filled: bool = false
var timer_sheet: CharSheet
var next_timer: float = 0.0

func _init() -> void:
	name = "GroupFrames"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.name = "GroupView"
	add_child(view)
	add_child(followers_block)
	followers_block.gui_input.connect(on_block_input)
	menu.name = "GroupMenu"
	add_child(menu)
	menu.id_pressed.connect(on_menu)
	confirm.name = "GroupConfirm"
	confirm.dialog_text = "Disband the group?"
	confirm.ok_button_text = "Disband"
	confirm.confirmed.connect(on_confirmed)
	confirm.canceled.connect(on_confirm_canceled)
	add_child(confirm)
	view.changed.connect(refresh)
	set_meta(WindowFrame.REPLACE, stand)
	drop_mark.name = "DropMark"
	drop_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drop_mark.z_index = 2
	drop_mark.visible = false
	add_child(drop_mark)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			let_go())
	hide_timer.name = "HideTimer"
	hide_timer.one_shot = true
	hide_timer.timeout.connect(refresh)
	add_child(hide_timer)
	set_process(false)

func watch(group: GroupState, router: PackageRouter = null) -> void:
	state = group
	followers = group.following
	view.watch(group)
	followers.changed.connect(refresh)
	followers.reply.connect(on_reply)
	group.member_joined.connect(on_joined)
	group.member_updated.connect(func(_id: int, _member: Dictionary, _changed: PackedStringArray) -> void: refresh())
	group.member_left.connect(func(id: int, _member: Dictionary) -> void:
		joined_at.erase(id)
		refresh())
	group.group_reset.connect(refresh)
	group.departure_changed.connect(func(_id: int) -> void: refresh())
	group.stands_changed.connect(on_stands_changed)
	if router != null:
		router.on_position(func(payload: Dictionary) -> void:
			set_player_room(maxi(MumeLink.server_id(payload), 0)))
		router.on_delivery(delivery_began, delivery_ended)
	refresh()

func on_joined(id: int, member: Dictionary) -> void:
	if not state.forming and not GroupState.is_npc(member) and not GroupState.is_you(member) and not view.stored(str(member.get("name", ""))):
		joined_at[id] = now()
	refresh()

static func now() -> float:
	return Time.get_ticks_msec() / 1000.0

func avatar_state_of(id: int) -> String:
	return avatar.member(id) if avatar != null else ""

func bind_avatar(source: AvatarState) -> void:
	avatar = source
	source.changed.connect(refresh)
	refresh()

func open_profile(store: ProfileStore, profile: Dictionary) -> void:
	view.open(store, profile)

func bind_fight(source: TargetState) -> void:
	if targets != null and targets != source:
		if targets.selection_changed.is_connected(_on_selection_changed):
			targets.selection_changed.disconnect(_on_selection_changed)
		if targets.target_changed.is_connected(_on_target_changed):
			targets.target_changed.disconnect(_on_target_changed)
	targets = source
	if targets != null:
		if not targets.selection_changed.is_connected(_on_selection_changed):
			targets.selection_changed.connect(_on_selection_changed)
		if not targets.target_changed.is_connected(_on_target_changed):
			targets.target_changed.connect(_on_target_changed)
	watch_room()
	refresh()

func _on_selection_changed(_info: Dictionary) -> void:
	refresh()

func _on_target_changed() -> void:
	refresh()

func watch_room() -> void:
	var chars: RoomChars = targets.chars if targets != null else null
	if chars == _chars:
		return
	if _chars != null and is_instance_valid(_chars) and _chars.occupants_reset.is_connected(on_room_reset):
		_chars.occupants_reset.disconnect(on_room_reset)
		_chars.occupant_added.disconnect(on_room_changed)
		_chars.occupant_removed.disconnect(on_room_changed)
		_chars.occupant_updated.disconnect(on_room_updated)
	_chars = chars
	if _chars != null:
		_chars.occupants_reset.connect(on_room_reset)
		_chars.occupant_added.connect(on_room_changed)
		_chars.occupant_removed.connect(on_room_changed)
		_chars.occupant_updated.connect(on_room_updated)

func on_room_reset() -> void:
	forget_beckon()
	refresh()

func forget_beckon() -> void:
	if followers != null and _chars != null:
		followers.forget_beckon(_chars)

func on_room_changed(_id: int, _mob: Dictionary) -> void:
	forget_beckon()
	if followers_block.visible or has_followers():
		refresh()

func on_room_updated(_id: int, _mob: Dictionary, changed: PackedStringArray) -> void:
	if has_followers() and ("labels" in changed or RoomChars.mount_changed(changed)):
		refresh()
	elif avatar != null and not shown.is_empty() and ("fighting" in changed or "position" in changed
			or RoomChars.mount_changed(changed)):
		refresh()

func has_followers() -> bool:
	return followers != null and not followers.list().is_empty()

func set_player_room(id: int) -> void:
	if id != player_room:
		player_room = id
		if followers != null:
			followers.set_player_room(id)
		refresh()

func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.group_frames")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.group_frames")

func update_sanctuary(item: Control, id: int) -> void:
	var word: String = ""
	if timer_sheet != null and state != null and TypedRead.flag(state.members.get(id, {}), "sanctuary"):
		var time_left: String = timer_sheet.timers.sanctuary(id, timer_sheet.affects.places.seconds_of("sanctuary"))
		if not time_left.is_empty():
			word = "S" if time_left == "active" else ("S!" if time_left == "overdue" else "S" + time_left)
	if item.get("sanctuary") != word:
		item.set("sanctuary", word)
		item.queue_redraw()

func process_frame_work(_delta: float) -> void:
	if timer_sheet != null and not items.is_empty() and now() >= next_timer:
		next_timer = now() + 0.5
		for id: int in items:
			update_sanctuary(items[id], id)
	if _pulsing:
		for item: Control in items.values() + follower_items.values():
			if int(item.get("peril")) >= 2:
				item.queue_redraw()
	if followers == null or followers.now() < _due:
		return
	followers.tick()
	refresh()

func on_reply(answer: Dictionary) -> void:
	if str(answer.get("result", "")) != "failed":
		return
	for id: Variant in answer.get("ids", []):
		flash_until[int(id)] = followers.now() + FLASH_SECONDS
	refresh()

static func status_of(entry: Dictionary) -> String:
	var said: String = str(entry.get("state", ""))
	if said in [FollowersState.DEAD, FollowersState.LEFT, FollowersState.LOST]:
		return said
	var count: int = int(entry.get("refusals", 0))
	if bool(entry.get("refused", false)):
		return REFUSED_TEXT if count < 2 else "%s %s" % [REFUSED_TEXT, COUNT_TEXT % count]
	return COUNT_TEXT % count if count > 0 else ""

func place(at: Vector2, width: float, bottom: float) -> void:
	home = at
	column_width = width
	room_below = maxf(bottom - at.y, 0.0)
	refresh()

static func name_of(member: Dictionary) -> String:
	var given: String = RoomChars.bare_name(member)
	return given if not given.is_empty() else "someone"

static func show_pools(bars: Array, member: Dictionary, first: bool) -> void:
	for index: int in range(bars.size()):
		var bar: VitalBar = bars[index]
		var pool: String = CharVitals.POOLS[index]
		var fraction: float = CharVitals.pool_fraction(member, pool)
		var figures: String = CharVitals.pool_figures(member, pool)
		bar.set_state(fraction, GroupState.pool_word(member, pool).capitalize(), figures, figures.is_empty() and fraction >= 0.0, "")
		if first:
			bar.settle()

static func health_hint(who: String, member: Dictionary) -> String:
	var said: String = GroupState.pool_word(member, "hp").to_lower()
	var hint: String = "" if said.is_empty() else "%s · %s" % [who, said]
	if member.has(CharVitals.MOVES_OLD):
		var moves: String = GroupState.pool_word(member, "mp")
		var last: String = "moves unknown" if moves.is_empty() else "last moves report: " + moves
		return "%s · %s" % [who if hint.is_empty() else hint, last]
	return hint

static func draw_name_line(on: Control, row: Rect2, who: String, state_word: String = "", sanctuary: String = "") -> void:
	var font: Font = on.get_theme_default_font()
	var baseline: float = row.position.y + (row.size.y + font.get_ascent(HudStyle.SMALL_SIZE) - font.get_descent(HudStyle.SMALL_SIZE)) * 0.5
	var lead: float = UnitFrame.state_lead(on, state_word)
	var available: float = maxf(row.size.x - lead, 0.0)
	if not sanctuary.is_empty():
		var badge: String = sanctuary
		if font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x + 38.0 > available:
			badge = "S"
		var wide: float = font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x
		if available >= wide + 28.0:
			available -= wide + UnitFrame.STATE_GAP
			on.draw_string(font, Vector2(row.end.x - wide, baseline), badge, HORIZONTAL_ALIGNMENT_LEFT, -1,
				HudStyle.SMALL_SIZE, HudStyle.ink(on, &"warning" if badge == "S!" else &"effect_gained"))
	var shown_name: String = UnitFrame.fitted(font, who, available)
	on.draw_string(font, Vector2(row.position.x, baseline), shown_name, HORIZONTAL_ALIGNMENT_LEFT, row.size.x,
		HudStyle.SMALL_SIZE, HudStyle.ink(on, &"text"))
	if lead <= 0.0:
		return
	var name_width: float = font.get_string_size(shown_name, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.SMALL_SIZE).x
	UnitFrame.draw_state(on, Vector2(row.position.x + name_width + UnitFrame.STATE_GAP, baseline), state_word)

static func draw_peril(on: Control, rank: int) -> void:
	if rank <= 0:
		return
	var worse: bool = rank >= 2
	var strength: float = 1.0
	if worse:
		strength = lerpf(PERIL_LEAST, 1.0, absf(sin(Time.get_ticks_msec() / 1000.0 * PI * PERIL_BEAT)))
	var width: float = PERIL_EDGE_WORSE if worse else PERIL_EDGE
	on.draw_rect(Rect2(Vector2.ONE * width * 0.5, on.size - Vector2.ONE * width), Color(HudStyle.ink(on, &"danger"), strength), false, width)

static func colour_rect(extent: Vector2, peril: int) -> Rect2:
	var inset: float = 0.0 if peril <= 0 else (PERIL_EDGE_WORSE if peril >= 2 else PERIL_EDGE)
	return Rect2(inset, maxf(1.0, inset), COLOUR_EDGE, extent.y - maxf(1.0, inset) * 2.0)

static func draw_colour(on: Control, colour: Color, peril: int) -> void:
	if colour.a > 0.0:
		on.draw_rect(colour_rect(on.size, peril), colour)

func others() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if state == null:
		return list
	for id: int in state.members:
		var member: Dictionary = state.members[id]
		if GroupState.is_you(member):
			continue
		list.append(member)
	return list

func own_room() -> int:
	return followers.own_room() if followers != null else player_room

func in_room(member: Dictionary) -> bool:
	return state == null or state.in_room(member)

func bound_followers() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if followers != null:
		for entry: Dictionary in followers.list():
			if FollowersState.bound(entry):
				list.append(entry["member"])
	return list

func known_label(member: Dictionary) -> String:
	var entry: Dictionary = followers.entry(int(member.get("id", 0))) if followers != null else {}
	return str(entry["label"]) if not entry.is_empty() else GroupState.label_word(member)

static func follower_name(member: Dictionary) -> String:
	var given: String = name_of(member)
	return given.substr(0, 1).to_upper() + given.substr(1)

static func follower_fraction(member: Dictionary) -> float:
	var current: float = CharVitals.number(member.get("hp"), -INF)
	var maximum: float = CharVitals.number(member.get("maxhp"), -1.0)
	if current > -INF and maximum <= 0.0 and current >= 0.0 and current <= 100.0:
		return current / 100.0
	return CharVitals.pool_fraction(member, "hp")

func figures() -> Dictionary[int, Dictionary]:
	if state == null or targets == null or targets.chars == null:
		return {}
	return state.figures(targets.chars)

func figure_of(member: Dictionary) -> Dictionary:
	return figures().get(int(member.get("id", 0)), {"occupant": -1, "by": "", "certain": false, "ambiguous": false, "candidates": [], "follower": false})

func follower_occupant(member: Dictionary) -> int:
	return int(figure_of(member)["occupant"])

func figure_is_ours(member: Dictionary) -> bool:
	return follower_occupant(member) >= 0

func certain_occupant(member: Dictionary) -> int:
	var figure: Dictionary = figure_of(member)
	return int(figure["occupant"]) if bool(figure["certain"]) else -1

func follower_label(member: Dictionary) -> String:
	var said: String = known_label(member)
	if not said.is_empty():
		return said
	var occupant: int = certain_occupant(member)
	if occupant < 0:
		return ""
	var words: PackedStringArray = GroupState.room_labels(targets.chars.occupants[occupant])
	return words[0] if not words.is_empty() else ""

func ridden_member() -> int:
	if targets == null or targets.chars == null or followers == null:
		return 0
	var mount: int = targets.chars.own_mount()
	if mount < 0:
		return 0
	var id: int = state.whose_figure(targets.chars, mount) if state != null else 0
	return id if FollowersState.bound(followers.entry(id)) else 0

func orderable() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if followers == null:
		return list
	var ridden: int = ridden_member()
	if ridden != 0:
		_ridden[ridden] = true
	var listed: Dictionary[int, bool] = {}
	for entry: Dictionary in followers.list():
		var id: int = int(entry["id"])
		listed[id] = true
		if FollowersState.takes_orders(entry) and not _ridden.has(id):
			list.append(entry["member"])
	for id: int in _ridden.keys():
		if not listed.has(id):
			_ridden.erase(id)
	return list

func follower_order() -> Array[int]:
	var ids: Array[int] = []
	if followers == null:
		return ids
	var ridden: int = ridden_member()
	for entry: Dictionary in followers.list():
		var id: int = int(entry["id"])
		if id != ridden:
			ids.append(id)
	return ids

func picked_member() -> Dictionary:
	var entry: Dictionary = followers.entry(picked) if picked != 0 and followers != null else {}
	return entry["member"] if FollowersState.bound(entry) else {}

func set_picked(id: int) -> void:
	if id == picked:
		return
	picked = id
	for other: int in follower_items:
		follower_items[other].picked = other == picked
		follower_items[other].queue_redraw()
	follower_picked.emit(picked)

func next_follower() -> void:
	var ids: Array[int] = []
	for id: int in follower_order():
		if FollowersState.bound(followers.entry(id)):
			ids.append(id)
	var at: int = ids.find(picked)
	set_picked(ids[at + 1] if at + 1 < ids.size() else 0)

func follower_rows(count: int) -> int:
	if count <= 0:
		return 0
	return clampi(int(floorf((room_below - FOLLOWER_HEAD + FOLLOWER_GAP) / (FOLLOWER_HEIGHT + FOLLOWER_GAP))), 0, count)

static func block_height(rows: int) -> float:
	return FOLLOWER_HEAD + rows * FOLLOWER_HEIGHT + maxi(rows - 1, 0) * FOLLOWER_GAP

func place_followers(ids: Array[int], rows: int, top: float, width: float) -> float:
	follower_shown.clear()
	followers_left_out = ids.size() - rows
	var at_now: float = followers.now() if followers != null else 0.0
	for id: int in follower_items.keys():
		var to: int = followers.current_id(id)
		if to != id and not ids.has(id) and ids.has(to) and not follower_items.has(to):
			follower_items[to] = follower_items[id]
			follower_items[to].member_id = to
			follower_items.erase(id)
			if flash_until.has(id):
				flash_until[to] = flash_until[id]
	if picked != 0 and (not ids.has(picked) or picked_member().is_empty()):
		var to: int = followers.current_id(picked) if followers != null else picked
		set_picked(to if to != picked and ids.has(to) and FollowersState.bound(followers.entry(to)) else 0)
	for id: int in flash_until.keys():
		if flash_until[id] <= at_now or not ids.has(id):
			flash_until.erase(id)
	var keep: Dictionary[int, bool] = {}
	var y: float = FOLLOWER_HEAD
	for index: int in range(rows):
		var id: int = ids[index]
		var entry: Dictionary = followers.entry(id)
		var member: Dictionary = entry["member"]
		var line: FollowerLine = follower_items.get(id)
		var first: bool = line == null
		if first:
			line = FollowerLine.new()
			line.member_id = id
			line.gui_input.connect(on_follower_input.bind(line))
			followers_block.add_child(line)
			follower_items[id] = line
		keep[id] = true
		follower_shown.append(id)
		line.position = Vector2(0.0, y)
		line.layout_for(width)
		line.picked = id == picked
		var f_occ: int = occupant_of(id)
		line.chosen = targets != null and f_occ >= 0 and targets.shown_id() == f_occ
		line.targeted = targets != null and f_occ >= 0 and targets.target_id() == f_occ
		line.colour = state.colour_of(id) if state != null else GroupState.NO_COLOUR
		line.flashing = flash_until.has(id)
		line.peril = GroupState.danger_rank(member) if FollowersState.bound(entry) else 0
		line.show_follower(entry, follower_label(member), first)
		line.went = state.departure_words(id) if state != null else ""
		if not line.went.is_empty() and line.status in ["", FollowersState.LOST]:
			line.status = line.went
		var gone: bool = str(entry["state"]) == FollowersState.DEAD or str(member.get("position", "")).to_lower() == "dead"
		line.modulate = Color(Color(HudStyle.ink(self, GONE_TOKEN).darkened(0.25), 1.0) if gone else HudStyle.fade(1.0), float(entry["fade"]))
		y += FOLLOWER_HEIGHT + FOLLOWER_GAP
	for id: int in follower_items.keys():
		if not keep.has(id):
			follower_items[id].queue_free()
			follower_items.erase(id)
	followers_block.visible = not ids.is_empty()
	_due = INF
	if followers != null:
		_due = followers.next_change_at()
		for id: int in flash_until:
			_due = minf(_due, flash_until[id])
	if ids.is_empty():
		return top
	var at: float = top + (GAP * 2.0 if top > 0.0 else 0.0)
	followers_block.title = FOLLOWERS_TITLE if followers_left_out <= 0 else "%s · %d more" % [FOLLOWERS_TITLE, followers_left_out]
	followers_block.warning = ALL_LOST_TEXT if followers.all_lost() else ""
	followers_block.position = Vector2(0.0, at)
	followers_block.size = Vector2(width, block_height(rows))
	followers_block.queue_redraw()
	return at + block_height(rows)

func card_size() -> Vector2:
	return CoreCard.extent(view.scale())

func small_size() -> Vector2:
	return SmallLine.extent(view.scale())

func core_count(players: int, cards: int) -> int:
	return mini(mini(cards, int(view.settings()["core_places"])), players)

func card_fit() -> int:
	var card: Vector2 = card_size()
	var room: float = maxf(players_room - CHIP_HEIGHT - GAP, 0.0)
	if view.across():
		return maxi(int(floorf((column_width + CARD_GAP) / (card.x + CARD_GAP))), 0) if room >= card.y else 0
	return maxi(int(floorf((room + GAP) / (card.y + GAP))), 0) if column_width >= card.x else 0

func small_grid(cores: int) -> Dictionary:
	var card: Vector2 = card_size()
	var small: Vector2 = small_size()
	var room: float = maxf(players_room - CHIP_HEIGHT - GAP, 0.0)
	if not view.across():
		var top: float = cores * (card.y + GAP)
		var rows: int = maxi(int(floorf((room - top + GAP) / (small.y + GAP))), 0) if column_width >= small.x else 0
		return {"origin": Vector2(0.0, top), "columns": 1 if rows > 0 else 0, "rows": rows, "step": Vector2(0.0, small.y + GAP)}
	var core_end: float = cores * (card.x + CARD_GAP)
	var beside: int = maxi(int(floorf((column_width - core_end + SMALL_GAP) / (small.x + SMALL_GAP))), 0)
	var step := Vector2(small.x + SMALL_GAP, small.y + SMALL_GAP)
	if beside > 0:
		var rows_beside: int = clampi(int(floorf((room + SMALL_GAP) / step.y)), 0, SMALL_ROWS)
		return {"origin": Vector2(core_end, 0.0), "columns": beside, "rows": rows_beside, "step": step}
	var under: float = card.y + GAP if cores > 0 else 0.0
	var columns: int = maxi(int(floorf((column_width + SMALL_GAP) / step.x)), 0)
	var rows_under: int = clampi(int(floorf((room - under + SMALL_GAP) / step.y)), 0, SMALL_ROWS)
	return {"origin": Vector2(0.0, under), "columns": columns, "rows": rows_under, "step": step}

func fits(players: int) -> Vector2i:
	var cards: int = card_fit()
	var grid: Dictionary = small_grid(core_count(players, cards))
	return Vector2i(cards, int(grid["columns"]) * int(grid["rows"]))

func refresh() -> void:
	if _delivering:
		_stale = true
		return
	_stale = false
	FrameBudget.begin(&"hud.group_frames")
	lay_out()
	FrameBudget.end(&"hud.group_frames")

func delivery_began() -> void:
	_delivering = true

func delivery_ended() -> void:
	_delivering = false
	if _stale:
		refresh()

func lay_out() -> void:
	watch_room()
	var following: Array[int] = follower_order()
	var rows: int = follower_rows(following.size())
	players_room = room_below - (block_height(rows) + GAP * 2.0 if not following.is_empty() else 0.0)
	var players: int = view.players().size()
	var fit: Vector2i = fits(players)
	if view.set_fit(fit.x, fit.y):
		return
	var arranged: Array[Dictionary] = view.arranged() if state != null else ([] as Array[Dictionary])
	var placed: Array[Dictionary] = arranged.filter(func(row: Dictionary) -> bool: return int(row["place"]) >= 0)
	placed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["place"]) < int(b["place"]))
	var keep: Dictionary[int, bool] = {}
	shown.clear()
	var by: float = view.scale()
	var card: Vector2 = card_size()
	var grid: Dictionary = small_grid(core_count(players, fit.x))
	var grid_rows: int = maxi(int(grid["rows"]), 1)
	var grid_step: Vector2 = grid["step"]
	var grid_origin: Vector2 = grid["origin"]
	var bottom: float = 0.0
	var right: float = 0.0
	var cores: int = 0
	var smalls: int = 0
	for row: Dictionary in placed:
		var id: int = int(row["id"])
		var tier: StringName = row["tier"]
		var member: Dictionary = state.members[id]
		var first: bool = not items.has(id) or tiers.get(id, &"") != tier
		if first and items.has(id):
			items[id].queue_free()
			items.erase(id)
		if first:
			items[id] = make_item(tier, id)
			tiers[id] = tier
		var item: Control = items[id]
		keep[id] = true
		shown.append(id)
		var at: Vector2
		if tier == GroupView.CORE:
			item.call("layout_for", by)
			at = Vector2(cores * (card.x + CARD_GAP), 0.0) if view.across() else Vector2(0.0, cores * (card.y + GAP))
			cores += 1
		else:
			item.call("layout_for", by)
			at = grid_origin + Vector2((smalls / grid_rows) * grid_step.x, (smalls % grid_rows) * grid_step.y)
			smalls += 1
		item.position = at
		var occ: int = occupant_of(id)
		item.set("chosen", targets != null and occ >= 0 and targets.shown_id() == occ)
		item.set("targeted", targets != null and occ >= 0 and targets.target_id() == occ)
		item.set("peril", GroupState.danger_rank(member))
		item.set("colour", state.colour_of(id))
		item.set("state", avatar_state_of(id))
		item.call("show_member", member, first)
		update_sanctuary(item, id)
		var tint: Color = Color(HudStyle.ink(self, GONE_TOKEN).darkened(0.25), 1.0) if str(member.get("position", "")).to_lower() == "dead" else HudStyle.fade(1.0)
		item.modulate = Color(tint, 1.0 if in_room(member) else AWAY_ALPHA)
		item.queue_redraw()
		bottom = maxf(bottom, item.get_rect().end.y)
		right = maxf(right, item.get_rect().end.x)
	for id: int in items.keys():
		if not keep.has(id):
			items[id].queue_free()
			items.erase(id)
			tiers.erase(id)
	left_out = arranged.filter(func(row: Dictionary) -> bool: return row["tier"] == GroupView.NONE).size()
	var waiting: Array[Dictionary] = arranged.filter(func(row: Dictionary) -> bool: return row["tier"] == GroupView.WAITING)
	var chip_end: Vector2 = place_chips(waiting, Vector2(0.0, bottom + (GAP if bottom > 0.0 else 0.0)))
	if chip_end.y > 0.0:
		bottom = chip_end.y
		right = maxf(right, chip_end.x)
	place_hide_buttons()
	var end: float = place_followers(following, rows, bottom, minf(column_width, FOLLOWERS_WIDTH))
	size = Vector2(maxf(right, followers_block.size.x if followers_block.visible else 0.0), end)
	place_notes()
	place_tags()
	place_edges()
	lifted_by = Vector2.ZERO
	follow_pointer()
	_pulsing = false
	for item: Control in items.values() + follower_items.values():
		_pulsing = _pulsing or int(item.get("peril")) >= 2
	if state != null:
		_due = minf(_due, state.departures_due())
	var sanctuary_shown: bool = timer_sheet != null and items.values().any(func(card_item: Control) -> bool:
		return not str(card_item.get("sanctuary")).is_empty())
	set_process(_due < INF or _pulsing or sanctuary_shown)
	if _hide_due < INF and hide_timer.is_inside_tree():
		hide_timer.start(maxf(_hide_due - now(), 0.05))
	else:
		hide_timer.stop()

func place_chips(waiting: Array[Dictionary], at: Vector2) -> Vector2:
	var x: float = at.x
	var count: int = mini(waiting.size(), WAITING_MOST)
	var parts: PackedStringArray = []
	if left_out > 0:
		parts.append(MORE_TEXT % left_out)
	if waiting.size() > count:
		parts.append(WAITING_MORE_TEXT % (waiting.size() - count))
	if not parts.is_empty():
		if more == null:
			more = Chip.new()
			more.name = "More"
			more.gui_input.connect(on_chip_input.bind(0))
			add_child(more)
		more.show_words(" · ".join(parts))
		more.position = Vector2(x, at.y)
		more.visible = more.get_rect().end.x <= column_width + 0.5
		x += more.size.x + CHIP_GAP if more.visible else 0.0
	elif more != null:
		more.queue_free()
		more = null
	while waiting_chips.size() > count:
		waiting_chips.pop_back().queue_free()
	for index: int in range(count):
		if index >= waiting_chips.size():
			var made := Chip.new()
			made.name = "Waiting%d" % index
			made.gui_input.connect(on_waiting_input.bind(made))
			add_child(made)
			waiting_chips.append(made)
		var row: Dictionary = waiting[index]
		var chip: Chip = waiting_chips[index]
		chip.member_id = int(row["id"])
		chip.member_name = str(row["name"])
		chip.show_words(WAITING_TEXT_ONE % name_of(row))
		chip.position = Vector2(x, at.y)
		chip.visible = chip.get_rect().end.x <= column_width + 0.5
		x += chip.size.x + CHIP_GAP if chip.visible else 0.0
	if x <= at.x:
		return Vector2.ZERO
	return Vector2(x - CHIP_GAP, at.y + CHIP_HEIGHT)

func place_hide_buttons() -> void:
	var at_now: float = now()
	_hide_due = INF
	var keep: Dictionary[int, bool] = {}
	for id: int in joined_at.keys():
		var until: float = joined_at[id] + HIDE_SECONDS
		if until <= at_now or not state.members.has(id) or view.stored(str(state.members[id].get("name", ""))):
			joined_at.erase(id)
			continue
		_hide_due = minf(_hide_due, until)
		if not items.has(id):
			continue
		keep[id] = true
		var button: Button = hide_buttons.get(id)
		if button == null:
			button = Button.new()
			button.name = "Hide%d" % id
			button.text = "×"
			button.flat = true
			button.focus_mode = Control.FOCUS_NONE
			button.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
			button.pressed.connect(hide_member.bind(id))
			button.z_index = 2
			add_child(button)
			hide_buttons[id] = button
		var item: Control = items[id]
		button.size = Vector2.ONE * HIDE_SIDE
		button.position = item.position + Vector2(item.size.x - HIDE_SIDE, 0.0)
	for id: int in hide_buttons.keys():
		if not keep.has(id):
			hide_buttons[id].queue_free()
			hide_buttons.erase(id)

func hide_member(id: int) -> void:
	var member: Dictionary = state.member_of(id) if state != null else {}
	if member.is_empty():
		return
	joined_at.erase(id)
	view.choose(str(member.get("name", "")), GroupView.HIDDEN)

func hide_button_of(id: int) -> Button:
	return hide_buttons.get(id)

func on_chip_input(event: InputEvent, id: int) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		manage_requested.emit(id)
		accept_event()

func on_waiting_input(event: InputEvent, chip: Chip) -> void:
	if not event is InputEventMouseButton or not (event as InputEventMouseButton).pressed:
		return
	var click: InputEventMouseButton = event
	if click.button_index == MOUSE_BUTTON_LEFT:
		view.enable(chip.member_name)
	elif click.button_index == MOUSE_BUTTON_RIGHT:
		open_menu(chip.member_id, click.global_position)
	accept_event()

func words_row_of(id: int) -> Rect2:
	return row_of(id, "words_row")

func row_of(id: int, row_name: StringName) -> Rect2:
	var item: Control = items[id]
	var row: Rect2 = item.call(row_name)
	return Rect2(item.position + row.position, row.size)

func place_words(label: Label, id: int, words: String) -> void:
	label.text = words
	var row: Rect2 = words_row_of(id)
	var wide: float = ceilf(label.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, HudStyle.TINY_SIZE).x) + 7.0
	label.size = Vector2(minf(wide, row.size.x), row.size.y)
	label.position = row.position

func place_notes() -> void:
	var keep: Dictionary[int, bool] = {}
	for id: int in shown:
		var words: String = state.departure_words(id) if state != null else ""
		if words.is_empty():
			continue
		keep[id] = true
		var note: Label = notes.get(id)
		if note == null:
			note = HudStyle.text("", HudStyle.TINY_SIZE, &"warning")
			note.name = "Went%d" % id
			note.mouse_filter = Control.MOUSE_FILTER_IGNORE
			note.clip_text = true
			note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			note.add_theme_stylebox_override("normal", HudStyle.soft_panel(&"surface_dense", 4, 3.0, 0.0))
			add_child(note)
			notes[id] = note
		place_words(note, id, words)
	for id: int in notes.keys():
		if not keep.has(id):
			notes[id].queue_free()
			notes.erase(id)

func bond_words(id: int) -> PackedStringArray:
	var words: PackedStringArray = []
	if state == null or followers == null or not state.members.has(id):
		return words
	var named: String = str(state.members[id].get("name", ""))
	if state.leader_id() == id:
		words.append(LEADS_TEXT)
	var waits: String = followers.waiting_word(named)
	if followers.follows(named):
		words.append(FOLLOWING_TEXT)
	elif waits == FollowersState.FOLLOW:
		words.append(WAITING_TEXT["follow"])
	if followers.protects(named):
		words.append(PROTECTED_TEXT)
	elif waits == FollowersState.PROTECT:
		words.append(WAITING_TEXT["protect"])
	return words

func place_tags() -> void:
	var keep: Dictionary[int, bool] = {}
	for id: int in shown:
		var words: PackedStringArray = bond_words(id)
		if words.is_empty() or notes.has(id):
			continue
		keep[id] = true
		var tag: Label = tags.get(id)
		if tag == null:
			tag = HudStyle.text("", HudStyle.TINY_SIZE, &"title")
			tag.name = "Bond%d" % id
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tag.clip_text = true
			tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			tag.add_theme_stylebox_override("normal", HudStyle.soft_panel(&"surface_dense", 4, 3.0, 0.0))
			add_child(tag)
			tags[id] = tag
		place_words(tag, id, " · ".join(words))
	for id: int in tags.keys():
		if not keep.has(id):
			tags[id].queue_free()
			tags.erase(id)

func tag_of(id: int) -> String:
	return tags[id].text if tags.has(id) else ""

func place_edges() -> void:
	var keep: Dictionary[int, bool] = {}
	for id: int in shown:
		var colour: Color = state.colour_of(id) if state != null else GroupState.NO_COLOUR
		if colour.a <= 0.0:
			continue
		keep[id] = true
		var edge: ColorRect = edges.get(id)
		if edge == null:
			edge = ColorRect.new()
			edge.name = "Colour%d" % id
			edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			edge.z_index = 1
			add_child(edge)
			edges[id] = edge
		var item: Control = items[id]
		var box: Rect2 = colour_rect(item.size, int(item.get("peril")))
		edge.color = colour
		edge.position = item.position + box.position
		edge.size = box.size
	for id: int in edges.keys():
		if not keep.has(id):
			edges[id].queue_free()
			edges.erase(id)

func edge_of(id: int) -> ColorRect:
	return edges.get(id)

func note_of(id: int) -> String:
	return notes[id].text if notes.has(id) else ""

func make_item(tier: StringName, id: int) -> Control:
	var item: Control = CoreCard.new() if tier == GroupView.CORE else SmallLine.new()
	item.set("member_id", id)
	if tier == GroupView.CORE:
		item.set("looks", looks)
	item.gui_input.connect(on_item_input.bind(id))
	add_child(item)
	return item

func item_of(id: int) -> Control:
	return items.get(id)

func tier_of(id: int) -> StringName:
	return tiers.get(id, GroupView.NONE) if shown.has(id) else GroupView.NONE

func on_item_input(event: InputEvent, id: int) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		drag_card(motion)
		return
	var click := event as InputEventMouseButton
	if click == null:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT and click.pressed:
		var was_dragging: bool = dragging
		let_go()
		if not was_dragging:
			open_menu(id, click.global_position)
		accept_event()
	elif click.button_index == MOUSE_BUTTON_LEFT:
		if not click.pressed:
			drop_card(click.global_position)
		elif click.double_click:
			assist_member(id)
		else:
			hold_card(id, click.global_position)
		accept_event()

func hold_card(id: int, point: Vector2) -> void:
	let_go()
	held_id = id
	held_card = items[id]
	held_at = point
	pointer_at = point
	held_corner = position

func drag_card(motion: InputEventMouseMotion) -> void:
	if held_id == 0:
		return
	if not motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		let_go()
		return
	pointer_at = motion.global_position
	dragging = dragging or held_at.distance_to(pointer_at) >= DRAG_START
	follow_pointer()
	accept_event()

func drop_card(point: Vector2) -> void:
	var id: int = held_id
	if id == 0:
		return
	if not dragging:
		let_go()
		pick_member(id)
		return
	pointer_at = point
	var onto: int = card_under_pointer()
	var corner: Vector2 = inside(held_corner + pointer_at - held_at)
	let_go()
	if onto != 0:
		view.reorder(str(state.member_of(id).get("name", "")), str(state.member_of(onto).get("name", "")))
		return
	WindowFrame.keep(self, Rect2(corner, size))
	stand()
	WindowFrame.remember(self)
	block_moved.emit()

func let_go() -> void:
	lift_card(Vector2.ZERO, 0)
	held_id = 0
	held_card = null
	dragging = false
	drop_mark.visible = false
	stand()

func follow_pointer() -> void:
	if held_id != 0 and items.get(held_id) != held_card:
		held_id = 0
		held_card = null
		dragging = false
		drop_mark.visible = false
	if dragging:
		var onto: int = card_under_pointer()
		lift_card(pointer_at - held_at if onto != 0 else Vector2.ZERO, LIFTED)
		drop_mark.visible = onto != 0
		if onto != 0:
			var target: Rect2 = items[onto].get_rect()
			drop_mark.add_theme_stylebox_override("panel", HudStyle.panel(HudStyle.ground(self, &"accent", HudStyle.PICKED_ALPHA), UnitFrame.PAD))
			drop_mark.position = target.position
			drop_mark.size = target.size
	stand()

func card_under_pointer() -> int:
	for id: int in shown:
		if id != held_id and Rect2(held_corner + items[id].position, items[id].size).has_point(pointer_at):
			return id
	return 0

func lift_card(by: Vector2, over: int) -> void:
	if held_id == 0 or not items.has(held_id):
		return
	var parts: Array[Control] = [items[held_id], notes.get(held_id), tags.get(held_id), edges.get(held_id), hide_buttons.get(held_id)]
	var layers: PackedInt32Array = [0, 0, 0, 1, 2]
	for index: int in range(parts.size()):
		if parts[index] != null:
			parts[index].position += by - lifted_by
			parts[index].z_index = layers[index] + over
	lifted_by = by

func stand() -> void:
	if dragging and card_under_pointer() == 0:
		position = inside(held_corner + pointer_at - held_at)
	elif dragging:
		position = held_corner
	elif WindowFrame.kept(self):
		position = inside(WindowFrame.rect_of(self).position)
	else:
		position = home
	if (size.y > 0.0) != filled:
		filled = not filled
		block_moved.emit()

func inside(corner: Vector2) -> Vector2:
	return WindowFrame.inside_block(self, corner, size)

func at_home() -> bool:
	return position.is_equal_approx(home)

func put_back() -> void:
	WindowFrame.forget(self)
	block_moved.emit()

func add_reset() -> void:
	if WindowFrame.kept(self) or view.ordered():
		menu.add_item(RESET_TEXT, MENU_RESET)

func on_follower_input(event: InputEvent, line: FollowerLine) -> void:
	if not event is InputEventMouseButton or not (event as InputEventMouseButton).pressed:
		return
	var id: int = line.member_id
	var click: InputEventMouseButton = event
	if click.button_index == MOUSE_BUTTON_RIGHT:
		open_menu(id, click.global_position)
		accept_event()
	elif click.button_index == MOUSE_BUTTON_LEFT:
		if not click.double_click:
			click_follower(id)
		accept_event()

func click_follower(id: int) -> void:
	if followers == null or not FollowersState.bound(followers.entry(id)):
		return
	pick_member(id)
	set_picked(0 if picked == id else id)

func on_block_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		set_picked(0)
		followers_block.accept_event()

func occupant_of(id: int) -> int:
	var member: Dictionary = (state.member_of(id) if state != null else {})
	if targets == null or member.is_empty():
		return -1
	return int(figure_of(member)["occupant"])

func click_figure(occupant: int) -> bool:
	var id: int = state.whose_figure(targets.chars, occupant) if state != null and targets != null and targets.chars != null else 0
	if id == 0 or followers == null or not FollowersState.bound(followers.entry(id)):
		return false
	set_picked(0 if picked == id else id)
	return true

func party_figures() -> Dictionary:
	var players: Array[int] = []
	var following: Array[int] = []
	var all: Dictionary[int, Dictionary] = figures()
	for id: int in all:
		var occupant: int = int(all[id]["occupant"])
		if occupant < 0:
			continue
		if bool(all[id]["follower"]):
			following.append(occupant)
		elif view.is_group_shown(id):
			players.append(occupant)
	var one: int = int(all[picked]["occupant"]) if picked != 0 and all.has(picked) else -1
	return {"players": players, "followers": following, "picked": one}

func pick_member(id: int) -> bool:
	var occupant: int = occupant_of(id)
	if occupant < 0:
		return false
	targets.show(occupant)
	return true

func assist_member(id: int) -> bool:
	var occupant: int = occupant_of(id)
	if occupant < 0:
		return false
	targets.show(occupant)
	var word: String = targets.chars.target_for(occupant)
	if word.is_empty():
		return false
	assist_requested.emit(word)
	return true

func player_frame_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not (event as InputEventMouseButton).pressed:
		return
	var btn: InputEventMouseButton = event
	if btn.button_index == MOUSE_BUTTON_RIGHT:
		open_menu(0, btn.global_position)
	elif btn.button_index == MOUSE_BUTTON_LEFT and targets != null:
		targets.select_self()

func fought(occupant: int) -> bool:
	if occupant < 0 or targets == null or targets.chars == null:
		return false
	return RoomChars.fights_you(targets.chars.occupants.get(occupant, {})) or targets.opponent_id() == occupant

func member_offers(id: int) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if state == null or followers == null or not state.members.has(id):
		return none
	var member: Dictionary = state.members[id]
	if GroupState.is_npc(member) or GroupState.is_you(member):
		return none
	return followers.bond_offers(str(member.get("name", "")), true, fought(occupant_of(id)))

func menu_entries(id: int) -> Array[Dictionary]:
	var entries: Array[Dictionary] = member_offers(id)
	if state != null:
		entries.append_array(state.group_offers(id))
	return entries

func own_id() -> int:
	if state != null:
		for id: int in state.members:
			if GroupState.is_you(state.members[id]):
				return id
	return 0

func figure_offers(occupant: int) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if followers == null or targets == null or targets.chars == null or not targets.chars.occupants.has(occupant):
		return none
	var mob: Dictionary = targets.chars.occupants[occupant]
	var named: String = str(mob.get("name", ""))
	if not RoomChars.is_player(mob):
		return creature_offers(occupant, named)
	var member: bool = state != null and state.member_called(RoomChars.bare_name(mob)) != 0
	return followers.bond_offers(named, member, fought(occupant))

func creature_offers(occupant: int, named: String) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	var word: String = targets.chars.exact_for(occupant)
	var own: bool = targets.chars.is_own_mount(occupant) or (state != null and state.own_figures(targets.chars).has(occupant))
	if word.is_empty() or own:
		return none
	return followers.creature_offers(named, word, fought(occupant))

func do_offer(offer: Dictionary) -> bool:
	if offer.is_empty() or not send.is_valid():
		return false
	if str(offer.get("by", "")) == "group":
		return group_offer(offer)
	if followers == null:
		return false
	if followers.waiting(str(offer["kind"]), str(offer["name"])):
		return false
	var press: CommandPress = CommandPress.during(send.bind(str(offer["command"])), "group")
	if not press.went:
		return false
	followers.asked(str(offer["kind"]), str(offer["name"]), press)
	return true

func group_offer(offer: Dictionary) -> bool:
	var current: Dictionary = state.fresh_offer(offer)
	if current.is_empty():
		drop_group_asks()
		return false
	if state.group_waiting(str(current["kind"]), str(current["name"])):
		return false
	if bool(current.get("confirm", false)):
		confirming = current
		WindowPlace.popup(confirm)
		return true
	return send_group(current)

func on_confirmed() -> void:
	var offer: Dictionary = confirming
	confirming = {}
	if not offer.is_empty():
		send_group(offer)

func on_stands_changed() -> void:
	if not confirming.is_empty():
		confirming = {}
		confirm.hide()

func on_confirm_canceled() -> void:
	confirming = {}

func drop_group_asks() -> void:
	confirming = {}
	confirm.hide()
	menu.hide()

func send_group(offer: Dictionary) -> bool:
	var current: Dictionary = state.fresh_offer(offer)
	if current.is_empty():
		drop_group_asks()
		return false
	if state.group_waiting(str(current["kind"]), str(current["name"])):
		return false
	var press: CommandPress = CommandPress.during(send.bind(str(current["command"])), "group")
	if not press.went:
		return false
	state.group_asked(str(current["kind"]), str(current["name"]), press)
	return true

func add_offers() -> void:
	if not menu_offers.is_empty():
		menu.add_separator()
	for index: int in range(menu_offers.size()):
		menu.add_item(str(menu_offers[index]["label"]), MENU_BOND + index)
		menu.set_item_disabled(menu.get_item_index(MENU_BOND + index), bool(menu_offers[index]["waiting"]))

func open_menu(id: int, at: Vector2) -> bool:
	menu.clear()
	menu_for = id
	menu_names = []
	menu_offers = menu_entries(id)
	if id != 0:
		var member: Dictionary = (state.member_of(id) if state != null else {})
		if member.is_empty():
			return false
		var player: bool = not GroupState.is_npc(member)
		if not player and menu_offers.is_empty():
			return false
		menu.add_separator(name_of(member))
		if player:
			menu.add_item("Group…", MENU_WINDOW)
			var current: StringName = view.choice_of(str(member.get("name", "")))
			for index: int in range(GroupView.CHOICES.size()):
				var choice: StringName = GroupView.CHOICES[index]
				menu.add_radio_check_item(CHOICE_WORDS[choice], MENU_SHOWN + index)
				menu.set_item_checked(menu.get_item_index(MENU_SHOWN + index), choice == current)
			add_reset()
		add_offers()
	else:
		menu.add_item("Group…", MENU_WINDOW)
		add_reset()
		var list: Array[Dictionary] = view.players()
		if not list.is_empty():
			menu.add_separator("Shown")
		for member: Dictionary in list:
			var index: int = menu_names.size()
			menu_names.append(name_of(member))
			menu.add_check_item(name_of(member), MENU_TOGGLE + index)
			menu.set_item_checked(menu.get_item_index(MENU_TOGGLE + index), view.is_group_shown(int(member["id"])))
		menu_offers = menu_entries(own_id()) if own_id() != 0 else menu_offers
		add_offers()
	WindowPlace.menu_at(menu, at)
	return true

func on_menu(id: int) -> void:
	if id >= MENU_BOND:
		if id - MENU_BOND < menu_offers.size():
			do_offer(menu_offers[id - MENU_BOND])
		return
	if id >= MENU_TOGGLE:
		var index: int = id - MENU_TOGGLE
		if index < menu_names.size():
			var who: String = menu_names[index]
			var choice: StringName = view.choice_of(who)
			var showing: bool = choice != GroupView.HIDDEN and not (view.asking() and not view.stored(who))
			view.choose(who, GroupView.HIDDEN if showing else GroupView.AUTO)
		return
	if id == MENU_WINDOW:
		manage_requested.emit(menu_for)
		return
	if id == MENU_RESET:
		view.reset_order()
		put_back()
		return
	var member: Dictionary = state.member_of(menu_for) if state != null and menu_for != 0 else {}
	if not member.is_empty() and id - MENU_SHOWN < GroupView.CHOICES.size():
		view.choose(str(member.get("name", "")), GroupView.CHOICES[id - MENU_SHOWN])
