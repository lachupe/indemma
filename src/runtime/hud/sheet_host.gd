class_name SheetHost
extends PanelContainer

# The one sheet (docs/current/hud-and-input.md, "Dialogs and the dialog stack"; FEAT.25): the character's windows as tabs of one sheet, one open at a time --
# the character sheet, the inventory -- so that the inventory's doll has the room it needs. A page is a window that
# keeps its own feature, which opens and closes it (the "one_dialog" group closes the other as one opens); the
# sheet shows whichever page is open, with its tab selected, and is shown only while one is. A tab pressed opens
# its page through the page's own open().
#
# One framed window (FEAT.234, decided by Fable 2026-11-12): the sheet stands on the window ground, and its head is
# the tab row in the title's place, then the shown page's head actions (the buttons in a page's `head_actions` box: Refresh, Room), then
# the one "×", which closes the shown page (its `closed` signal, as its feature listens). The pages have no ground,
# title or Close of their own.
#
# Where the sheet stands is the HUD's (Hud.sheet_region()): never over the room info panel, which is crucial
# information (the user, 2026-10-16), nor over the log.

## The pages: {title, panel, open, actions}, in the tabs' order.
var pages: Array[Dictionary] = []
var tabs := TabBar.new()
var content := MarginContainer.new()
## The head: the tabs, the shown page's actions, the "×" (HudStyle.window_head()).
var head: HBoxContainer
var close_button := Button.new()

func _init() -> void:
	name = "Sheet"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	tabs.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	tabs.tab_alignment = TabBar.ALIGNMENT_LEFT
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	HudStyle.keep_keys_away(tabs)
	tabs.tab_clicked.connect(choose)
	close_button.name = "Close"
	head = HudStyle.window_head(null, close_shown, [tabs] as Array[Control], close_button)
	column.add_child(head)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(content)

## The "×": the shown page closes, as its own Close did.
func close_shown() -> void:
	var at: int = shown_page()
	if at >= 0 and (pages[at]["panel"] as Control).has_signal(&"closed"):
		(pages[at]["panel"] as Control).emit_signal(&"closed")

## Takes `panel` in as a page called `title`; `open` is what opens it (its feature's open()). The tabs stand by
## `order`, lowest first, whichever feature came first (the menu's orders: the character sheet 10, the inventory 20).
func add_page(title: String, panel: Control, open: Callable, order: int = 100) -> void:
	var at: int = pages.size()
	for index: int in range(pages.size()):
		if int(pages[index]["order"]) > order:
			at = index
			break
	# The page's head actions stand in the sheet's head, before the "×", shown with their page.
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	actions.visible = false
	var held := panel.get(&"head_actions") as Container
	if held != null:
		held.visible = false
		for action: Node in held.get_children():
			action.reparent(actions)
	head.add_child(actions)
	head.move_child(actions, close_button.get_index())
	pages.insert(at, {"title": title, "panel": panel, "open": open, "order": order, "actions": actions})
	tabs.clear_tabs()
	for page: Dictionary in pages:
		tabs.add_tab(str(page["title"]))
	if panel.get_parent() != null:
		panel.get_parent().remove_child(panel)
	content.add_child(panel)
	panel.visibility_changed.connect(follow)
	follow()

## The page open now, by its index; -1 for none.
func shown_page() -> int:
	for index: int in range(pages.size()):
		if (pages[index]["panel"] as Control).visible:
			return index
	return -1

## The sheet follows its pages: shown while one is open, its tab selected.
func follow() -> void:
	var at: int = shown_page()
	visible = at >= 0
	for index: int in range(pages.size()):
		(pages[index]["actions"] as Control).visible = index == at
	if at >= 0 and tabs.current_tab != at:
		tabs.set_block_signals(true)
		tabs.current_tab = at
		tabs.set_block_signals(false)

## A tab pressed: its page opens, through its own feature.
func choose(at: int) -> void:
	if at < 0 or at >= pages.size() or at == shown_page():
		return
	var open: Callable = pages[at]["open"]
	if open.is_valid():
		open.call()

## The width the sheet's region gives (Hud.place_sheet()), passed to each page that lays itself out by width
## (`fit_width(width)`: the inventory's wide or narrow, FEAT.434), less the sheet's own margins.
func fit_width(width: float) -> void:
	for page: Dictionary in pages:
		var panel: Control = page["panel"]
		if panel.has_method(&"fit_width"):
			panel.call(&"fit_width", maxf(width - 2.0 * HudStyle.WINDOW_MARGIN, 0.0))

## Where the sheet stands in `region` (Hud.sheet_region()): the whole region, so that the doll has all the room there
## is (the user, 2026-10-16: "we need a bit more space"); never smaller than the sheet needs, never past the
## region's left edge (the room panel's side): a sheet wider than the region runs on to the right.
static func place_in(region: Rect2, wanted: Vector2) -> Rect2:
	var extent := Vector2(maxf(wanted.x, region.size.x), maxf(wanted.y, region.size.y))
	var corner: Vector2 = region.position + (region.size - extent) * 0.5
	corner.x = maxf(corner.x, region.position.x)
	corner.y = maxf(corner.y, region.position.y)
	return Rect2(corner, extent)
