# tier: fast
extends "res://tests/test_support.gd"

var ROOT: String = "user://client_columns_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 720)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	await settle(4)
	app.commands.open_dialog()
	await settle(4)
	app.commands.run("#alias a_rather_long_alias_name=say hi")
	app.commands.run("#action {^A rather long pattern that goes on and on past any column $1}=say hi")
	var settings: SettingsWindow = app.main_menu.settings
	var checks: Array[Array] = [
		[SettingsWindow.BINDINGS, app.commands.bindings_page.shell.list, 0, 1, 2, true],
		[SettingsWindow.ALIASES, app.commands.aliases_page.shell.list, 0, 1, 2, true],
		[SettingsWindow.ACTIONS, app.commands.actions_page.shell.list, 1, 2, 3, false],
	]
	for entry: Array in checks:
		settings.open(str(entry[0]))
		await settle(3)
		check_columns(entry[1] as Tree, str(entry[0]), int(entry[2]), int(entry[3]), int(entry[4]), bool(entry[5]))
	settings.open(SettingsWindow.SLOTS)
	await settle(3)
	settings.propagate_notification(Control.NOTIFICATION_THEME_CHANGED)
	await settle(2)
	app.queue_free()
	await settle(2)
	if not failed:
		print("client_columns_smoke: ok")
	end_test(1 if failed else 0)

func check_columns(list: Tree, tab: String, name_col: int, mid_col: int, from_col: int, check_name: bool) -> void:
	var font: Font = list.get_theme_font(&"font")
	var font_size: int = list.get_theme_font_size(&"font_size")
	var rows: int = 0
	var item: TreeItem = list.get_root().get_next_in_tree()
	while item != null:
		if item.get_metadata(0) != null:
			rows += 1
			var depth: int = 0
			var above: TreeItem = item
			while above != list.get_root():
				depth += 1
				above = above.get_parent()
			var room: int = list.get_column_width(name_col) - (depth * list.get_theme_constant(&"item_margin") if name_col == 0 else 0)
			if check_name:
				check(wide(font, font_size, item.get_text(name_col)) <= room, "%s: '%s' is readable in %d px" % [tab, item.get_text(name_col), room])
			check(wide(font, font_size, item.get_text(from_col)) <= list.get_column_width(from_col),
				"%s: the source '%s' is readable in %d px" % [tab, item.get_text(from_col), list.get_column_width(from_col)])
		item = item.get_next_in_tree()
	check(rows > 0, "%s has rows" % tab)
	check(list.get_column_width(mid_col) >= list.size.x * 0.2, "%s: the middle column keeps %d of %.0f px" % [tab, list.get_column_width(mid_col), list.size.x])

func wide(font: Font, font_size: int, words: String) -> float:
	return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
