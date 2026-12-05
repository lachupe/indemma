# tier: fast
extends "res://tests/test_support.gd"

# The logo screen (ADR 0209 decision 1, FEAT.441), laid out headless: top to bottom INDEMMA, the tengwar, the Quenya
# line and the start-up bar, each centred, inside the logo's area; the footer under it; no "window on MUME" line. The
# same at a full screen and at the launcher's window with its footer (LauncherWindow: the bar is the logo's).
#
#   ./run.sh --headless --script tests/logo_screen_smoke.gd

const LAUNCHER_WINDOW: String = "res://src/runtime/launcher/launcher.tscn"

var failed: bool = false


func run() -> void:
	await laid_out(Vector2(1920, 1080), 1.0)
	await laid_out(Vector2(1024, 640), LauncherWindow.LOGO_SHARE)
	await in_the_launcher()
	print("logo_screen_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func laid_out(size: Vector2, share: float) -> void:
	var holder := Control.new()
	holder.size = size
	root.add_child(holder)
	var logo := LogoScreen.new()
	logo.logo_share = share
	holder.add_child(logo)
	await settle()
	var at: String = "at %s" % size
	var order: Array[Control] = [logo.title, logo.tengwar, logo.meaning, logo.bar]
	for i: int in range(order.size()):
		var item: Control = order[i]
		check(item.visible and item.size.x > 0.0 and item.size.y > 0.0, "%s %s is drawn" % [item.get_class(), at])
		check(absf(item.position.x + item.size.x / 2.0 - size.x / 2.0) <= 1.0, "%s %s is centred" % [item.get_class(), at])
		check(item.position.y >= 0.0 and item.position.y + item.size.y <= size.y * share + 1.0,
			"%s %s lies in the logo's area" % [item.get_class(), at])
		if i > 0:
			check(item.position.y >= order[i - 1].position.y + order[i - 1].size.y * 0.5,
				"%s %s stands under the one before" % [item.get_class(), at])
	check(logo.title.text == "INDEMMA", "the title is INDEMMA")
	check(logo.meaning.text.begins_with("Quenya for"), "the line says what the Quenya means")
	for label: Label in [logo.title, logo.meaning]:
		check(not "MUME" in label.text, "no MUME line on the logo screen")
	check(logo.title.size.y > logo.meaning.size.y * 2.0, "INDEMMA is large, the line small")
	check(logo.footer.position.y >= size.y * share - 1.0, "the footer is under the logo's area")
	logo.set_progress(0.4)
	check_eq(logo.bar.value, 0.4, "the bar shows the progress")
	holder.queue_free()
	await settle()


func in_the_launcher() -> void:
	var install: String = ProjectSettings.globalize_path(test_path("logo-launcher"))
	var scene: PackedScene = load(LAUNCHER_WINDOW)
	var shown: LauncherWindow = scene.instantiate()
	shown.auto_start = false
	shown.run = LauncherRun.new(install, "linux.x86_64", false)
	root.add_child(shown)
	await settle()
	check(shown.logo != null and shown.bar == shown.logo.bar, "the launcher stands on the logo screen; its bar is the logo's")
	check(shown.status.get_parent().get_parent().get_parent().get_parent() == shown.logo.footer,
		"the status line stands under the logo")
	check(shown.play_button.is_inside_tree() and shown.reset_button.is_inside_tree(), "Play and the reset are there")
	shown.queue_free()
	await settle()
