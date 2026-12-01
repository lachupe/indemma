# tier: fast
extends "res://tests/test_support.gd"

# Escape closes the top surface (FEAT.431, the dialogs review page 2; TODO 9.7's Dismiss, DialogStack): every window
# the HUD takes in (Hud.add_popup(), WindowPlace.taken) joins the dialog stack, so that Close dialog finds it, unless
# it is named in NOT_CLOSED with the reason Escape must leave it up. Shown, a joined window is the top-most dialog, and
# DialogStack.close_top() closes it. The explorer with no map and an offline link.
#
#   ./run.sh --headless --script tests/window_escape_smoke.gd

## Windows Escape does not close, with why.
const NOT_CLOSED: Dictionary[String, String] = {
	"StartScreen": "the first window of a run, with nothing under it: closed, it would leave only the veil; it goes when a"
		+ " character is in or Play offline is chosen (StartController)",
}

var app: Node
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	var hud: Hud = app.hud
	# The windows join as Escape is pressed (CommandRunner.join_known(), at every Close dialog).
	app.commands.join_known()
	var taken: Array[Control] = hud.windows.taken.duplicate()
	check(taken.size() >= 8, "the HUD has taken its windows in: %d" % taken.size())
	var loose: Array[String] = []
	for window: Control in taken:
		if not is_instance_valid(window):
			continue
		var named: String = String(window.name)
		if NOT_CLOSED.has(named):
			continue
		if not window.is_in_group(DialogStack.GROUP):
			loose.append(named)
	check(loose.is_empty(), "every window the HUD takes in closes on Escape (joins DialogStack): not joined: %s" % [loose])
	for named: String in NOT_CLOSED:
		check(not str(NOT_CLOSED[named]).is_empty(), "%s says why Escape leaves it" % named)
	if not failed:
		print("PASS: every window closes on Escape")
	end_test(1 if failed else 0)
