# tier: fast
extends "res://tests/test_support.gd"

# One window frame and one button order (FEAT.234, FEAT.239; docs/current/ui-style.md: window frame, button order),
# synthetic, no map. Every window -- a script that takes its ground from HudStyle.window_ground(), or extends one (as
# tests/window_region_smoke.gd finds them) -- is made bare and:
#   - builds its head with HudStyle.window_head() (one head, in HudStyle.HEAD_GROUP), its title WINDOW_SIZE (the start
#     screen's HERO), WINDOW_MARGIN inside its ground; NO_HEAD names the one window with none, with its reason;
#   - closes by one "×" at the head's right with a HIT x HIT target, unless NO_CLOSE names it with its reason (a step
#     screen whose dismiss is a word in its foot);
#   - has no button that says "Close": the "×" is the close;
#   - every foot (HudStyle.window_foot()), its buttons that show: the destructive (danger) buttons apart before the gap
#     and nothing else there;
#     at most one primary, the rightmost; a dismiss word (Cancel, Back, Not now, Keep it, Use the terminal) left of it;
#   - the default mark (ADR 0227, amended by the user 2026-12-03): a foot offering a choice besides its dismiss marks
#     its default as the primary; those that do not are counted against "defaults" in tests/hud_style_ratchet.json,
#     which only falls; a Godot dialog's OK takes the mark as WindowPlace.popup() opens it.
#
#   ./run.sh --headless --script tests/window_frame_smoke.gd

## Windows with no head at all, with the reason (decided by Fable, 2026-11-12, user asleep).
const NO_HEAD: Dictionary[String, String] = {
	"prompt_field": "a one-line prompt over the command line; Escape cancels it",
}
## Windows whose head has no "×", with the reason (decided by Fable, 2026-11-12, user asleep).
const NO_CLOSE: Dictionary[String, String] = {
	"start_screen": "a step screen: Cancel in its foot is navigation, not a close",
	"offline_screen": "a step screen: Back in its foot is navigation",
	"login_dialog": "its dismiss has a consequence the words name: Use the terminal",
}
const RATCHET: String = "res://tests/hud_style_ratchet.json"
## Windows whose foot offers no default, with the reason (the default mark's count leaves them out).
const NO_DEFAULT: Dictionary[String, String] = {
	"keys_dialog": "its foot holds the rules files' tools, each its own act, none the agreeable one; Save in the editor row is marked",
}
const DISMISS_WORDS: PackedStringArray = ["Cancel", "Back", "Not now", "Keep it", "Keep", "Use the terminal"]

var failed: bool = false
## The feet whose default is not marked (check_foot()), "window: its choices".
var unmarked: Array[String] = []

func run() -> void:
	root.size = Vector2i(1280, 800)
	var scripts: Array[String] = window_scripts()
	check(scripts.size() >= 18, "the windows are found by their ground: %d scripts" % scripts.size())
	for path: String in scripts:
		var script := load(path) as GDScript
		var window := bare_window(script)
		var id: String = path.get_file().get_basename()
		check(window != null, "%s can be made bare" % id)
		if window == null:
			continue
		root.add_child(window)
		await process_frame
		check_window(id, window)
		window.free()
	# The sheet's pages have no frame of their own: the sheet's tabs and "×" are theirs.
	for page: Control in [load("res://src/runtime/hud/character_sheet_window.gd").new(), load("res://src/runtime/hud/inventory_window.gd").new()]:
		root.add_child(page)
		await process_frame
		check(heads(page).is_empty() and words_close(page).is_empty(),
			"%s, a page of the sheet, has no head or Close of its own" % page.name)
		page.free()
	# The default mark: a ratchet on the feet whose default is not marked, and every Godot dialog's OK marked as it pops up.
	var ceiling: int = int((JSON.parse_string(FileAccess.get_file_as_string(RATCHET)) as Dictionary)["defaults"]["unmarked"])
	check(unmarked.size() <= ceiling, "the windows whose default is not marked (ADR 0227, amended) stay within the ceiling %d: %d %s"
		% [ceiling, unmarked.size(), unmarked])
	if unmarked.size() < ceiling:
		print("NOTE: lower \"defaults\" \"unmarked\" in %s to %d" % [RATCHET, unmarked.size()])
	for dialog: AcceptDialog in [ConfirmationDialog.new(), AcceptDialog.new()]:
		root.add_child(dialog)
		WindowPlace.popup(dialog)
		await process_frame
		check(dialog.get_ok_button().get_meta(HudStyle.ROLE, &"") == &"primary"
			and dialog.get_ok_button().theme_type_variation == UiTheme.PRIMARY_VARIATION,
			"%s: its OK, the agreeable choice, takes the default mark as WindowPlace.popup() opens it" % dialog.get_class())
		dialog.free()
	if not failed:
		print("PASS: every window has one head, one ×, no Close button, and its feet in order")
	end_test(1 if failed else 0)

static func window_scripts() -> Array[String]:
	var all: Array[String] = []
	collect("res://src/runtime/hud", all)
	var marked: Array[String] = []
	for path: String in all:
		if FileAccess.get_file_as_string(path).contains("HudStyle.window_ground(self"):
			marked.append(path)
	var grown: bool = true
	while grown:
		grown = false
		for path: String in all:
			if marked.has(path):
				continue
			var text: String = FileAccess.get_file_as_string(path)
			for parent: String in marked.duplicate():
				if text.contains("extends \"%s\"" % parent):
					marked.append(path)
					grown = true
					break
	marked.sort()
	var windows: Array[String] = []
	for path: String in marked:
		if not (load(path) as Script).is_abstract():
			windows.append(path)
	return windows

static func bare_window(script: GDScript) -> Control:
	if script == null or script.is_abstract() or not script.can_instantiate():
		return null
	return script.new() as Control

static func collect(folder: String, into: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			into.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		collect(folder.path_join(sub), into)

func check_window(id: String, window: Control) -> void:
	var found: Array[Node] = heads(window)
	if NO_HEAD.has(id):
		check(found.is_empty(), "%s has no head (%s)" % [id, NO_HEAD[id]])
	else:
		check(found.size() == 1, "%s builds one head with HudStyle.window_head(): %d" % [id, found.size()])
		if found.size() == 1:
			var head := found[0] as HBoxContainer
			var title := head.get_child(0) as Label
			if title != null:
				var wanted: int = HudStyle.HERO_SIZE if id == "start_screen" else HudStyle.WINDOW_SIZE
				check(title.get_theme_font_size(&"font_size") == wanted,
					"%s: its title is %d px: %d" % [id, wanted, title.get_theme_font_size(&"font_size")])
			var x: Button = head.get_meta(&"close_button") if head.has_meta(&"close_button") else null
			if NO_CLOSE.has(id):
				check(x == null, "%s has no × (%s)" % [id, NO_CLOSE[id]])
			else:
				check(x != null and x.text == "×" and head.get_child(head.get_child_count() - 1) == x,
					"%s closes by one × at its head's right" % id)
				if x != null:
					var hit: Vector2 = x.get_combined_minimum_size()
					check(hit.x >= HudStyle.HIT and hit.y >= HudStyle.HIT, "%s: its × is a %d px target: %s" % [id, HudStyle.HIT, hit])
	var box := window.get_theme_stylebox(&"panel") as StyleBoxFlat
	if box != null and not NO_HEAD.has(id):
		check(is_equal_approx(box.content_margin_left, HudStyle.WINDOW_MARGIN) and is_equal_approx(box.content_margin_top, HudStyle.WINDOW_MARGIN),
			"%s: margin %d inside its ground: %s" % [id, HudStyle.WINDOW_MARGIN, box.content_margin_left])
	var closes: Array[String] = words_close(window)
	check(closes.is_empty(), "%s has no Close button (the × closes): %s" % [id, closes])
	var marked: bool = false
	for found_button: Node in window.find_children("*", "Button", true, false):
		if shown_within(found_button as Control, window) and found_button.get_meta(HudStyle.ROLE, &"") == &"primary":
			marked = true
	for foot: Node in window.find_children("*", "HBoxContainer", true, false):
		if foot.is_in_group(HudStyle.FOOT_GROUP):
			check_foot(id, foot as HBoxContainer, marked)

static func shown_within(control: Control, window: Control) -> bool:
	var at: Node = control
	while at != null and at != window:
		if at is CanvasItem and not (at as CanvasItem).visible:
			return false
		at = at.get_parent()
	return true

## The heads under `node` (HudStyle.window_head()).
static func heads(node: Node) -> Array[Node]:
	var found: Array[Node] = []
	for child: Node in node.find_children("*", "HBoxContainer", true, false):
		if child.is_in_group(HudStyle.HEAD_GROUP):
			found.append(child)
	return found

## The buttons under `node` that say "Close".
static func words_close(node: Node) -> Array[String]:
	var found: Array[String] = []
	for child: Node in node.find_children("*", "BaseButton", true, false):
		if child is Button and (child as Button).text.strip_edges() == "Close":
			found.append(str(child.get_path()))
	return found

## A foot's order: [danger…] gap [dismiss] [secondary] [Primary].
func check_foot(id: String, foot: HBoxContainer, window_marked: bool = false) -> void:
	var past_gap: bool = false
	var primary_at: int = -1
	var dismiss_at: int = -1
	var buttons: Array[Button] = []
	for child: Node in foot.get_children():
		if child.name == "Gap":
			past_gap = true
			continue
		var button := child as Button
		# What shows at one time (guide 3.4: at most one primary shows): a window's other states' buttons wait hidden.
		if button == null or not button.visible:
			continue
		var role: StringName = button.get_meta(HudStyle.ROLE, &"")
		if not past_gap:
			# The log rule's Delete reads "Disable default" for a default rule: reversible, so plain, in Delete's place.
			check(role == &"danger" or button.text == "Disable default",
				"%s: only a destructive button stands apart at the foot's left: %s" % [id, button.text])
			continue
		check(role != &"danger", "%s: a destructive button stands apart at the left, not among the others: %s" % [id, button.text])
		buttons.append(button)
		if role == &"primary":
			check(primary_at < 0, "%s: one primary in a foot" % id)
			primary_at = buttons.size() - 1
		if button.text in DISMISS_WORDS:
			dismiss_at = buttons.size() - 1
	check(past_gap, "%s: its foot has the gap that keeps the destructive apart" % id)
	# The default mark (ADR 0227, amended by the user 2026-12-03): a foot that offers a choice besides its dismiss
	# marks its default, the primary; one that does not is counted against the ratchet.
	var acts: Array[String] = []
	for button: Button in buttons:
		if not button.text in DISMISS_WORDS:
			acts.append(button.text)
	if primary_at < 0 and not window_marked and not acts.is_empty() and not NO_DEFAULT.has(id):
		unmarked.append("%s: %s" % [id, ", ".join(acts)])
	if primary_at >= 0:
		check(primary_at == buttons.size() - 1, "%s: the primary is rightmost: %s" % [id, buttons[primary_at].text])
		check(dismiss_at < primary_at, "%s: the dismiss stands left of the primary" % id)
		check(buttons[primary_at].theme_type_variation == UiTheme.PRIMARY_VARIATION, "%s: the primary has the focus edge" % id)
