# tier: fast
extends "res://tests/test_support.gd"

# The alias row in the stats corner (FEAT.46), in the explorer with no map (a link that records what would be sent):
#   - `#button label=command` places a button; a click runs its Command exactly as typing the alias does;
#   - the buttons are kept in the profile's buttons.txt in their order, a Character profile's beside the Core's;
#   - the row's menu moves, edits (through the Prompted field, `label=command` as typed) and removes a button, and
#     "Add a button…" adds one, `;` and `$` kept as written;
#   - the Keys and aliases window lists them in a Buttons tab, and its New button makes one with an icon;
#   - an icon is kept in buttons.txt as `#button -icon NAME label=command` (a line without it reads as ever), drawn
#     before the label, kept through an edit that renames the button, taken away with `-icon none`;
#   - FEAT.60 (2026-10-17): the row no longer stands in the HUD (its buttons are cells of the action bar,
#     tests/action_bar_smoke.gd); the class and the buttons.txt layer it was built on stay, and are tested here with a row of
#     the test's own, wired as the HUD once wired it (CommandRunner.wire_alias_row()).
#
#   ./run.sh --headless --script tests/alias_buttons_smoke.gd

const Store = preload("res://src/runtime/profile/profile_store.gd")

var ROOT: String = "user://alias_buttons_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func typed(line: String) -> Array[String]:
	link.sent.clear()
	app.console.submit(line)
	return link.sent.duplicate()

func labels(row: AliasButtons) -> Array[String]:
	var out: Array[String] = []
	for label: String in row.buttons:
		out.append(label)
	return out

func clicked(row: AliasButtons, label: String) -> Array[String]:
	link.sent.clear()
	(row.buttons[label] as Button).pressed.emit()
	return link.sent.duplicate()

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	await settle(4)
	app.profiles = Store.new(ROOT.path_join("profiles"), true)
	app.main_menu.load_key_layers()
	var row := AliasButtons.new()
	app.hud.add_child(row)
	app.commands.wire_alias_row(row)
	var prompt: PromptField = app.commands.prompt

	# Placed by typing, run as the alias typed.
	typed("#alias f={wimpy 999;flee}")
	typed("#button Flee=f")
	typed("#button Look=look")
	await settle()
	check(labels(row) == ["Flee", "Look"], "two buttons, in the order made: %s" % [labels(row)])
	var by_hand: Array[String] = typed("f")
	check(clicked(row, "Flee") == by_hand and by_hand == ["wimpy 999", "flee"], "a click runs the Command as typing the alias does: %s" % [link.sent])
	var kept: String = FileAccess.get_file_as_string(ConfigTree.core_path(ROOT))
	check(kept.contains("#button Flee={f}\n#button Look={look}\n"), "kept in core.txt, in order: %s" % kept)
	typed("#button AFarTooLongLabelHere=x")
	await settle()
	check(labels(row).size() == 2, "a label longer than %d letters is refused" % InputProfile.LABEL_LETTERS)
	typed("#button Ok=")
	check(not row.buttons.has("Ok"), "a button needs a command")

	# The menu: move, edit, remove, add.
	row.open_menu("Look")
	row.choose(AliasButtons.MOVE_LEFT)
	await settle()
	check(labels(row) == ["Look", "Flee"], "Move left: %s" % [labels(row)])
	kept = FileAccess.get_file_as_string(ConfigTree.core_path(ROOT))
	check(kept.contains("#button Look={look}\n#button Flee={f}\n"), "and the file keeps the new order: %s" % kept)
	row.open_menu("Look")
	row.choose(AliasButtons.EDIT)
	await settle()
	check(prompt.visible and prompt.field.text == "Look=look", "Edit… asks in the Prompted field, holding label=command: '%s'" % prompt.field.text)
	prompt.submit("Peek=look $target")
	await settle()
	check(labels(row) == ["Flee", "Peek"] and app.commands.engine.core.buttons["Peek"] == "look $target",
		"a new label replaces the old button, `$` kept as written: %s %s" % [labels(row), app.commands.engine.core.buttons])
	row.ask_new()
	await settle()
	prompt.submit("Two=say a;say b")
	await settle()
	check(clicked(row, "Two") == ["say a", "say b"], "Add a button…: `;` stays the button's: %s" % [link.sent])
	row.open_menu("Two")
	row.choose(AliasButtons.REMOVE)
	await settle()
	check(not row.buttons.has("Two") and not FileAccess.get_file_as_string(ConfigTree.core_path(ROOT)).contains("Two"), "Remove")

	# Per character, the Core's as fallback; sections.
	var bn: Dictionary = app.profiles.create({"name": "Bn", "side": "free", "race": "man", "class": "warrior"})
	app.profiles_controller.apply_profile(bn)
	await settle()
	check(labels(row) == ["Flee", "Peek"], "a character with no buttons of its own has the Core's: %s" % [labels(row)])
	row.open_menu("Peek")
	row.choose(AliasButtons.MOVE_LEFT)
	await settle()
	var engine: CommandEngine = app.commands.engine
	check(labels(row) == ["Peek", "Flee"] and engine.core.buttons.keys() == ["Flee", "Peek"] and FileAccess.file_exists(ConfigTree.character_path(ROOT, "Bn")),
		"a change on the row while Bn plays goes to Bn's own set, a copy of the Core's: %s, core %s" % [labels(row), engine.core.buttons.keys()])
	typed("#button -char Kick=kick")
	row.open_menu("Kick")
	row.choose(AliasButtons.ADD_SECTION)
	await settle()
	check(prompt.visible and prompt.caption.text == "section:", "Add a section… asks for its name")
	prompt.submit("rings")
	await settle()
	row.ask_new()
	await settle()
	prompt.submit("Ring=wear ring")
	await settle()
	check(labels(row) == ["Peek", "Flee", "Kick", "|rings", "Ring"] and row.buttons["|rings"] is AliasButtons.Rule,
		"a section is a thin rule in the row, the next button after it: %s" % [labels(row)])
	var dots: int = row.get_children().filter(func(child: Node) -> bool: return child is Label).size()
	check(dots == 2, "a '·' between buttons of a section, none beside a rule: %d" % dots)
	check(FileAccess.get_file_as_string(ConfigTree.character_path(ROOT, "Bn")).contains("#button |rings\n#button Ring={wear ring}"), "kept in Bn's buttons-bn.txt")
	check(clicked(row, "Ring") == ["wear ring"] and (row.buttons["Ring"] as Button).get_theme_font_size("font_size") == HudStyle.TINY_SIZE,
		"a small button, its Command run")
	app.main_menu.keys_follow("Stranger")
	await settle()
	check(labels(row) == ["Flee", "Peek"], "another character has the Core's: %s" % [labels(row)])
	app.main_menu.keys_follow("Bn")
	await settle()

	# The window's Buttons tab.
	app.commands.open_dialog()
	await settle()
	var dialog: KeysDialog = app.commands.dialog
	dialog.tabs.current_tab = KeysDialog.TABS.find("buttons")
	await settle()
	var listed: Array = dialog.entries().map(func(entry: Array) -> String: return str(entry[0]))
	check(listed == ["Peek", "Flee", "Kick", "|rings", "Ring"], "the Keys and aliases window lists them in order: %s" % [listed])
	dialog.new_entry()
	check(dialog.new_button.text == "New button" and dialog.input_field.text.is_empty() and dialog.layer_picker.selected == 1
		and dialog.icon_picker.visible, "New button: empty fields, the character's profile, the icon picker")
	dialog.input_field.text = "Bash"
	dialog.command_field.text = "bash $target"
	dialog.icon_picker.select(dialog.icon_index("bash"))
	dialog.save_entry()
	await settle()
	check(row.buttons.has("Bash") and engine.character.buttons.get("Bash") == "bash $target" and engine.character.button_icons.get("Bash") == "bash",
		"and makes one, with its icon")
	var bash_button: Button = row.buttons.get("Bash")
	check(bash_button != null and bash_button.icon != null and bash_button.text == "Bash", "the icon drawn before the label")
	var bn_buttons: String = FileAccess.get_file_as_string(ConfigTree.character_path(ROOT, "Bn"))
	check(bn_buttons.contains("#button -icon bash Bash={bash $target}"), "kept in the character's file with -icon: %s" % bn_buttons)
	dialog.pick(dialog.entries().map(func(entry: Array) -> String: return str(entry[0])).find("Bash"))
	check(dialog.icon_picker.selected == dialog.icon_index("bash"), "picking it shows its icon in the picker")
	dialog.close()
	# An edit that renames it keeps the icon; -icon none takes it away; an icon not known leaves the label alone.
	app.commands.ask_button("Bash=bash $target", "-char")
	app.commands.prompt.submit("Smash=bash $target")
	await settle()
	check(engine.character.button_icons.get("Smash") == "bash" and not engine.character.buttons.has("Bash"), "a rename keeps the icon")
	typed("#button -char -icon none Smash=bash $target")
	typed("#button -char -icon nosuch Odd=look")
	await settle()
	check(not engine.character.button_icons.has("Smash") and (row.buttons["Smash"] as Button).icon == null
		and (row.buttons["Odd"] as Button).icon == null and (row.buttons["Odd"] as Button).text == "Odd", "-icon none, and an unknown icon, draw the label alone")
	var old_style := InputProfile.new()
	check(old_style.read_text("#button Flee={f}\n#button -icon flee Run=flee\n").is_empty() and old_style.buttons.get("Flee") == "f"
		and old_style.buttons.get("Run") == "flee" and old_style.button_icons.size() == 1 and old_style.button_icons.get("Run") == "flee", "an old line without -icon reads as ever, beside one with it")
	for entry: Array in AliasButtons.ICONS:
		check(AliasButtons.icon_texture(str(entry[0])) != null, "icon %s loads" % entry[0])

	check(app.hud.get("aliases") == null and app.hud.get("equip") == null, "the HUD stands no alias row, nor the equipment placeholders")

	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: alias buttons placed, run, ordered, edited, removed and kept per profile")
	end_test(1 if failed else 0)
