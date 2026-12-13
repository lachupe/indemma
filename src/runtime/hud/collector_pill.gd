class_name CollectorPill
extends Button

# The collector's state on the top row (FEAT.462; the user, 2026-12-02: "Capture has state (should show above)"):
# Developer, Careful, Shunned m:ss (counting down), Disabled, as Collector.pill_text() words it. A click on an active
# mode gives Disabled, a click on Disabled the last mode (Collector.toggle()). It only reads and sets the collector:
# the mode is the collector's alone. Shown to every player, beside LiveCapture's developer-only capture mark.

const NAME: String = "CollectorPill"
const MENU_MODE_BASE: int = 10
const MENU_KIND_BASE: int = 30

var collector: Collector = null
var menu := PopupMenu.new()
var developer: bool = false
var _shown: String = ""

## Made, bound to `collector` and put in `hud`'s top row (Hud.attach_capture_mark()).
static func attach(hud: Hud, bound: Collector) -> CollectorPill:
	var made := CollectorPill.new()
	made.bind(bound)
	if hud != null:
		hud.attach_capture_mark(made)
		if hud.menu != null and hud.menu.registry != null:
			made.developer = hud.menu.registry.developer
			hud.menu.registry.developer_changed.connect(func(on: bool) -> void: made.developer = on)
	return made

func _init() -> void:
	name = NAME
	HudStyle.bare_button(self, "", HudStyle.SMALL_SIZE)
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Auto-examine: click toggles on/off · right-click picks mode and targets"
	pressed.connect(func() -> void:
		if collector != null:
			collector.toggle())
	menu.name = "CollectorMenu"
	menu.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	menu.id_pressed.connect(_on_menu_id)
	add_child(menu)

func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT and collector != null:
		accept_event()
		open_menu()

func open_menu() -> void:
	if collector == null:
		return
	menu.clear()
	for index: int in Collector.MODES.size():
		var chosen: String = Collector.MODES[index]
		if chosen == Collector.DEVELOPER and not developer:
			continue
		menu.add_radio_check_item(Collector.MODE_NAMES[chosen], MENU_MODE_BASE + index)
		menu.set_item_checked(menu.item_count - 1, collector.mode == chosen)
	menu.add_separator()
	for index: int in Collector.KINDS.size():
		var kind: String = Collector.KINDS[index]
		menu.add_check_item(Collector.KIND_NAMES[kind], MENU_KIND_BASE + index)
		menu.set_item_checked(menu.item_count - 1, collector.kind_on(kind))
	var rect: Rect2 = get_global_rect()
	WindowPlace.menu_at(menu, Vector2(rect.position.x, rect.end.y + 4.0))

func _on_menu_id(id: int) -> void:
	if collector == null:
		return
	if id >= MENU_MODE_BASE and id < MENU_MODE_BASE + Collector.MODES.size():
		collector.set_mode(Collector.MODES[id - MENU_MODE_BASE])
		refresh()
		return
	if id >= MENU_KIND_BASE and id < MENU_KIND_BASE + Collector.KINDS.size():
		var kind: String = Collector.KINDS[id - MENU_KIND_BASE]
		collector.set_kind(kind, not collector.kind_on(kind))
		refresh()

func bind(bound: Collector) -> void:
	collector = bound
	refresh()

## The words and colour for the state; cheap when nothing changed, so it runs each frame for the countdown.
func refresh() -> void:
	if collector == null:
		return
	var words: String = "examine: " + collector.pill_text()
	if words == _shown:
		return
	_shown = words
	text = words
	var token: StringName = &"text_dim"
	if collector.shunned():
		token = &"warning"
	elif collector.mode == Collector.DEVELOPER:
		token = &"danger"
	elif collector.mode == Collector.CAREFUL:
		token = &"good"
	HudStyle.tint(self, token)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.collector_pill")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.collector_pill")

func process_frame_work(_delta: float) -> void:
	refresh()
