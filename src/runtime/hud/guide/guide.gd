class_name Guide
extends Node

signal walk_ended

const MENU_WORDS: String = "Guide…"
const SLIDE_SECONDS: float = 12.0
const WALK: StringName = &"walk"
const SLIDES: StringName = &"slides"
const MENU: StringName = &"menu"
const SLIDES_SHARE: float = 0.45
const SLIDES_LEAST: float = 0.2
const SLIDES_GAP: float = 24.0
const CHANGE_WORDS: String = "Change it in %s"

var ctx: Contexts
var book: GuideBook = GuideBook.read()
var registry: MenuRegistry
var view := GuidePageView.new()
var mode: StringName = &""
var order := PackedStringArray()
var at: int = 0
var walked: bool = false
var page: String = ""
var seen: Dictionary = {}
var question_answered: Callable = func() -> bool: return false
var answer_question: Callable = Callable()
var restarting: Callable = func() -> bool: return false
var opens_by_itself: bool = DisplayServer.get_name() != "headless" and not FindsShare.scripted()
var save: Callable = Callable()
var beside: Control = null
var _started: bool = false
var _left: float = SLIDE_SECONDS
var _paused: bool = false
var _menu_ground: LogoScreen = null
var _backdrop: LogoScreen = null
var _textures: Dictionary[String, Texture2D] = {}
var _asked: Dictionary[String, bool] = {}
var _building: bool = false


func _init() -> void:
	HeldNodes.own(self)
	name = "Guide"
	view.next_pressed.connect(next)
	view.back_pressed.connect(back)
	view.close_pressed.connect(close)
	view.dot_pressed.connect(go_to)
	view.choice_pressed.connect(choose)
	view.answered.connect(answer)
	view.content.mouse_entered.connect(func() -> void: _paused = true)
	view.content.mouse_exited.connect(func() -> void: _paused = false)


func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts


func _ready() -> void:
	if ctx != null and ctx.ui.hud != null:
		registry = ctx.ui.hud.menu.registry
		ctx.ui.hud.menu.windows.add("guide", "Guide", open_menu, close, func() -> bool: return mode == MENU) \
			.when(func() -> bool: return not walking(), "the Guide is on its first walk")
		registry.add(&"help.guide", "Game", MENU_WORDS, ctx.ui.hud.menu.windows.open.bind("guide"), 32)
		if not save.is_valid():
			save = ctx.ui.remember_settings
		if opens_by_itself:
			opens_by_itself = ctx.persist()


func settings() -> Dictionary:
	return {"guide_walked": walked, "guide_page": page, "guide_seen": seen.duplicate()}


func restore_settings(kept: Dictionary) -> void:
	walked = TypedRead.flag(kept, "guide_walked", false)
	page = TypedRead.text(kept, "guide_page", "")
	seen = TypedRead.dict(kept, "guide_seen").duplicate()


func at_start(backdrop: LogoScreen) -> void:
	if not opens_by_itself or bool(restarting.call()):
		return
	_backdrop = backdrop
	if _started:
		if mode == &"":
			show_slides(backdrop)
		return
	_started = true
	if walked:
		show_slides(backdrop)
	else:
		begin_walk(backdrop)


func walking() -> bool:
	return mode == WALK


func begin_walk(backdrop: LogoScreen) -> void:
	order = book.walk(bool(question_answered.call()))
	if order.is_empty():
		finish_walk()
		return
	at = maxi(0, order.find(page))
	_seat(backdrop, false)
	mode = WALK
	show_at_page()


func show_slides(backdrop: LogoScreen) -> void:
	order = GuideBook.least_seen_first(book.slides(), seen)
	if order.is_empty():
		return
	at = 0
	_seat(backdrop, true)
	mode = SLIDES
	_left = SLIDE_SECONDS
	show_at_page(true)


func open_menu() -> void:
	if ctx == null or ctx.ui.hud == null or mode == WALK:
		return
	if _menu_ground == null:
		_menu_ground = LogoScreen.new()
		_menu_ground.name = "GuideGround"
		_menu_ground.show_name(false)
		_menu_ground.bar.visible = false
		_menu_ground.mouse_filter = Control.MOUSE_FILTER_STOP
		ctx.ui.hud.add_overlay(_menu_ground)
		DialogStack.join(_menu_ground, close)
	_menu_ground.visible = true
	order = book.slides()
	at = 0
	_seat(_menu_ground, false)
	mode = MENU
	show_at_page()


func close() -> void:
	if mode == MENU and _menu_ground != null:
		_menu_ground.visible = false
		mode = &""
		if view.get_parent() != null:
			view.get_parent().remove_child(view)
		if _backdrop != null and walked:
			show_slides(_backdrop)


func next() -> void:
	if mode == SLIDES:
		_flip(1)
		return
	if mode == &"" or _on_question():
		return
	if at >= order.size() - 1:
		if mode == WALK:
			finish_walk()
		else:
			close()
		return
	at += 1
	_reached()
	show_at_page()


func back() -> void:
	if mode == SLIDES:
		_flip(-1)
		return
	if mode == &"" or at <= 0 or _on_question():
		return
	at -= 1
	_reached()
	show_at_page()


func go_to(index: int) -> void:
	if index < 0 or index >= order.size() or index == at:
		return
	match mode:
		MENU:
			at = index
			show_at_page()
		SLIDES:
			_flip(index - at)
		WALK:
			if index < at and not _on_question():
				at = index
				_reached()
				show_at_page()


func choose(group: int, index: int) -> void:
	if mode == SLIDES or group < 0 or group >= view.settings.size():
		return
	view.settings[group].choose(index)
	view.refresh_setting()


func answer(shares: Dictionary[String, bool], examined: Dictionary[String, bool]) -> void:
	if mode != WALK or not _on_question():
		return
	if answer_question.is_valid():
		answer_question.call(shares, examined)
	if at >= order.size() - 1:
		finish_walk()
		return
	at += 1
	_reached()
	show_at_page()


func finish_walk() -> void:
	walked = true
	page = ""
	_save()
	var backdrop: LogoScreen = view.get_parent() as LogoScreen
	mode = &""
	if backdrop != null:
		show_slides(backdrop)
	walk_ended.emit()


func current() -> String:
	return order[at] if at >= 0 and at < order.size() else ""


func _on_question() -> bool:
	return GuideBook.is_question(book.page(current()))


func _reached() -> void:
	if mode == WALK:
		page = current()
		_save()


func _flip(steps: int) -> void:
	at = posmod(at + steps, order.size())
	_left = SLIDE_SECONDS
	show_at_page(true)


func _save() -> void:
	if save.is_valid():
		save.call()


func _seat(backdrop: Control, compact: bool) -> void:
	if backdrop == null:
		return
	if view.get_parent() != backdrop:
		if view.get_parent() != null:
			view.get_parent().remove_child(view)
		backdrop.add_child(view)
	if backdrop is LogoScreen:
		(backdrop as LogoScreen).show_name(false)
	view.compact = compact
	if compact:
		view.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		view.anchor_right = slides_share()
	else:
		view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.offset_left = 0.0
	view.offset_right = 0.0
	view.offset_top = 0.0
	view.offset_bottom = 0.0


func show_at_page(fade: bool = false) -> void:
	var id: String = current()
	seen[id] = int(seen.get(id, 0)) + 1
	_read_ahead()
	_show(fade)


func _show(fade: bool) -> void:
	var id: String = current()
	var row: Dictionary = book.page(id)
	_building = true
	var model: Dictionary = {
		"id": id,
		"chapter_line": book.chapter_line(id, order),
		"headline": TypedRead.text(row, "headline", ""),
		"footer": TypedRead.text(row, "footer", ""),
		"picture": _texture(TypedRead.text(row, "picture", "")),
		"body": TypedRead.strings(row, "body"),
		"commands": TypedRead.text(row, "body_kind", "") == "commands",
		"question": GuideBook.is_question(row),
		"words": question_words() if GuideBook.is_question(row) else [],
		"dots": _dots(id),
		"dots_click": mode != &"",
		"close": mode == MENU,
		"back": mode != SLIDES and at > 0,
		"next": mode != SLIDES,
		"next_words": "Next ›" if at < order.size() - 1 else ("Done" if mode == MENU else "Start ›"),
	}
	var settings: Array[GuideSetting] = GuideSetting.all_of(row, registry)
	for setting: GuideSetting in settings:
		if setting.previewed():
			model["previews"] = setting
	model["previews_live"] = mode != SLIDES
	if mode == SLIDES:
		var places := PackedStringArray()
		for setting: GuideSetting in settings:
			places.append(setting.where)
		model["where"] = CHANGE_WORDS % " and ".join(places) if not places.is_empty() else ""
	else:
		model["settings"] = settings
	_building = false
	view.show_page(model, fade)


static func question_words() -> Array:
	var parts: Array = [["", DataProgramDialog.INTRO], [DataProgramDialog.FINDS_TITLE, DataProgramDialog.FINDS_WORDS, DataProgramDialog.FINDS_ID]]
	for choice: Array in DataProgramDialog.CHOICES:
		parts.append([choice[1], choice[2], choice[0]])
	for said: String in DataProgramDialog.FACTS:
		parts.append([said.get_slice("\n", 0), said.substr(said.find("\n") + 1)])
	return parts


func _dots(id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for each: String in order:
		out.append({"chapter": book.chapter_index(TypedRead.text(book.page(each), "chapter", "")), "current": each == id})
	return out


func _texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if not _asked.has(path):
		_asked[path] = true
		KitLoad.late(path, _picture_in.bind(path))
	return _textures.get(path)


func _picture_in(got: Resource, path: String) -> void:
	_textures[path] = got as Texture2D
	if _building or order.is_empty() or view.page_id != current():
		return
	if TypedRead.text(book.page(current()), "picture", "") == path:
		_show(false)


func _read_ahead() -> void:
	for id: String in order:
		_texture(TypedRead.text(book.page(id), "picture", ""))


func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.guide")
	process_frame_work(delta)
	FrameBudget.end(&"hud.guide")


func slides_share() -> float:
	var ground: Control = view.get_parent() as Control
	if beside == null or not beside.is_visible_in_tree() or ground == null or ground.size.x <= 0.0:
		return SLIDES_SHARE
	var room: float = beside.get_global_rect().position.x - ground.get_global_rect().position.x - SLIDES_GAP
	return clampf(room / ground.size.x, SLIDES_LEAST, SLIDES_SHARE)


func process_frame_work(delta: float) -> void:
	if mode == SLIDES and not is_equal_approx(view.anchor_right, slides_share()):
		view.anchor_right = slides_share()
		view.offset_right = 0.0
	if mode != SLIDES or _paused or not view.is_visible_in_tree():
		return
	_left -= delta
	if _left <= 0.0:
		_flip(1)


func _unhandled_key_input(event: InputEvent) -> void:
	if press_key(event):
		get_viewport().set_input_as_handled()


func press_key(event: InputEvent) -> bool:
	if mode == &"" or not view.is_visible_in_tree() or not event is InputEventKey or not event.is_pressed():
		return false
	var key: Key = (event as InputEventKey).keycode
	match key:
		KEY_ENTER, KEY_KP_ENTER:
			if mode == SLIDES:
				return false
			if not _on_question():
				next()
		KEY_RIGHT:
			next()
		KEY_LEFT:
			back()
		KEY_ESCAPE:
			if mode != MENU:
				return false
			close()
		_:
			return false
	return true
