# tier: fast
extends "res://tests/test_support.gd"

# A tooltip names, never explains (docs/current/ui-style.md 7; ADR 0226, decided by Fable 2026-12-03): across the HUD
# and every window (found by their ground, as tests/window_fit_smoke.gd finds them), shown as built,
#   - no tooltip repeats its control's own words (7.3's first case): held at 0;
#   - no tooltip explains (two sentences, or over 80 characters; 7.3), held at 0, but a game-information hover (an
#     item, a spell or skill, an effect, a mob, a figure; ADR 0226 as the user amended it, 2026-12-03), which explains
#     freely and is marked by HudStyle.game_info() (the meta HudStyle.GAME_INFO), the one exemption;
#   - every icon-only control (no words, or one glyph) has a tooltip naming it (7.2 a), and every disabled control
#     says why (7.2 c): counted against the ceilings in tests/hud_style_ratchet.json ("tooltips"), which only fall.
# Synthetic, no map.
#
#   ./run.sh --headless --script tests/tooltips_smoke.gd

const RATCHET: String = "res://tests/hud_style_ratchet.json"
## Two sentences, or a clause after a semicolon: an explanation (as tests/test_hud_style_contract.py reads a literal).
const SENTENCES: String = "[a-z]\\.\\s+[A-Z]|;\\s"
## The longest a naming tooltip runs.
const LONGEST: int = 80

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1920, 1080)
	var hud := Hud.new()
	root.add_child(hud)
	var console := ConsolePanel.new()
	hud.attach(console, [] as Array[Control])
	await settle()
	var all: Array[String] = []
	collect("res://src/runtime/hud", all)
	for path: String in all:
		if not FileAccess.get_file_as_string(path).contains("HudStyle.window_ground(self"):
			continue
		var script := load(path) as GDScript
		var window := script.new() as Control if script != null and script.can_instantiate() else null
		if window == null:
			continue
		window.name = path.get_file().get_basename()
		window.visible = false
		hud.add_popup(window)
	await settle(2)
	var repeats: Array[String] = []
	var unnamed: Array[String] = []
	var unexplained: Array[String] = []
	var explaining: Array[String] = []
	var sentences := RegEx.create_from_string(SENTENCES)
	for found: Node in hud.find_children("*", "Control", true, false):
		var control := found as Control
		var tip: String = control.tooltip_text.strip_edges()
		var words: String = ""
		if control is Button:
			words = (control as Button).text.strip_edges()
		elif control is Label:
			words = (control as Label).text.strip_edges()
		var where: String = String(hud.get_path_to(control))
		if not tip.is_empty() and not words.is_empty() and tip.to_lower() == words.to_lower():
			repeats.append("%s: \"%s\"" % [where, tip])
		if not tip.is_empty() and not control.has_meta(HudStyle.GAME_INFO) \
				and (tip.length() > LONGEST or sentences.search(tip) != null):
			explaining.append("%s: \"%s\"" % [where, tip])
		var button := control as BaseButton
		if button == null:
			continue
		if tip.is_empty() and icon_only(button) and not control.has_meta(&"close_button") \
				and String(control.name) != "CloseButton":
			unnamed.append(where)
		if button.disabled and tip.is_empty():
			unexplained.append(where)
	var ceilings: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(RATCHET)) as Dictionary).get("tooltips", {})
	print("tooltips: %d repeat their control's words, %d icon-only controls unnamed, %d disabled with no reason"
		% [repeats.size(), unnamed.size(), unexplained.size()])
	for line: String in repeats:
		print("  REPEAT " + line)
	check(repeats.is_empty(), "no tooltip repeats its control's words (guide 7.3): %s" % [repeats])
	check(explaining.is_empty(), "no tooltip but a game-information one (HudStyle.game_info()) explains (guide 7.3): %s"
		% [explaining])
	check(unnamed.size() <= int(ceilings.get("icon_only_unnamed", 0)),
		"icon-only controls without a tooltip: %d, ceiling %d (lower it as they are named): %s"
		% [unnamed.size(), int(ceilings.get("icon_only_unnamed", 0)), unnamed.slice(0, 8)])
	check(unexplained.size() <= int(ceilings.get("disabled_unexplained", 0)),
		"disabled controls without a reason: %d, ceiling %d: %s"
		% [unexplained.size(), int(ceilings.get("disabled_unexplained", 0)), unexplained.slice(0, 8)])
	hud.queue_free()
	await settle()
	if not failed:
		print("PASS: tooltips name; none repeats its control")
	end_test(1 if failed else 0)

## A button that shows no words: none, or a single glyph ("×", "▾", "+").
static func icon_only(button: BaseButton) -> bool:
	if not button is Button:
		return button is TextureButton
	var words: String = (button as Button).text.strip_edges()
	return words.is_empty() or (words.length() == 1 and not words.is_valid_identifier() and not words.is_valid_int())

func collect(folder: String, into: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			into.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		collect(folder.path_join(sub), into)
