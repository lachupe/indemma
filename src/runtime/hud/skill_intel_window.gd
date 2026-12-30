class_name SkillIntelWindow
extends PanelContainer

signal closed
signal command_requested(command: String)
signal tell_requested(named: String)
signal open_disc_requested(title: String, disc_text: String)
signal tab_pressed(tab: String)
signal refresh_requested(tab: String)
signal whois_lookup_requested(named: String)
signal whois_refresh_requested(named: String)

const TAB_GROUPS: Array[String] = ["who where whois", "quests achievements", "track locate scout custom"]
const TABS: PackedStringArray = ["who", "where", "whois", "quests", "achievements", "track", "locate", "scout", "custom"]
const TAB_LABELS: Dictionary[String, String] = {
	"who": "Who",
	"where": "Where",
	"whois": "Whois",
	"quests": "Quests",
	"achievements": "Achievements",
	"track": "Track",
	"locate": "Locate",
	"scout": "Scout",
	"custom": "Custom",
}
const MODULE_SPECS: Dictionary[String, Dictionary] = {
	"people": {"title": "People", "class": &"workspace", "preferred": Vector2(1160.0, 640.0)},
	"journal": {"title": "Journal", "class": &"list", "preferred": Vector2(880.0, 560.0)},
	"field": {"title": "Field", "class": &"list", "preferred": Vector2(880.0, 520.0)},
}
const REFRESH_TIPS: Dictionary[String, String] = {
	"who": "Refresh online players",
	"where": "Refresh nearby players",
	"whois": "Refresh player details",
	"quests": "Refresh quests",
	"achievements": "Refresh achievements",
	"track": "Rebuild local tracks view",
	"locate": "Rebuild local locate view",
	"scout": "Rebuild local scout view",
	"custom": "Rebuild local custom feed",
}

var shell := WindowShell.new()
var people_page := PeoplePage.new()
var journal_page := JournalPage.new()
var field_page := FieldPage.new()

var title: Label:
	get:
		return shell.title_label
var close_button: Button:
	get:
		return shell.close_button
var reset_pos_button: Button:
	get:
		return shell.reset_position_button
var refresh_button: Button:
	get:
		return shell.refresh_button

# Field convenience accessors for callers and smoke tests
var track_room_button: Button:
	get:
		return field_page.track_room_button
var pursue_button: Button:
	get:
		return field_page.pursue_button
var locate_name: LineEdit:
	get:
		return field_page.locate_name
var locate_life_button: Button:
	get:
		return field_page.locate_life_button
var locate_object_button: Button:
	get:
		return field_page.locate_object_button
var open_disc_button: Button:
	get:
		return field_page.open_disc_button
var scout_buttons: Dictionary[String, Button]:
	get:
		return field_page.scout_buttons
var scout_view: RichTextLabel:
	get:
		return field_page.scout_view
var custom_input: LineEdit:
	get:
		return field_page.custom_input
var custom_view: RichTextLabel:
	get:
		return field_page.custom_view

var state: SkillIntelState = null
var track_state: TrackState = null
var active_tab: String = "track"
var active_module: String = ""
var wanted: bool = false
var covered: bool = false

var _prior_focus: WeakRef = null
var _state_signals_connected: bool = false

func _init() -> void:
	name = "SkillIntelWindow"
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	set_meta(WindowFrame.ABOVE_BARS, true)
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	WindowPlace.fit(self, &"list", true, 520.0)
	HudStyle.on_theme(self, repaint)

	add_child(shell)
	add_child(people_page)
	add_child(journal_page)
	add_child(field_page)

	shell.close_requested.connect(close)
	shell.reset_position_requested.connect(reset_position)
	shell.tab_selected.connect(press_tab)
	shell.refresh_requested.connect(_on_shell_refresh)

	people_page.whois_requested.connect(_on_people_whois_requested)
	people_page.tell_requested.connect(func(named: String) -> void: tell_requested.emit(named))
	people_page.escape_requested.connect(escape_lookup)
	people_page.status_changed.connect(_sync_shell_status)

	journal_page.status_changed.connect(_sync_shell_status)

	field_page.command_requested.connect(_emit_cmd)
	field_page.track_target_requested.connect(_track_keyword)
	field_page.open_disc_requested.connect(func(disc_title: String, disc_text: String) -> void:
		open_disc_requested.emit(disc_title, disc_text))
	field_page.status_changed.connect(_sync_shell_status)

	show_tab("track")
	repaint()

func _exit_tree() -> void:
	_prior_focus = null
	state = null
	track_state = null

func bind(source: SkillIntelState) -> void:
	state = source
	field_page.state = source
	if state == null:
		return
	if not _state_signals_connected:
		_state_signals_connected = true
		state.track_room_updated.connect(_on_track_room_updated)
		state.hunting_changed.connect(_on_hunting_changed)
		state.locate_updated.connect(_on_locate_updated)
		state.scout_updated.connect(_on_scout_updated)
		state.people_read.connect(_on_people_read)
		state.whois_read.connect(_on_whois_read)
		state.whois_card_read.connect(_on_whois_card_read)
		state.quests_read.connect(_on_quests_read)
		state.achievements_read.connect(_on_achievements_read)
		state.custom_line_added.connect(_on_custom_line_added)
		state.cleared.connect(_on_state_cleared)
		state.asking_changed.connect(_sync_asking)
	refresh_all()

func bind_track(source: TrackState) -> void:
	if track_state != null and track_state.changed.is_connected(_refresh_track):
		track_state.changed.disconnect(_refresh_track)
	track_state = source
	field_page.track_state = source
	if track_state != null:
		track_state.changed.connect(_refresh_track)
	_refresh_track()

func set_own_name(provider: Callable) -> void:
	people_page.own_name = provider

func open(tab: String = "", focus_lookup: bool = false) -> void:
	var beside_list: bool = state != null and state.asking_whois() and active_tab in [PlayerList.WHO, PlayerList.WHERE] and tab == "whois" and not focus_lookup
	var background_who: bool = tab == PlayerList.WHO and active_tab == "whois" and wanted and not focus_lookup
	if tab in TABS and not beside_list and not background_who:
		show_tab(tab)
	if focus_lookup:
		_capture_prior_focus()
	wanted = true
	visible = not covered
	refresh_all()
	if focus_lookup and active_module == "people" and visible:
		_focus_people_input()

func open_whois_lookup(prefill: String = "", submit: bool = false) -> void:
	_capture_prior_focus()
	show_tab("whois")
	wanted = true
	visible = not covered
	refresh_all()
	if not prefill.strip_edges().is_empty():
		people_page.prefill_search(prefill)
		if submit:
			people_page.request_whois_for(prefill, false)
	if visible:
		_focus_people_input()

func close() -> void:
	var had_focus: bool = has_lookup_focus()
	wanted = false
	visible = false
	people_page.leave_detail()
	if had_focus:
		_restore_prior_focus()
	else:
		_prior_focus = null
	closed.emit()

func escape_lookup() -> bool:
	if not wanted and not visible:
		return false
	close()
	return true

func has_lookup_focus() -> bool:
	return visible and active_module == "people" and people_page.search_input.has_focus()

func press_tab(tab: String) -> void:
	if tab not in TABS:
		return
	show_tab(tab)
	if tab == "whois" and visible:
		_capture_prior_focus()
		_focus_people_input()
	tab_pressed.emit(tab)

func answered(tab: String) -> bool:
	if state == null:
		return true
	if tab in [PlayerList.WHO, PlayerList.WHERE]:
		return state.people.has(tab)
	if tab == "quests":
		return not state.quests_lines.is_empty()
	if tab == "achievements":
		return not state.achievements_lines.is_empty()
	return true

static func group_of(tab: String) -> PackedStringArray:
	for group: String in TAB_GROUPS:
		var tabs: PackedStringArray = group.split(" ")
		if tab in tabs:
			return tabs
	return PackedStringArray()

static func module_of(tab: String) -> String:
	if tab in [PlayerList.WHO, PlayerList.WHERE, "whois"]:
		return "people"
	if tab in ["quests", "achievements"]:
		return "journal"
	return "field"

func preferred_size() -> Vector2:
	var spec: Dictionary = MODULE_SPECS.get(active_module, MODULE_SPECS["field"])
	var pref: Variant = spec.get("preferred", Vector2(880.0, 520.0))
	return pref as Vector2 if pref is Vector2 else Vector2(880.0, 520.0)

func size_class_now() -> StringName:
	var spec: Dictionary = MODULE_SPECS.get(active_module, MODULE_SPECS["field"])
	var cls: Variant = spec.get("class", &"list")
	return cls as StringName if cls is StringName else &"list"

func show_tab(tab: String) -> void:
	if tab not in TABS:
		return
	if tab != active_tab:
		people_page.leave_detail()
	active_tab = tab
	var next_module: String = module_of(tab)
	var module_changed: bool = next_module != active_module
	active_module = next_module
	var spec: Dictionary = MODULE_SPECS[active_module]
	var cls: StringName = spec["class"] as StringName
	var pref: Vector2 = spec["preferred"] as Vector2
	shell.configure(TypedRead.text(spec, "title"), cls, true)
	WindowPlace.fit(self, cls, true, pref.y)

	var tabs_spec: Array[Dictionary] = []
	for key: String in group_of(tab):
		tabs_spec.append({"id": key, "label": TAB_LABELS.get(key, key.capitalize())})
	shell.set_tabs(tabs_spec, tab)

	match active_module:
		"people":
			if module_changed:
				people_page.mount(shell)
			people_page.set_tab(tab)
		"journal":
			if module_changed:
				journal_page.mount(shell)
			journal_page.set_tab(tab)
		_:
			field_page.set_tab(tab, shell)

	_sync_refresh_button()
	_sync_shell_status()
	if size.x > 0.0:
		shell.fit_width(size.x)

func set_blocked_status(reason: String) -> void:
	match active_module:
		"people":
			people_page.set_blocked_reason(reason)
		"journal":
			journal_page.set_blocked_reason(reason)
		_:
			field_page.set_blocked_reason(reason)
	_sync_refresh_button()
	_sync_shell_status()

func refresh_all() -> void:
	if state != null:
		people_page.set_roster(PlayerList.WHO, state.people.get(PlayerList.WHO))
		people_page.set_roster(PlayerList.WHERE, state.people.get(PlayerList.WHERE))
		people_page.show_whois(state.whois_lines, state.whois_card, state.whois_answered())
		journal_page.set_lines("quests", state.quests_lines)
		journal_page.set_lines("achievements", state.achievements_lines)
	field_page.rebuild_local()
	_sync_asking()
	_sync_shell_status()

static func anchored_rect(area: Rect2, wanted: Vector2, margin: float, other: Rect2 = Rect2()) -> Rect2:
	if not area.has_area():
		return Rect2(area.position.round(), wanted.round())
	var target_size := Vector2(minf(wanted.x, area.size.x), minf(wanted.y, area.size.y)).round()
	var base := Rect2((area.end - target_size).round(), target_size)
	if not other.has_area() or not other.intersects(base):
		return base

	# Choose the largest usable non-overlapping rectangle left of, above, or right of `other`.
	var candidates: Array[Dictionary] = []
	var left_w: float = other.position.x - margin - area.position.x
	if left_w > 0.0:
		var cw: float = minf(wanted.x, left_w)
		var ch: float = minf(wanted.y, area.size.y)
		var rect := Rect2(Vector2(other.position.x - margin - cw, area.end.y - ch).round(), Vector2(cw, ch).round())
		candidates.append({"rect": rect, "usable": cw >= WindowPlace.CORNER_LEAST.x and ch >= WindowPlace.CORNER_LEAST.y, "rank": 0})
	var above_h: float = other.position.y - margin - area.position.y
	if above_h > 0.0:
		var cw: float = minf(wanted.x, area.size.x)
		var ch: float = minf(wanted.y, above_h)
		var rect := Rect2(Vector2(area.end.x - cw, other.position.y - margin - ch).round(), Vector2(cw, ch).round())
		candidates.append({"rect": rect, "usable": cw >= WindowPlace.CORNER_LEAST.x and ch >= WindowPlace.CORNER_LEAST.y, "rank": 1})
	var right_w: float = area.end.x - (other.end.x + margin)
	if right_w > 0.0:
		var cw: float = minf(wanted.x, right_w)
		var ch: float = minf(wanted.y, area.size.y)
		var rect := Rect2(Vector2(area.end.x - cw, area.end.y - ch).round(), Vector2(cw, ch).round())
		candidates.append({"rect": rect, "usable": cw >= WindowPlace.CORNER_LEAST.x and ch >= WindowPlace.CORNER_LEAST.y, "rank": 2})

	if candidates.is_empty():
		return base

	var best: Dictionary = {}
	var best_usable: bool = false
	var best_area: float = -1.0
	for cand: Dictionary in candidates:
		var rect: Rect2 = cand["rect"] as Rect2
		var usable: bool = TypedRead.flag(cand, "usable")
		var r_area: float = rect.size.x * rect.size.y
		if best.is_empty() or (usable and not best_usable) or (usable == best_usable and r_area > best_area + 1.0):
			best = cand
			best_usable = usable
			best_area = r_area
	return best["rect"] as Rect2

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
	HudStyle.window_type(self)
	if WindowFrame.kept(self):
		var kept_rect: Rect2 = WindowFrame.rect_of(self)
		custom_minimum_size.x = minf(WindowPlace.CORNER_LEAST.x, kept_rect.size.x)
		shell.fit_width(kept_rect.size.x)
		WindowFrame.settle(self, _queue_hud_layout)
		shell.fit_width(size.x)
		shell.set_reset_visible(WindowFrame.kept(self))
		return
	var cls: StringName = size_class_now()
	var pref: Vector2 = preferred_size()
	var desired: Vector2 = WindowPlace.class_size(cls, target.size, pref.y, true)
	var final_w: float = minf(desired.x, target.size.x)
	var final_h: float = minf(desired.y, target.size.y)
	custom_minimum_size.x = minf(WindowPlace.CORNER_LEAST.x, final_w)
	shell.fit_width(final_w)
	size = Vector2(final_w, final_h).round()
	position = Vector2(maxf(target.end.x - size.x, target.position.x), maxf(target.end.y - size.y, target.position.y)).round()
	WindowFrame.adopt(self, _queue_hud_layout)
	shell.set_reset_visible(WindowFrame.kept(self))

func reset_position() -> void:
	WindowFrame.forget(self)
	shell.set_reset_visible(WindowFrame.kept(self))

func repaint() -> void:
	shell.repaint()
	people_page.repaint()
	journal_page.repaint()
	field_page.repaint()

func _queue_hud_layout() -> void:
	var board: Hud = WindowPlace.hud_of(self)
	if board != null:
		board.queue_layout()

func _capture_prior_focus() -> void:
	if not is_inside_tree():
		return
	var owner: Control = get_viewport().gui_get_focus_owner()
	if owner != null and owner != people_page.search_input and not is_ancestor_of(owner):
		_prior_focus = weakref(owner)

func _restore_prior_focus() -> void:
	if _prior_focus == null:
		return
	var prior: Control = _prior_focus.get_ref() as Control
	_prior_focus = null
	if prior != null and is_instance_valid(prior) and prior.is_inside_tree() and prior.is_visible_in_tree() and prior.focus_mode != Control.FOCUS_NONE:
		prior.grab_focus()

func _focus_people_input() -> void:
	if is_inside_tree():
		shell.focus_primary()
	else:
		shell.focus_primary.call_deferred()

func _sync_asking() -> void:
	if state == null:
		return
	people_page.set_asking(PlayerList.WHO, state.asking(PlayerList.WHO))
	people_page.set_asking(PlayerList.WHERE, state.asking(PlayerList.WHERE))
	people_page.set_asking("whois", state.asking("whois"))
	journal_page.set_asking("quests", state.asking("quests"))
	journal_page.set_asking("achievements", state.asking("achievements"))
	field_page.sync_asking()
	_sync_refresh_button()
	_sync_shell_status()

func _sync_refresh_button() -> void:
	var tip: String = REFRESH_TIPS.get(active_tab, "Refresh")
	var pending: bool = false
	if state != null:
		if active_tab == "whois":
			pending = state.asking("whois") or state.asking(PlayerList.WHO)
		elif active_tab in [PlayerList.WHO, PlayerList.WHERE, "quests", "achievements"]:
			pending = state.asking(active_tab)
	shell.set_refresh_state(tip, true, pending, true)

func _sync_shell_status() -> void:
	match active_module:
		"people":
			shell.set_status(people_page.status_text())
		"journal":
			shell.set_status(journal_page.status_text())
		_:
			shell.set_status(field_page.status_text())

func _on_shell_refresh() -> void:
	if active_module == "field":
		# Field header refresh only rebuilds local state; never auto-casts, scouts, or stops tracking.
		field_page.rebuild_local()
		_sync_shell_status()
		return
	if active_tab == "whois":
		var target: String = people_page.current_whois_target()
		if not target.is_empty():
			people_page.request_whois_for(target, false, true)
			whois_refresh_requested.emit(target)
			return
		refresh_requested.emit(PlayerList.WHO)
		return
	refresh_requested.emit(active_tab)

func _on_people_whois_requested(named: String) -> void:
	whois_lookup_requested.emit(named)

func _emit_cmd(cmd: String) -> void:
	command_requested.emit(cmd)

func _track_keyword(kw: String) -> void:
	command_requested.emit("track " + kw)
	close()

func _refresh_track() -> void:
	field_page.rebuild_tracks()
	field_page.sync_pursue()

func _on_track_room_updated(_tracks: Array[Dictionary], _raw: PackedStringArray) -> void:
	field_page.rebuild_tracks()

func _on_hunting_changed(_active: bool, _info: Dictionary) -> void:
	field_page.sync_pursue()

func _on_locate_updated(_rows: Array[Dictionary], _disc: String) -> void:
	field_page.rebuild_locate()

func _on_scout_updated(_dir: String, _lines: PackedStringArray) -> void:
	field_page.rebuild_scout()

func _on_people_read(list: PlayerList, source: String) -> void:
	people_page.set_roster(source, list)

func _whois_arrived() -> void:
	if state != null:
		if wanted:
			people_page.detail_wanted = true
		people_page.show_whois(state.whois_lines, state.whois_card, state.whois_answered())

func _on_whois_read(_lines: PackedStringArray) -> void:
	_whois_arrived()

func _on_whois_card_read(_card: WhoisCard) -> void:
	_whois_arrived()

func _on_quests_read(lines: PackedStringArray) -> void:
	journal_page.set_lines("quests", lines)

func _on_achievements_read(lines: PackedStringArray) -> void:
	journal_page.set_lines("achievements", lines)

func _on_custom_line_added(_entry: Dictionary) -> void:
	field_page.rebuild_custom()

func _on_state_cleared() -> void:
	people_page.clear_all()
	journal_page.clear_all()
	field_page.rebuild_local()
	_sync_asking()
	_sync_shell_status()
