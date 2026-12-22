# tier: fast
extends "res://tests/test_support.gd"

# The skill and spell slots as Bindings of the input layer (8.11), in the explorer with no map:
#   - every cell shows the key its `#slot N` is bound to in its corner, an empty cell too, and a rebinding shows there;
#   - the Keys and aliases window lists a slot's key with the command it runs, and moving the key in the window
#     unbinds the old one; #bind does the same by hand;
#   - `#slot N SKILL` puts a skill in a slot as the skills panel's picker does, and the key bound to `#slot N` (a
#     real key event through the resolver) presses it.
#
#   ./run.sh --headless --script tests/slot_bindings_smoke.gd

var ROOT: String = "user://slot_bindings_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func press(chord: String) -> void:
	var down: InputEventKey = InputBindings.parse_chord(chord).event()
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

func typed(line: String) -> void:
	app.console.submit(line)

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
	app.main_menu.load_key_layers()
	var keys: InputBindings = app.hud.bindings
	var sent: Array[String] = []
	var playing: Callable = func() -> bool: return true
	var send: Callable = func(command: String) -> bool:
		sent.append(command)
		return true
	var known := KnownSkills.new()
	app.hud.add_child(known)
	var skills: ActionButtons = app.hud.skill_buttons
	for row: ActionButtons in [skills, app.hud.spell_buttons]:
		row.bind(app.combat.targets, send, SessionGate.playing_when(playing))
		row.bind_skills(known)
	var fight: FightKeys = app.hud.fight_keys()
	fight.bind(keys, null, null, skills, app.hud.spell_buttons, app.combat.targets, SessionGate.playing_when(playing))
	await settle()

	for number: int in range(1, FightKeys.last_slot(fight.rows) + 1):
		check(keys.chords_of(FightKeys.slot_command(number)).is_empty(), "slot %d ships with no key" % number)
	skills.refresh()
	check(skills.empties.all(func(empty: Button) -> bool: return (empty.get_node("Face") as ActionButtons.Face).hint.is_empty()),
		"and an empty cell shows none")
	typed("#bind 1=#slot 1")
	typed("#bind F2=#slot 2")
	await settle()

	# A skill put on a slot, as the picker puts it.
	# Every cell emptied by its place: since FIX.238 (0b822183d) put(place, "") empties that very cell in cells mode
	# and no longer shifts the later ones down.
	for place: int in range(skills.places):
		skills.put(place, "")
	typed("#slot 1 bandage")
	await settle()
	var first: Array = fight.slot_entry(1)
	check(not first.is_empty() and str((first[1] as Dictionary)["name"]) == "bandage", "#slot 1 bandage puts it in the first cell")
	sent.clear()
	await press("1")
	check(sent == ["bandage"], "and its key uses it: %s" % [sent])

	# The key on the cell.
	skills.refresh()
	var face: ActionButtons.Face = skills.faces[skills.place_named("bandage")]
	check(face.corner and face.hint == "1", "the cell shows its slot's key in the corner: '%s'" % face.hint)
	var empty_face: ActionButtons.Face = skills.empties[0].get_node("Face")
	check(empty_face.hint == "F2", "an empty cell shows its slot's key too: '%s'" % empty_face.hint)

	# The Keys and aliases window.
	typed("#unbind F5")
	await settle()
	app.commands.open_dialog()
	await settle()
	var dialog: KeysDialog = app.commands.dialog
	var rows: Array[Array] = dialog.entries()
	var slot_one: Array = rows.filter(func(row: Array) -> bool: return str(row[0]) == "1")
	check(not slot_one.is_empty() and str(slot_one[0][2]) == "#slot 1", "the window lists slot 1's key with its command: %s" % [slot_one])
	var gone: Array = rows.filter(func(row: Array) -> bool: return str(row[0]) == "F5" and not str(row[2]).is_empty())
	check(gone.is_empty(), "a key unbound runs nothing in the list: %s" % [gone])
	# Move slot 2's F2 to Ctrl+2 in the window.
	dialog.pick(dialog.entries().map(func(row: Array) -> String: return str(row[0])).find("F2"))
	dialog.input_field.text = "Ctrl+2"
	dialog.save_entry()
	await settle()
	var second: PackedStringArray = keys.hints("#slot 2")
	check(second.has("Ctrl+2") and not second.has("F2"), "a slot's key moved in the window: the new one added, the old one gone: %s" % [second])
	check(keys.command_for(InputBindings.PLAY, InputBindings.parse_chord("F2").event()).is_empty(), "F2 is free now")
	dialog.close()
	# By hand.
	typed("#bind Shift+1=#slot 1")
	await settle()
	check(keys.hints("#slot 1").has("Shift+1"), "#bind adds a key to a slot")
	typed("#unbind 1")
	await settle()
	skills.refresh()
	check(skills.faces[skills.place_named("bandage")].hint == keys.hint("#slot 1") and not skills.faces[skills.place_named("bandage")].hint.is_empty(),
		"and the cell shows the key it has now: '%s'" % skills.faces[skills.place_named("bandage")].hint)

	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: the slots are Bindings: none shipped, keys on cells, the window, #bind and #slot")
	end_test(1 if failed else 0)
