# tier: fast
extends "res://tests/test_support.gd"

var app: Node3D
var failed: bool = false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	root.size = Vector2i(1920, 1080)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	link.attached = false
	link.driving = false
	link.open_state = ""
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	var registry: MenuRegistry = app.hud.menu.registry
	app.start_controller.setup()
	app.start_controller.phase = "choose"
	await book_follows_data()
	settings_write_through_registry(registry)
	await walk_rules(registry)
	await not_twice_after_restart(registry)
	await opens_from_menu(registry)
	app.queue_free()
	await settle()
	print("guide_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func data_ids() -> PackedStringArray:
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GuideBook.PATH))
	var out := PackedStringArray()
	for row: Dictionary in doc["pages"]:
		out.append(str(row["id"]))
	return out


func question_ids(book: GuideBook) -> PackedStringArray:
	var out := PackedStringArray()
	for row: Dictionary in book.pages:
		if GuideBook.is_question(row):
			out.append(str(row["id"]))
	return out


func book_follows_data() -> void:
	var book := GuideBook.read()
	check(book.problems.is_empty(), "the guide's data reads without a problem: %s" % [book.problems])
	check(book.ids() == data_ids(), "the pages stand in the data file's order")
	check(book.walk(false) == data_ids(), "a first walk shows every page in the data's order")
	var asked: PackedStringArray = question_ids(book)
	check(asked.size() == 1, "the data question is one page of the book")
	for id: String in asked:
		check(not id in book.walk(true), "once answered, the walk leaves the question out")
		check(not id in book.slides(), "the slide show never shows the question")
	var seen: Dictionary = {book.slides()[0]: 3}
	check(GuideBook.least_seen_first(book.slides(), seen)[-1] == book.slides()[0], "the slide show puts the most seen page last")


func settings_write_through_registry(registry: MenuRegistry) -> void:
	var book := GuideBook.read()
	var with_setting: int = 0
	for row: Dictionary in book.pages:
		var specs: Array = TypedRead.arr(row, "settings")
		var made: Array[GuideSetting] = GuideSetting.all_of(row, registry)
		check(made.size() == specs.size(), "page %s's settings name entries the game's menu registry has" % row["id"])
		for setting: GuideSetting in made:
			with_setting += 1
			one_setting_writes_through(registry, row, setting)
	check(with_setting > 0, "some pages carry a setting")


func one_setting_writes_through(registry: MenuRegistry, row: Dictionary, setting: GuideSetting) -> void:
	check(not setting.where.is_empty(), "page %s says where its setting lives: %s" % [row["id"], setting.where])
	var chosen_before: int = -1
	var shown_chosen: int = 0
	for at: int in range(setting.choices.size()):
		if setting.choices[at].chosen:
			shown_chosen += 1
			chosen_before = at
	check(shown_chosen >= 1 or setting.form == GuideSetting.TICK, "page %s shows the state the game has chosen" % row["id"])
	for at: int in range(setting.choices.size()):
		if not setting.choices[at].enabled:
			continue
		var id: StringName = setting.choices[at].id
		var ticked_before: bool = registry.find(id).is_ticked()
		setting.choose(at)
		var ticked: bool = registry.find(id).is_ticked()
		match setting.form:
			GuideSetting.CHOICES:
				check(ticked and setting.choices[at].chosen, "page %s: choosing %s writes the game's own setting" % [row["id"], setting.choices[at].words])
			GuideSetting.CHECK:
				check(ticked == setting.choices[at].on, "page %s: %s writes the game's own setting" % [row["id"], setting.choices[at].words])
			GuideSetting.TICK:
				check(ticked != ticked_before, "page %s: the tick turns the game's own setting" % row["id"])
				setting.choose(at)
	if chosen_before >= 0:
		setting.choose(chosen_before)


func make_guide(registry: MenuRegistry) -> Guide:
	var guide := Guide.new()
	guide.registry = registry
	guide.opens_by_itself = true
	guide.save = func() -> void: pass
	root.add_child(guide)
	return guide


func key(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	return event


func walk_rules(registry: MenuRegistry) -> void:
	var backdrop := LogoScreen.new()
	root.add_child(backdrop)
	var guide: Guide = make_guide(registry)
	var answered: Array = []
	var asked := [false]
	guide.question_answered = func() -> bool: return asked[0]
	guide.answer_question = func(shares: Dictionary[String, bool], examined: Dictionary[String, bool]) -> void:
		answered.append([shares, examined])
		asked[0] = true
	var ended := [false]
	guide.walk_ended.connect(func() -> void: ended[0] = true)
	guide.at_start(backdrop)
	await settle()
	check(guide.walking() and guide.current() == guide.book.ids()[0], "a first start walks, from the first page")
	check(guide.view.is_visible_in_tree() and guide.view.get_parent() == backdrop, "the guide stands on the logo screen")
	guide.press_key(key(KEY_ENTER))
	check(guide.current() == guide.book.ids()[1], "Enter is Next")
	guide.press_key(key(KEY_RIGHT))
	check(guide.current() == guide.book.ids()[2], "the right arrow is Next")
	guide.press_key(key(KEY_LEFT))
	check(guide.current() == guide.book.ids()[1], "the left arrow is Back")
	check(guide.page == guide.book.ids()[1], "the page reached is kept")
	check(guide.view.dots.clickable, "the walk's dots take a click")
	guide.view.dot_pressed.emit(2)
	check(guide.current() == guide.book.ids()[1], "a dot ahead skips no page of the first walk")
	guide.view.dot_pressed.emit(0)
	check(guide.current() == guide.book.ids()[0] and guide.page == guide.book.ids()[0], "a dot behind goes back to its page")
	guide.next()
	var resumed: Guide = make_guide(registry)
	resumed.restore_settings(guide.settings())
	resumed.at_start(backdrop)
	check(resumed.walking() and resumed.current() == guide.book.ids()[1], "an interrupted walk resumes at its page")
	resumed.queue_free()
	await settle()
	guide.view.get_parent().remove_child(guide.view)
	guide.begin_walk(backdrop)
	var question: String = question_ids(guide.book)[0]
	while guide.current() != question and guide.at < guide.order.size() - 1:
		guide.next()
	await settle()
	var view: GuidePageView = guide.view
	check(guide.current() == question, "the walk reaches the data question")
	for button: Button in view.answer_buttons():
		check(button.is_visible_in_tree(), "the question shows the answer %s" % button.text)
		check(button.size == view.nothing_button.size, "the answers are the same size: %s" % button.text)
		check(button.theme_type_variation == view.nothing_button.theme_type_variation
			and button.get_meta(HudStyle.ROLE, &"") == view.nothing_button.get_meta(HudStyle.ROLE, &""), "and the same weight and colour: %s" % button.text)
		check(button.focus_mode == Control.FOCUS_NONE and not button.has_focus(), "no answer is focused: %s" % button.text)
	check(view.ticked() == DataProgramDialog.default_shares() and view.ticks.size() == FindsShare.PARTS.size(),
		"send, tickets, and profile choices start on")
	check(view.table.looks.size() == Collector.KINDS.size() and not view.table.looks[FindsShare.MOBS].button_pressed and not view.table.looks[FindsShare.MOBS].disabled,
		"auto-examine starts off and is enabled while Send is on")
	view.ticks[FindsShare.MOBS].button_pressed = false
	check(view.table.looks[FindsShare.MOBS].disabled, "Examine disables when Send is unticked")
	for part: String in view.ticks:
		view.ticks[part].button_pressed = false
	view.ticks[FindsShare.MOBS].button_pressed = true
	view.table.looks[FindsShare.MOBS].button_pressed = true
	view.ticks[FindsShare.LOOK].button_pressed = true
	view.consent_pane.select_topic(FindsShare.TICKETS)
	check(view.consent_pane.explanation_body.text == DataProgramDialog.TICKETS_WORDS,
		"clicking a topic updates the explanation pane in the guide")
	check(not view.back_button.is_visible_in_tree() and not view.next_button.is_visible_in_tree(), "no Back or Next skips the question")
	for pressed: Key in [KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT, KEY_LEFT]:
		guide.press_key(key(pressed))
	guide.next()
	guide.back()
	check(guide.current() == question and answered.is_empty(), "Enter, the arrows, Next and Back do nothing on the question")
	view.chosen_button.pressed.emit()
	var wanted: Dictionary[String, bool] = DataProgramDialog.all_of(false)
	wanted[FindsShare.LOOK] = true
	wanted[FindsShare.MOBS] = true
	var examined: Dictionary[String, bool] = {"items": false, "mobs": true, "objects": false}
	check(answered == [[wanted, examined]] and guide.current() != question, "what is ticked goes through the program's path, and the walk goes on")
	while guide.walking():
		guide.next()
	check(ended[0] and guide.walked and guide.page.is_empty(), "the walk's last Next ends it, and it is kept as walked")
	check(guide.mode == Guide.SLIDES and not question in guide.order, "the slide show follows, without the question")
	var later: Guide = make_guide(registry)
	later.restore_settings(guide.settings())
	later.at_start(backdrop)
	check(later.mode == Guide.SLIDES, "a later start shows the slide show")
	var far: int = later.order.size() - 1
	later.view.dot_pressed.emit(far)
	check(later.view.dots.clickable and later.at == far and later.mode == Guide.SLIDES, "a dot of the slide show turns to its page")
	later.view.dot_pressed.emit(0)
	check(later.at == 0, "and back to the first")
	for at: int in range(later.order.size()):
		later.at = at
		later.show_at_page()
		await settle(2)
		check(not later.view.setting_box.get_children().any(func(node: Node) -> bool: return node is BaseButton),
			"the slide show offers no setting (%s)" % later.current())
		if later.view.frame.visible and later.view.body.get_child_count() > 0:
			var last: Control = later.view.body.get_child(later.view.body.get_child_count() - 1)
			check(later.view.body.position.y + last.position.y + last.get_combined_minimum_size().y <= later.view.frame.size.y + 1.0,
				"a page's own lines stand inside its frame (%s: frame %s, body at %s, last line %s %s, %d lines)" % [later.current(),
				later.view.frame.size, later.view.body.position, last.position, last.get_combined_minimum_size(), later.view.body.get_child_count()])
	later.queue_free()
	guide.queue_free()
	backdrop.queue_free()
	await settle()


func not_twice_after_restart(registry: MenuRegistry) -> void:
	var backdrop := LogoScreen.new()
	root.add_child(backdrop)
	var guide: Guide = make_guide(registry)
	guide.restarting = func() -> bool: return true
	guide.at_start(backdrop)
	check(guide.mode == &"" and guide.view.get_parent() == null, "a start that restarts for its renderer opens no guide")
	guide.restarting = func() -> bool: return false
	var quiet: Guide = make_guide(registry)
	quiet.opens_by_itself = false
	quiet.at_start(backdrop)
	check(quiet.mode == &"", "a test or tool run opens no guide by itself")
	guide.queue_free()
	quiet.queue_free()
	backdrop.queue_free()
	await settle()


func opens_from_menu(registry: MenuRegistry) -> void:
	check(registry.find(&"help.guide") != null and registry.find(&"help.guide").path == "Game", "Game › Guide… is in the game menu")
	var guide: Guide = app.guide
	registry.run(&"help.guide")
	await settle()
	check(guide.mode == Guide.MENU and guide.view.is_visible_in_tree(), "Game › Guide… opens the walk's form")
	check(guide.order == guide.book.slides(), "with every page but the question")
	check(guide.view.dots.clickable, "any page reachable from the dots")
	guide.go_to(guide.order.find("choose_your_look"))
	await settle()
	var cards: Array[Node] = guide.view.previews.get_children()
	var palettes: Array[StringName] = []
	for card: Node in cards:
		palettes.append((card as PaletteCard).palette)
	check(palettes == UiTheme.names().slice(0, 3) and guide.view.previews.is_visible_in_tree() and not guide.view.picture.visible,
		"the palette page shows a card for each palette offered: %s" % [palettes])
	check(cards.all(func(card: Node) -> bool: return (card as Control).size.x > 100.0 and guide.view.get_rect().encloses((card as Control).get_global_rect())),
		"each card stands on the page, large enough to read")
	var was: StringName = app.hud.palette.preset
	var row_buttons: Array[BaseButton] = []
	for child: Node in guide.view.setting_box.get_children():
		if child is BaseButton:
			row_buttons.append(child as BaseButton)
	check(row_buttons.size() == cards.size(), "the palette page also shows its choices in the setting row below")
	(cards[2] as BaseButton).pressed.emit()
	await settle()
	check(app.hud.palette.preset == palettes[2] and (cards[2] as BaseButton).button_pressed and not (cards[0] as BaseButton).button_pressed,
		"pressing a card chooses its palette and marks it: %s" % app.hud.palette.preset)
	check(row_buttons.size() == cards.size() and row_buttons[2].button_pressed and not row_buttons[0].button_pressed,
		"the setting row below stays in sync with the chosen palette card")
	check(HudStyle.ink(null, &"text").is_equal_approx(UiTheme.colour(palettes[2], &"text")), "and the interface takes it at once")
	app.hud.palette.set_preset(was)
	app.hud.palette.apply(root)
	guide.press_key(key(KEY_ESCAPE))
	check(guide.mode == &"", "Escape closes it")
