# tier: fast
extends "res://tests/test_support.gd"

# A key that cycles through a list (FEAT.478 slice 2, KeyCycles; facts row input.cycle). The user, 2026-12-03:
# "Holding CTRL and then pressing T cycles through the modes. Ctrl + T both released switches between the world and
# previous or "selected" mode." Held here, through KeyPresses with made-up key events:
#   - a quick tap of the chord toggles between the current option and the last other one chosen;
#   - holding the modifier and tapping the key again steps through the whole list, the strip showing it with the
#     candidate marked; letting the modifier go commits it, and the option left becomes the toggle's partner;
#   - Escape while the strip shows cancels; a cut-off (the keyboard taken) chooses nothing;
#   - a choice is applied by the list's owner's command, never by the cycle; a list no setting owns is refused;
#   - the shipped lists (view, mood, cast, alert) are laid and the HUD's settings own them; Ctrl+L is `#cycle view`, Ctrl+H `#cycle mood`, Ctrl+J `#cycle cast`;
#   - the keys window warns on a key a combo turns to on-release, on its row and at the top of the Combos.
#
#   ./run.sh --headless --script tests/key_cycles_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

static func down(chord: String) -> InputEventKey:
	return InputBindings.parse_chord(chord).event()

static func up(chord: String) -> InputEventKey:
	var made: InputEventKey = InputBindings.parse_chord(chord).event()
	made.pressed = false
	return made

static func commands_of(runs: Variant) -> Array[String]:
	var out: Array[String] = []
	for entry: Dictionary in (runs["run"] if runs is Dictionary else runs):
		out.append(str(entry["command"]))
	return out

func resolver_of(lines: String) -> InputBindings:
	var layer := InputProfile.new()
	var errors: PackedStringArray = layer.read_text(lines, "pure")
	check(errors.is_empty(), "the bindings read: %s" % [errors])
	var resolver := InputBindings.new()
	resolver.lay_one(layer)
	return resolver

func run() -> void:
	cycling()
	await strip_and_owners()
	await keys_window()
	if not failed:
		print("PASS: a tap toggles the last two, a held modifier steps (the strip marks the candidate) and its release commits"
			+ " through the owner's command; Escape and a cut-off choose nothing; the shipped lists are owned by their settings;"
			+ " the keys window warns on keys a combo turns to on-release")
	end_test(1 if failed else 0)

func cycling() -> void:
	var resolver: InputBindings = resolver_of("#list view=world, log, transcript\n#bind Ctrl+T=#cycle view\n#bind T=#cycle orphan\n#list orphan=a, b\n")
	check(resolver.cycles.lists.get("view") == PackedStringArray(["world", "log", "transcript"]), "a #list is laid as its options")
	var now: Array[String] = ["world"]
	resolver.cycles.own("view", func() -> String: return now[0], func(option: String) -> String: return "#mode " + option)
	var presses := KeyPresses.new(resolver)
	var play: String = InputBindings.PLAY
	var shown: Array = []
	resolver.cycles.shown.connect(func(_n: String, _o: PackedStringArray, candidate: String) -> void: shown.append(candidate))
	# A tap: Ctrl down, T down, T up, Ctrl up.
	presses.press(down("Ctrl"), play)
	var pressed: Dictionary = presses.press(down("Ctrl+T"), play)
	check(pressed["taken"] == true and commands_of(pressed).is_empty(), "Ctrl+T's press is taken and runs nothing yet")
	check(commands_of(presses.release(up("Ctrl+T"))).is_empty(), "T let go with Ctrl held: nothing yet")
	var ran: Array[String] = commands_of(presses.release(up("Ctrl")))
	check(ran == ["#mode log"], "Ctrl let go: the tap toggles to the next option, through the owner's command: %s" % [ran])
	check(shown.is_empty(), "a tap shows no strip")
	now[0] = "log"
	presses.press(down("Ctrl+T"), play)
	presses.release(up("Ctrl+T"))
	ran = commands_of(presses.release(up("Ctrl")))
	check(ran == ["#mode world"], "a second tap toggles back to the option it left: %s" % [ran])
	now[0] = "world"
	# Held: Ctrl down, T, T, Ctrl up: steps past the partner to the third.
	presses.press(down("Ctrl+T"), play)
	presses.release(up("Ctrl+T"))
	presses.press(down("Ctrl+T"), play)
	check(resolver.cycles.showing() and shown == ["transcript"], "a second tap with Ctrl held steps, and the strip shows the candidate: %s" % [shown])
	presses.release(up("Ctrl+T"))
	ran = commands_of(presses.release(up("Ctrl")))
	check(ran == ["#mode transcript"] and not resolver.cycles.showing(), "Ctrl let go commits the candidate: %s" % [ran])
	now[0] = "transcript"
	presses.press(down("Ctrl+T"), play)
	presses.release(up("Ctrl+T"))
	ran = commands_of(presses.release(up("Ctrl")))
	check(ran == ["#mode world"], "the option the step left is the toggle's partner now: %s" % [ran])
	now[0] = "world"
	# Escape while the strip shows: nothing chosen.
	presses.press(down("Ctrl+T"), play)
	presses.press(down("Ctrl+T"), play)
	var escaped: Dictionary = presses.press(down("Ctrl+Escape"), play)
	check(escaped["taken"] == true and not resolver.cycles.showing(), "Escape while the strip shows takes the key and hides the strip")
	presses.release(up("Ctrl+T"))
	check(commands_of(presses.release(up("Ctrl"))).is_empty(), "and Ctrl's release then chooses nothing")
	# A cut-off chooses nothing.
	presses.press(down("Ctrl+T"), play)
	presses.press(down("Ctrl+T"), play)
	check(commands_of(presses.cancel()).is_empty() and not resolver.cycles.showing(), "the keyboard taken away: nothing chosen, the strip gone")
	# A list no setting owns: the binding goes on to the runner, which says why.
	check(commands_of(presses.press(down("T"), play)) == ["#cycle orphan"] and not resolver.cycles.refusal("orphan").is_empty(),
		"a list no setting owns is refused (the runner says why)")
	presses.cancel()

func strip_and_owners() -> void:
	var hud := Hud.new()
	root.add_child(hud)
	await process_frame
	await process_frame
	var cycles: KeyCycles = hud.bindings.cycles
	for list_name: String in ["view", "mood", "cast", "alert"]:
		check(cycles.lists.has(list_name) and cycles.lists[list_name].size() >= 2, "the shipped list %s is laid" % list_name)
	check(cycles.lists["view"] == PackedStringArray(["log", "transcript"]), "the shipped view list holds the two views: %s" % [cycles.lists["view"]])
	for list_name: String in ["mood", "cast", "alert"]:
		check(cycles.owned(list_name), "the HUD's setting owns %s" % list_name)
	check(hud.bindings.hints("#cycle alert").is_empty(), "alert ships with no key")
	check(hud.bindings.hints("#cycle mood") == PackedStringArray(["Ctrl+H"]), "Ctrl+H is #cycle mood: %s" % [hud.bindings.hints("#cycle mood")])
	check(hud.bindings.hints("#cycle cast") == PackedStringArray(["Ctrl+J"]), "Ctrl+J is #cycle cast: %s" % [hud.bindings.hints("#cycle cast")])
	check(hud.bindings.hints("#cycle view") == PackedStringArray(["Ctrl+L"]), "Ctrl+L is #cycle view: %s" % [hud.bindings.hints("#cycle view")])
	# The mood, unknown yet: steps from the first; the owner applies it through #change (MUME's own command).
	check(cycles.press("mood", [KEY_CTRL], KEY_H).is_empty(), "the mood cycles")
	check(cycles.press("mood", [KEY_CTRL], KEY_H).is_empty() and hud.cycle_strip.visible, "a step shows the strip")
	var strip: CycleStrip = hud.cycle_strip
	check(strip.candidate() == str(cycles.session["candidate"]) and strip.row.get_child_count() == cycles.lists["mood"].size(),
		"the strip shows every option, the candidate marked: %s" % strip.candidate())
	var beside: Rect2 = hud.mode_row.row_rect()
	await process_frame
	if beside.has_area():
		var rect: Rect2 = strip.get_global_rect()
		check(rect.end.y <= beside.position.y + 0.5 and absf(rect.end.x - beside.end.x) < 1.0,
			"the strip stands over the mode row, at its right: %s over %s" % [rect, beside])
	var ran: Array[String] = cycles.release(KEY_CTRL)
	check(ran.size() == 1 and ran[0].begins_with("#change mood ") and not strip.visible, "the commit is the owner's #change and the strip goes: %s" % [ran])
	hud.grip.free()
	hud.queue_free()
	await process_frame

func keys_window() -> void:
	var resolver: InputBindings = resolver_of("#bind W=north\n#bind E=up\n#bind D=east\n#bind W+E=wield pounding\n")
	var turned: Array[Dictionary] = resolver.on_release_keys()
	var inputs: Array = turned.map(func(entry: Dictionary) -> String: return str(entry["input"]))
	check(inputs == ["W", "E"] and turned[0]["combo"] == "W+E", "W and E turn to on-release, D not: %s" % [inputs])
	var dialog := KeysDialog.new()
	root.add_child(dialog)
	await process_frame
	var engine := CommandEngine.new()
	engine.shipped.append(resolver_layer("#bind W=north\n#bind E=up\n#bind D=east\n#bind W+E=wield pounding\n"))
	dialog.engine = engine
	dialog.bindings = resolver
	dialog.refresh()
	var words: PackedStringArray = []
	var item: TreeItem = dialog.list.get_root()
	while item != null:
		words.append(item.get_text(0))
		item = item.get_next_in_tree()
	var joined: String = "\n".join(words)
	check(joined.contains("W now runs on release: W+E uses it") and joined.contains("E now runs on release: W+E uses it"),
		"each key's row says it runs on release now: %s" % [words])
	check(joined.contains("Combos") and joined.contains("Run on release now, as a combo uses them: W, E")
		and not joined.contains("D now runs"), "the Combos head lists them all, and no other key")
	dialog.queue_free()
	await process_frame

func resolver_layer(lines: String) -> InputProfile:
	var layer := InputProfile.new()
	layer.name = "default"
	layer.read_text(lines, "pure")
	return layer
