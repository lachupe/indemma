class_name CollectorPill
extends MarkButton

const NAME: String = "CollectorPill"
const MENU_DEVELOPER: int = 2
const MENU_PAGE: int = 3
const MENU_SEND_BASE: int = 10
const MENU_EXAMINE_BASE: int = 30
const CLICK_HELP: String = "Click for what is sent and what is examined"

var share: FindsShare = null
var collector: Collector = null
var menu := PopupMenu.new()
var developer: bool = false
var _shown: String = ""

static func attach(hud: Hud, bound: FindsShare) -> CollectorPill:
	var made := CollectorPill.new()
	made.bind(bound)
	if hud != null:
		hud.attach_capture_mark(made, TopStrip.Mark.EXAMINE)
		if hud.menu != null and hud.menu.registry != null:
			made.developer = hud.menu.registry.developer
			hud.menu.registry.developer_changed.connect(func(on: bool) -> void: made.developer = on)
	return made

func _init() -> void:
	super(&"eye")
	name = NAME
	tooltip_text = "Data and auto-examine\n" + CLICK_HELP
	pressed.connect(open_menu)
	menu.name = "CollectorMenu"
	menu.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	menu.hide_on_checkable_item_selection = false
	menu.id_pressed.connect(_on_menu_id)
	add_child(menu)

func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		open_menu()

func open_menu() -> void:
	if share == null:
		return
	if not share.enabled:
		share.open_program()
		return
	fill_menu()
	open_under(menu)

func fill_menu() -> void:
	menu.clear()
	menu.add_separator(ShareTable.SEND)
	for index: int in FindsShare.FINDS.size():
		menu.add_check_item(FindsShare.FIND_NAMES[FindsShare.FINDS[index]], MENU_SEND_BASE + index)
	menu.add_separator(ShareTable.EXAMINE)
	for index: int in Collector.KINDS.size():
		menu.add_check_item(FindsShare.FIND_NAMES[Collector.KINDS[index]], MENU_EXAMINE_BASE + index)
	if developer:
		menu.add_check_item(ShareSwitches.DEVELOPER_WORDS, MENU_DEVELOPER)
	menu.add_separator()
	menu.add_item(DataProgramDialog.MENU_WORDS, MENU_PAGE)
	tick_menu()

func tick_menu() -> void:
	for index: int in FindsShare.FINDS.size():
		menu.set_item_checked(menu.get_item_index(MENU_SEND_BASE + index), share.shares[FindsShare.FINDS[index]])
	for index: int in Collector.KINDS.size():
		var at: int = menu.get_item_index(MENU_EXAMINE_BASE + index)
		menu.set_item_checked(at, collector.kind_on(Collector.KINDS[index]))
		menu.set_item_disabled(at, not collector.kind_allowed(Collector.KINDS[index]))
	var last: int = menu.get_item_index(MENU_DEVELOPER)
	if last >= 0:
		menu.set_item_checked(last, collector.mode == Collector.DEVELOPER)
		menu.set_item_disabled(last, not collector.active())

func _on_menu_id(id: int) -> void:
	if id == MENU_PAGE:
		share.open_program()
		return
	if id == MENU_DEVELOPER:
		collector.switch_developer()
	elif id >= MENU_EXAMINE_BASE:
		collector.switch_kind(Collector.KINDS[id - MENU_EXAMINE_BASE])
	else:
		share.switch_part(FindsShare.FINDS[id - MENU_SEND_BASE])
	if not share.enabled:
		menu.hide()
	tick_menu()
	refresh()

func bind(bound: FindsShare) -> void:
	share = bound
	collector = bound.collector
	refresh()

func refresh() -> void:
	if collector == null:
		return
	var words: String = "Auto-examine: " + collector.pill_text()
	if words == _shown:
		return
	_shown = words
	tooltip_text = words + "\n" + CLICK_HELP
	var token: StringName = &"text_dim"
	if not collector.active():
		pass
	elif collector.shunned():
		token = &"warning"
	elif collector.mode == Collector.DEVELOPER:
		token = &"danger"
	elif collector.mode == Collector.CAREFUL:
		token = &"good"
	look(token, false, not collector.active())

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.collector_pill")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.collector_pill")

func process_frame_work(_delta: float) -> void:
	refresh()
