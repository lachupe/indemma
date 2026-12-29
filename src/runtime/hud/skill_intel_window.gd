class_name SkillIntelWindow
extends PanelContainer

signal closed
signal command_requested(command: String)
signal tell_requested(named: String)
signal open_disc_requested(title: String, disc_text: String)
signal whois_requested
signal tab_pressed(tab: String)

const TAB_GROUPS: Array[String] = ["who where whois", "quests achievements", "track locate scout custom"]
const LOCATE_HINT: String = "Cast Locate life with or without a name, Locate object with one"
const TABS: PackedStringArray = ["who", "where", "whois", "quests", "achievements", "track", "locate", "scout", "custom"]
const TAB_LABELS: Dictionary = {
	"track": "Track",
	"locate": "Locate",
	"who": "Who",
	"where": "Where",
	"whois": "Whois",
	"quests": "Quests",
	"achievements": "Achievements",
	"scout": "Scout",
	"custom": "Custom",
}
const TITLES: Dictionary[String, String] = {
	"who": "Players online",
	"where": "Players around you",
	"whois": "About a player",
	"quests": "Your quests",
	"achievements": "Your achievements",
	"track": "Tracks here",
	"locate": "Locate by magic",
	"scout": "Scout a direction",
	"custom": "Lines you watch for",
}
const TEXT_PAGES: Dictionary[String, Dictionary] = {
	"whois": {"button": "Whois…", "tip": "Ask MUME about a player", "empty": "Press Whois… and pick a name"},
	"quests": {"button": "Refresh", "tip": "Ask MUME for your quests", "empty": "Press Refresh to read your quest log", "command": "quests"},
	"achievements": {"button": "Refresh", "tip": "Ask MUME for your achievements", "empty": "Press Refresh to read what you have achieved", "command": "achievements"},
}
const BODY_HEIGHT: float = 170.0
const TALL_BODY_HEIGHT: float = 420.0
const TALL_TABS: PackedStringArray = ["who", "where", "whois", "quests", "achievements"]
const PREFERRED_WIDTH: float = 600.0

var title := HudStyle.label("", HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var reset_pos_button := Button.new()
var head_row: HBoxContainer = null
var tabs_row := HFlowContainer.new()
var body_holder := VBoxContainer.new()

var track_page := VBoxContainer.new()
var track_rows_box := VBoxContainer.new()
var track_empty := HudStyle.text("No tracks read here yet — click Track room", HudStyle.SMALL_SIZE, &"text_dim")
var track_room_button := Button.new()
var pursue_button := Button.new()

var locate_page := VBoxContainer.new()
var locate_rows_box := VBoxContainer.new()
var locate_empty := HudStyle.text(LOCATE_HINT, HudStyle.SMALL_SIZE, &"text_dim")
var locate_name := LineEdit.new()
var locate_object_button := Button.new()
var locate_life_button := Button.new()
var open_disc_button := Button.new()
var copy_locate_button := Button.new()

var scout_page := VBoxContainer.new()
var scout_view := RichTextLabel.new()
var scout_buttons: Dictionary[String, Button] = {}

var people_pages: Dictionary[String, PeoplePage] = {
	PlayerList.WHO: PeoplePage.new(PlayerList.WHO, "Who", "List the players online"),
	PlayerList.WHERE: PeoplePage.new(PlayerList.WHERE, "Where", "List the players in your zone or group"),
}

var text_pages: Dictionary[String, VBoxContainer] = {}
var text_views: Dictionary[String, RichTextLabel] = {}
var ask_buttons: Dictionary[String, Button] = {}

var custom_page := VBoxContainer.new()
var custom_input := LineEdit.new()
var custom_clear_button := Button.new()
var custom_view := RichTextLabel.new()

var tab_buttons: Dictionary = {}
var state: SkillIntelState = null
var track_state: TrackState = null
var active_tab: String = "track"
var wanted: bool = false
var covered: bool = false
var _whois_beside: String = ""

func _init() -> void:
	name = "SkillIntelWindow"
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	set_meta(WindowFrame.ABOVE_BARS, true)
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	WindowPlace.fit(self, &"list", true)
	HudStyle.on_theme(self, repaint)

	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(frame)

	HudStyle.window_button(reset_pos_button, "↺")
	reset_pos_button.tooltip_text = "Put the window back in its own place and size"
	reset_pos_button.custom_minimum_size.x = HudStyle.HIT
	reset_pos_button.visible = false
	reset_pos_button.pressed.connect(reset_position)

	close_button.name = "Close"
	close_button.tooltip_text = "Close window"
	head_row = HudStyle.window_head(title, close, [reset_pos_button], close_button)
	head_row.tooltip_text = "Drag to move · double-click to reset position"
	frame.add_child(head_row)

	tabs_row.name = "SkillTabs"
	tabs_row.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	tabs_row.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	frame.add_child(tabs_row)
	for group: String in TAB_GROUPS:
		for tab: String in group.split(" "):
			var btn := Button.new()
			HudStyle.window_button(btn, str(TAB_LABELS.get(tab, tab.capitalize())))
			btn.name = "Tab_" + tab.capitalize()
			btn.toggle_mode = true
			btn.pressed.connect(press_tab.bind(tab))
			tabs_row.add_child(btn)
			tab_buttons[tab] = btn

	body_holder.name = "TabBody"
	body_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	HudStyle.shrinkable(body_holder, BODY_HEIGHT)
	frame.add_child(body_holder)

	_build_track_page()
	_build_locate_page()
	_build_people_pages()
	_build_scout_page()
	_build_text_pages()
	_build_custom_page()

	repaint()
	show_tab("track")

func _build_track_page() -> void:
	track_page.name = "TrackPage"
	track_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	track_page.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	body_holder.add_child(track_page)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(220.0, 96.0)
	track_page.add_child(scroll)

	track_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track_rows_box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	scroll.add_child(track_rows_box)

	track_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	track_rows_box.add_child(track_empty)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	track_page.add_child(actions)

	HudStyle.window_button(track_room_button, "Track room", &"primary")
	track_room_button.tooltip_text = "Inspect all tracks in this room"
	track_room_button.pressed.connect(func() -> void: command_requested.emit("track"))
	actions.add_child(track_room_button)

	HudStyle.window_button(pursue_button, "Pursue")
	pursue_button.disabled = true
	pursue_button.tooltip_text = "Pick a target track first to begin hunting"
	pursue_button.pressed.connect(func() -> void: command_requested.emit("pursue"))
	actions.add_child(pursue_button)

func _build_locate_page() -> void:
	locate_page.name = "LocatePage"
	locate_page.visible = false
	locate_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	locate_page.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	body_holder.add_child(locate_page)

	locate_name.placeholder_text = "Player or object name…"
	locate_name.text_changed.connect(func(_value: String) -> void: _sync_locate())
	locate_page.add_child(locate_name)

	var tools := HFlowContainer.new()
	tools.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	tools.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	locate_page.add_child(tools)

	HudStyle.window_button(locate_life_button, "Locate life", &"primary")
	locate_life_button.tooltip_text = "Cast locate life, optionally with a name"
	locate_life_button.pressed.connect(_locate.bind(true))
	tools.add_child(locate_life_button)

	HudStyle.window_button(locate_object_button, "Locate object")
	locate_object_button.tooltip_text = "Cast locate on the named object"
	locate_object_button.disabled = true
	locate_object_button.pressed.connect(_locate.bind(false))
	tools.add_child(locate_object_button)

	HudStyle.window_button(open_disc_button, "Open the map")
	open_disc_button.disabled = true
	open_disc_button.visible = false
	open_disc_button.tooltip_text = "Locate object gives a map"
	open_disc_button.pressed.connect(func() -> void:
		if state != null and not state.locate_disc.is_empty():
			open_disc_requested.emit("Locate Vision", state.locate_disc))
	tools.add_child(open_disc_button)

	HudStyle.window_button(copy_locate_button, "Copy all")
	copy_locate_button.disabled = true
	copy_locate_button.visible = false
	copy_locate_button.tooltip_text = "No locate results yet"
	copy_locate_button.pressed.connect(_copy_locate_all)
	tools.add_child(copy_locate_button)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(220.0, 96.0)
	locate_page.add_child(scroll)

	locate_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	locate_rows_box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	scroll.add_child(locate_rows_box)

	locate_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	locate_rows_box.add_child(locate_empty)

func _sync_locate() -> void:
	var asking: bool = state != null and state.asking("locate")
	HudStyle.pending(locate_life_button, asking)
	HudStyle.pending(locate_object_button, asking)
	if not asking:
		locate_object_button.disabled = locate_name.text.strip_edges().is_empty()
	locate_empty.text = PeoplePage.ASKING if asking else LOCATE_HINT

func _locate(life: bool) -> void:
	var target: String = locate_name.text.strip_edges()
	if not life and target.is_empty():
		return
	var cast: String = "cast 'locate life'" if life else "cast 'locate'"
	command_requested.emit(cast if target.is_empty() else cast + " " + target)

func _build_people_pages() -> void:
	for source: String in people_pages:
		var page: PeoplePage = people_pages[source]
		page.command_requested.connect(_emit_cmd)
		page.tell_requested.connect(func(named: String) -> void: tell_requested.emit(named))
		body_holder.add_child(page)

func _build_scout_page() -> void:
	scout_page.name = "ScoutPage"
	scout_page.visible = false
	scout_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scout_page.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	body_holder.add_child(scout_page)

	var tools := HFlowContainer.new()
	tools.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	tools.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	scout_page.add_child(tools)

	for dir: String in SkillIntelState.DIRECTIONS:
		var btn := Button.new()
		HudStyle.window_button(btn, dir.capitalize())
		btn.tooltip_text = "Scout " + dir
		btn.pressed.connect(_emit_cmd.bind("scout " + dir))
		scout_buttons[dir] = btn
		tools.add_child(btn)

	_setup_rich_view(scout_view, "ScoutOutput")
	scout_page.add_child(scout_view)

func _build_text_pages() -> void:
	for tab: String in TEXT_PAGES:
		var spec := TEXT_PAGES[tab]
		var page := VBoxContainer.new()
		page.name = tab.capitalize() + "Page"
		page.visible = false
		page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("separation", HudStyle.GAP_ROW)
		body_holder.add_child(page)
		var tools := HBoxContainer.new()
		tools.add_theme_constant_override("separation", HudStyle.GAP_ROW)
		page.add_child(tools)
		var ask := Button.new()
		HudStyle.window_button(ask, str(spec["button"]), &"primary")
		ask.name = "Ask"
		ask.tooltip_text = str(spec["tip"])
		if spec.has("command"):
			ask.pressed.connect(_emit_cmd.bind(str(spec["command"])))
		else:
			ask.pressed.connect(whois_requested.emit)
		tools.add_child(ask)
		ask_buttons[tab] = ask
		var view := RichTextLabel.new()
		_setup_rich_view(view, tab.capitalize() + "Output")
		page.add_child(view)
		text_pages[tab] = page
		text_views[tab] = view
		view.text = str(spec["empty"])

func _build_custom_page() -> void:
	custom_page.name = "CustomPage"
	custom_page.visible = false
	custom_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_page.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	body_holder.add_child(custom_page)

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	custom_page.add_child(tools)

	custom_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_input.placeholder_text = "Match text…"
	custom_input.text_changed.connect(func(pattern: String) -> void:
		if state != null:
			state.set_custom_pattern(pattern))
	tools.add_child(custom_input)

	HudStyle.window_button(custom_clear_button, "Clear")
	custom_clear_button.tooltip_text = "Clear captured custom lines"
	custom_clear_button.pressed.connect(func() -> void:
		if state != null:
			state.custom_feed.clear()
			_rebuild_custom())
	tools.add_child(custom_clear_button)

	_setup_rich_view(custom_view, "CustomOutput")
	custom_page.add_child(custom_view)

func _setup_rich_view(view: RichTextLabel, node_name: String) -> void:
	view.name = node_name
	view.bbcode_enabled = true
	view.selection_enabled = true
	view.scroll_active = true
	view.fit_content = false
	view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.custom_minimum_size = Vector2(220.0, 96.0)
	view.add_theme_font_size_override("normal_font_size", HudStyle.SMALL_SIZE)
	view.add_theme_font_override("normal_font", ShippedFonts.BOOK)

func bind(source: SkillIntelState) -> void:
	state = source
	if state == null:
		return
	state.track_room_updated.connect(func(_tracks: Array[Dictionary], _raw: PackedStringArray) -> void:
		_rebuild_tracks())
	state.hunting_changed.connect(func(_active: bool, _info: Dictionary) -> void:
		_sync_pursue())
	state.locate_updated.connect(func(_rows: Array[Dictionary], _disc: String) -> void:
		_rebuild_locate())
	state.scout_updated.connect(func(_dir: String, _lines: PackedStringArray) -> void:
		_rebuild_scout())
	state.people_read.connect(func(list: PlayerList, source: String) -> void:
		people_pages[source].show_people(list))
	state.whois_read.connect(func(_lines: PackedStringArray) -> void: _whois_arrived())
	state.whois_card_read.connect(func(_card: WhoisCard) -> void: _whois_arrived())
	state.quests_read.connect(func(_lines: PackedStringArray) -> void:
		_rebuild_text("quests"))
	state.achievements_read.connect(func(_lines: PackedStringArray) -> void:
		_rebuild_text("achievements"))
	state.custom_line_added.connect(func(_entry: Dictionary) -> void:
		_rebuild_custom())
	state.cleared.connect(refresh_all)
	state.asking_changed.connect(_sync_asking)
	refresh_all()

func bind_track(source: TrackState) -> void:
	if track_state != null and track_state.changed.is_connected(_refresh_track):
		track_state.changed.disconnect(_refresh_track)
	track_state = source
	if track_state != null:
		track_state.changed.connect(_refresh_track)
	_refresh_track()

func _refresh_track() -> void:
	_rebuild_tracks()
	_sync_pursue()

func open(tab: String = "") -> void:
	var beside_list: bool = state != null and state.asking_whois() and people_pages.has(active_tab)
	if tab in TABS and not beside_list:
		show_tab(tab)
	wanted = true
	visible = not covered
	refresh_all()

func close() -> void:
	wanted = false
	visible = false
	_whois_beside = ""
	_show_whois()
	closed.emit()

func press_tab(tab: String) -> void:
	show_tab(tab)
	tab_pressed.emit(tab)

func answered(tab: String) -> bool:
	if state == null:
		return true
	if people_pages.has(tab):
		return state.people.has(tab)
	return not text_pages.has(tab) or tab == "whois" or not _lines_of(tab).is_empty()

func _sync_asking() -> void:
	if state == null:
		return
	for source: String in people_pages:
		people_pages[source].set_asking(state.asking(source))
	for tab: String in ask_buttons:
		HudStyle.pending(ask_buttons[tab], state.asking(tab))
		if _lines_of(tab).is_empty():
			_rebuild_text(tab)
	HudStyle.pending(track_room_button, state.asking("track"))
	for direction: String in scout_buttons:
		HudStyle.pending(scout_buttons[direction], state.asking("scout"))
	_sync_locate()
	_rebuild_scout()

static func group_of(tab: String) -> PackedStringArray:
	for group: String in TAB_GROUPS:
		var tabs: PackedStringArray = group.split(" ")
		if tab in tabs:
			return tabs
	return PackedStringArray()

func show_tab(tab: String) -> void:
	if not tab in TABS:
		return
	active_tab = tab
	title.text = TITLES[tab]
	for key: String in TABS:
		var btn: Button = tab_buttons.get(key)
		if btn != null:
			btn.set_pressed_no_signal(key == tab)
			btn.visible = key in group_of(tab)
	track_page.visible = tab == "track"
	locate_page.visible = tab == "locate"
	for source: String in people_pages:
		people_pages[source].visible = tab == source
	scout_page.visible = tab == "scout"
	for key: String in text_pages:
		text_pages[key].visible = tab == key
	custom_page.visible = tab == "custom"
	HudStyle.shrinkable(body_holder, TALL_BODY_HEIGHT if tab in TALL_TABS else BODY_HEIGHT)
	if tab != _whois_beside:
		_whois_beside = ""
		_show_whois()

func refresh_all() -> void:
	_rebuild_tracks()
	_sync_pursue()
	_rebuild_locate()
	_rebuild_people()
	_rebuild_scout()
	_rebuild_text("quests")
	_rebuild_text("achievements")
	_rebuild_custom()
	_sync_asking()

static func default_rect(corner: Rect2, min_left: float, top_limit: float, margin: float, other: Rect2 = Rect2()) -> Rect2:
	if other.has_area() and other.intersects(corner):
		var right_edge: float = other.position.x - margin
		var left_room: float = right_edge - min_left
		if left_room >= minf(corner.size.x, WindowPlace.CORNER_LEAST.x):
			var width: float = minf(corner.size.x, left_room)
			return Rect2(Vector2(right_edge - width, corner.end.y - corner.size.y).round(), Vector2(width, corner.size.y).round())
		var above_bottom: float = other.position.y - margin
		var above_room: float = maxf(above_bottom - top_limit, 0.0)
		if above_room >= WindowPlace.CORNER_LEAST.y:
			var height: float = minf(corner.size.y, above_room)
			return Rect2(Vector2(corner.position.x, above_bottom - height).round(), Vector2(corner.size.x, height).round())
		var right_start: float = other.end.x + margin
		var right_room: float = corner.end.x - right_start
		if right_room >= minf(corner.size.x, WindowPlace.CORNER_LEAST.x):
			var right_w: float = minf(corner.size.x, right_room)
			return Rect2(Vector2(corner.end.x - right_w, corner.end.y - corner.size.y).round(), Vector2(right_w, corner.size.y).round())
		var safe_left: float = maxf(min_left, 0.0)
		var safe_w: float = minf(corner.size.x, maxf(corner.end.x - safe_left, 0.0))
		var safe_x: float = maxf(corner.end.x - safe_w, safe_left)
		return Rect2(Vector2(safe_x, corner.end.y - corner.size.y).round(), Vector2(safe_w, corner.size.y).round())
	return Rect2(corner.position.round(), corner.size.round())

func set_covered(on: bool) -> void:
	if covered == on:
		return
	covered = on
	visible = wanted and not covered

func is_open() -> bool:
	return wanted

func place_at_default(target: Rect2) -> void:
	var room: Vector2 = WindowFrame.rect_of(self).size if WindowFrame.kept(self) else target.size
	WindowPlace.apply_class(self, room)
	var fit_size: Vector2 = WindowPlace.fit_content(self, room.y)
	var tall: float = clampf(fit_size.y, minf(WindowPlace.CORNER_LEAST.y, target.size.y), target.size.y)
	var minimum: Vector2 = get_combined_minimum_size()
	size = Vector2(maxf(target.size.x, minimum.x), maxf(tall, minimum.y)).round()
	position = Vector2(maxf(target.end.x - size.x, 0.0), target.end.y - size.y).round()
	WindowFrame.settle(self, func() -> void:
		var board: Hud = WindowPlace.hud_of(self)
		if board != null:
			board.queue_layout())
	reset_pos_button.visible = WindowFrame.kept(self)

func reset_position() -> void:
	WindowFrame.forget(self)

func _rebuild_tracks() -> void:
	for child: Node in track_rows_box.get_children():
		if child == track_empty:
			continue
		track_rows_box.remove_child(child)
		child.queue_free()
	if track_state != null and (track_state.received_any or (not track_state.current_room.is_empty() and track_state.room_tracks_room == track_state.current_room)):
		var here_tracks: Array[Dictionary] = track_state.room_tracks if track_state.room_tracks_room == track_state.current_room else ([] as Array[Dictionary])
		track_empty.visible = here_tracks.is_empty()
		for row: Dictionary in here_tracks:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", HudStyle.GAP_ROW)
			var who: String = str(row.get("who", ""))
			var dir: String = str(row.get("dir", ""))
			var is_from: bool = bool(row.get("from", false))
			var bloody: bool = bool(row.get("bloody", false))
			var qual: String = str(row.get("quality", ""))
			var age: String = str(row.get("age", ""))
			var count: int = int(row.get("count", 0))
			var parts: PackedStringArray = []
			if bloody:
				parts.append("[bloody]")
			if count > 0:
				parts.append("%d×" % count)
			parts.append(who + (" (enemy)" if bool(row.get("enemy", false)) else ""))
			if not qual.is_empty():
				parts.append(qual)
			if not dir.is_empty():
				parts.append(("← %s" if is_from else "→ %s") % dir)
			if not age.is_empty():
				parts.append("(%s)" % age)
			var lbl := HudStyle.text(" ".join(parts), HudStyle.SMALL_SIZE, &"danger" if bloody else &"title")
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			HudStyle.cut_with_dots(lbl)
			line.add_child(lbl)
			var kw: String = _track_keyword_for(who)
			var btn := Button.new()
			HudStyle.window_button(btn, "Track")
			btn.disabled = kw.is_empty()
			btn.tooltip_text = "No trackable keyword" if kw.is_empty() else "Track " + kw
			btn.pressed.connect(_track_keyword.bind(kw))
			line.add_child(btn)
			track_rows_box.add_child(line)
		return
	var rows: Array[Dictionary] = state.room_tracks if state != null else []
	track_empty.visible = rows.is_empty()
	for row: Dictionary in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", HudStyle.GAP_ROW)
		var summary_parts: PackedStringArray = []
		if bool(row.get("smell", false)):
			summary_parts.append("[smell]")
		summary_parts.append("%s → %s" % [str(row.get("target", "")), str(row.get("direction", ""))])
		var fresh: String = str(row.get("freshness", ""))
		if not fresh.is_empty():
			summary_parts.append("(%s)" % fresh)
		var lbl := HudStyle.text(" ".join(summary_parts), HudStyle.SMALL_SIZE, &"title")
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		HudStyle.cut_with_dots(lbl)
		line.add_child(lbl)
		var kw: String = str(row.get("keyword", ""))
		var btn := Button.new()
		HudStyle.window_button(btn, "Track")
		btn.disabled = kw.is_empty()
		btn.tooltip_text = "No trackable keyword" if kw.is_empty() else "Track " + kw
		btn.pressed.connect(_track_keyword.bind(kw))
		line.add_child(btn)
		track_rows_box.add_child(line)

static func _track_keyword_for(who: String) -> String:
	var cleaned: String = who.strip_edges().trim_prefix("*").trim_suffix("*").strip_edges()
	if cleaned.is_empty():
		return ""
	var parts: PackedStringArray = cleaned.split(" ", false)
	return SubjectVerbs.track_target(parts[-1]) if not parts.is_empty() else ""

func _sync_pursue() -> void:
	var active: bool = track_state.tracking if track_state != null and track_state.received_any else (state != null and bool(state.hunting.get("active", false)))
	pursue_button.disabled = not active
	pursue_button.tooltip_text = "Follow active trail toward target" if active else "Pick a target track first to begin hunting"

func _rebuild_locate() -> void:
	for child: Node in locate_rows_box.get_children():
		if child == locate_empty:
			continue
		locate_rows_box.remove_child(child)
		child.queue_free()
	var rows: Array[Dictionary] = state.locate_rows if state != null else []
	var has_disc: bool = state != null and not state.locate_disc.is_empty()
	open_disc_button.disabled = not has_disc
	open_disc_button.visible = has_disc
	open_disc_button.tooltip_text = "Show the map the last Locate object gave" if has_disc else "Locate object gives a map"
	copy_locate_button.disabled = rows.is_empty() and not has_disc
	copy_locate_button.visible = not copy_locate_button.disabled
	copy_locate_button.tooltip_text = "Copy all locate rows to clipboard" if not copy_locate_button.disabled else "No locate results yet"
	locate_empty.visible = rows.is_empty() and not has_disc
	for row: Dictionary in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", HudStyle.GAP_ROW)
		var name_text: String = str(row.get("name", ""))
		var loc_text: String = str(row.get("location", ""))
		var kw: String = str(row.get("keyword", ""))
		var lbl := HudStyle.text("%s — %s" % [name_text, loc_text], HudStyle.SMALL_SIZE, &"title")
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		HudStyle.cut_with_dots(lbl)
		line.add_child(lbl)
		for spec: Array in [
			["Scry", "cast 'scry' " + kw, "Scry " + kw],
			["Watch", "watch " + kw, "Watch " + kw],
			["Path", "#path " + loc_text, "Highlight path hint for " + loc_text],
		]:
			var act := Button.new()
			HudStyle.window_button(act, str(spec[0]))
			act.tooltip_text = str(spec[2])
			var cmd: String = str(spec[1])
			act.pressed.connect(_emit_cmd.bind(cmd))
			line.add_child(act)
		var copy_row := Button.new()
		HudStyle.window_button(copy_row, "Copy")
		copy_row.tooltip_text = "Copy locate line"
		var raw_line: String = str(row.get("raw", ""))
		copy_row.pressed.connect(_copy_text.bind(raw_line))
		line.add_child(copy_row)
		locate_rows_box.add_child(line)

func _emit_cmd(cmd: String) -> void:
	command_requested.emit(cmd)

func _track_keyword(kw: String) -> void:
	command_requested.emit("track " + kw)
	close()

func _copy_text(words: String) -> void:
	if ConsolePanel.has_clipboard():
		DisplayServer.clipboard_set(words)

func _rebuild_people() -> void:
	if state == null:
		return
	for source: String in people_pages:
		people_pages[source].show_people(state.people.get(source))
	_show_whois()

func _whois_arrived() -> void:
	if wanted and people_pages.has(active_tab):
		_whois_beside = active_tab
	_show_whois()

func _show_whois() -> void:
	if state == null:
		return
	for source: String in people_pages:
		var here: bool = source == _whois_beside
		people_pages[source].show_whois(state.whois_lines if here else PackedStringArray(), state.whois_card if here else null)
	_rebuild_text("whois")
	if state.whois_card != null:
		text_views["whois"].text = PeoplePage.whois_text(state.whois_lines, state.whois_card, text_views["whois"])

func _lines_of(tab: String) -> PackedStringArray:
	if state == null:
		return PackedStringArray()
	match tab:
		"whois":
			return state.whois_lines
		"quests":
			return state.quests_lines
		_:
			return state.achievements_lines

func _rebuild_text(tab: String) -> void:
	var lines: PackedStringArray = _lines_of(tab)
	var none: String = PeoplePage.ASKING if state != null and state.asking(tab) else str(TEXT_PAGES[tab]["empty"])
	text_views[tab].text = none if lines.is_empty() else AnsiText.escape("\n".join(lines))

func _rebuild_scout() -> void:
	if state != null and not state.scouting().is_empty():
		scout_view.text = "Scouting %s…" % state.scouting()
		return
	if state == null or state.scout_lines.is_empty():
		scout_view.text = "Choose a direction"
		return
	var header: String = "Scout"
	if not state.scout_direction.is_empty():
		header += " (%s)" % state.scout_direction
	scout_view.text = "[b]%s[/b]\n%s" % [header, AnsiText.escape("\n".join(state.scout_lines))]

func _rebuild_custom() -> void:
	if state == null:
		return
	if state.custom_feed.entries.is_empty():
		custom_view.text = "Enter a substring filter to collect matching incoming lines"
		return
	var lines := PackedStringArray()
	for item: Dictionary in state.custom_feed.entries:
		lines.append(str(item.get("bbcode", "")))
	custom_view.text = "\n".join(lines)
	custom_view.scroll_following = true

func _copy_locate_all() -> void:
	if state == null or not ConsolePanel.has_clipboard():
		return
	var lines := PackedStringArray()
	for row: Dictionary in state.locate_rows:
		lines.append(str(row.get("raw", "")))
	if not state.locate_disc.is_empty():
		lines.append(state.locate_disc)
	if not lines.is_empty():
		DisplayServer.clipboard_set("\n".join(lines))

func repaint() -> void:
	HudStyle.tint(title, &"title")
	HudStyle.tint(track_empty, &"text_dim")
	HudStyle.tint(locate_empty, &"text_dim")
	for source: String in people_pages:
		people_pages[source].repaint()
	scout_view.add_theme_color_override("default_color", HudStyle.ink(scout_view, &"text"))
	custom_view.add_theme_color_override("default_color", HudStyle.ink(custom_view, &"text"))
	for key: String in text_views:
		text_views[key].add_theme_color_override("default_color", HudStyle.ink(text_views[key], &"text"))
	_show_whois()
