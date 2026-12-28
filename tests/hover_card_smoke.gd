# tier: fast
extends "res://tests/test_support.gd"

# The card of the figure under a resting pointer (HoverCard, src/runtime/hud/hover_card.gd; TODO 12.7). Synthetic, no map:
# a camera, a RoomChars fed Room.Chars by hand, the RoomOccupants that draws its two figures (a wolf and a
# player), a MobDatabase read from a small file of its own (never data/mobs/mobs.json, and never saved), a
# GroupState, and a Hud, which registers the card itself and whose card finds the figures and the group beside it.
# Time is the test's: the card's own _process() is off and step() is called with the seconds wanted, so nothing
# here waits on the clock.
#   - the lines (HoverCard.describe()): everything known of a creature in order, a creature nobody wrote about,
#     a player, one of the group; a field nobody knows is not there;
#   - rest: nothing before REST_SECONDS, the card after, with the creature's text; a pointer that keeps moving
#     never rests; the player's card on the other figure;
#   - put away at once: the pointer off the figure, a mouse button down, an interface control under the pointer, a
#     window of the Hud open, a menu open, the camera moving (and back only after SETTLE_SECONDS and a rest);
#   - Discovery mode leaves out what players wrote down;
#   - the card stays inside the window, and nothing of it takes the pointer: a click on it reaches what is under.
#
#   ./run.sh --headless --script tests/hover_card_smoke.gd

class CountingOccupants extends RoomOccupants:
	var asked: int = 0

	func figure_at(screen: Vector2, camera: Camera3D, reach: float = 42.0) -> int:
		asked += 1
		return super(screen, camera, reach)

var failed: bool = false
var chars: RoomChars
var db: MobDatabase
var group: GroupState
var occupants: RoomOccupants
var camera: Camera3D
var hud: Hud
var card: HoverCard
var presses: int = 0

## A file as tools/import_mobs.py writes it.
func imported_file() -> Dictionary:
	return {
		"about": "written by the importer",
		"schema": 2,
		"mobs": {
			"black wolf": {"names": ["A black wolf"], "room": ["A black wolf pads restlessly, looking for its next prey."],
				"sources": {
					"mobs.yml": [{"level": "6", "flags": ["bash"], "warning": "Hunts in packs!", "name_from": "the line's own mark"}],
					"wiki": [{"family": "Animals", "kind": "animal", "kind_code": "ANI", "level": "6", "ob": "GO", "db": "FA",
						"pb": "NO", "alignment": "Neutral", "attacks": "NORM", "defenses": "NORM ANI", "comments": "gnaw"}],
					"wiki:charmies": [{"level": "6", "notes": "good moves, poor defence"}],
				}},
		},
	}

## The pointer put at a point of the window, as the mouse would put it.
func point_at(canvas_point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * canvas_point
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await settle(1)

func button(canvas_point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = root.get_final_transform() * canvas_point
	event.global_position = event.position
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await settle(1)

## Where a figure is on screen: the middle of its body.
func screen_of(id: int) -> Vector2:
	return camera.unproject_position(occupants.view_of(id).global_position + Vector3(0.0, 1.0, 0.0))

## Steps the card `seconds` on, in frames of a tenth.
func pass_time(seconds: float) -> void:
	var left: float = seconds
	while left > 0.0001:
		card.step(minf(0.1, left))
		left -= 0.1

func texts(lines: Array[Dictionary]) -> String:
	var found: PackedStringArray = []
	for line: Dictionary in lines:
		found.append(str(line["text"]))
	return "\n".join(found)

func check_resting() -> void:
	var counting := occupants as CountingOccupants
	var started: int = Time.get_ticks_msec()
	await point_at(screen_of(1) + Vector2(2.0, 0.0))
	card.step(0.016)
	var asked: int = counting.asked
	for frame: int in range(200):
		card.step(0.016)
	var due: int = floori(float(Time.get_ticks_msec() - started) / 100.0)
	check(counting.asked - asked <= due and card.card.visible and card.shown_id == 1,
		"resting, the figure is picked again only as time passes: %d for %d" % [counting.asked - asked, due])
	var anchor: Vector3 = occupants.anchor
	var changes: Dictionary[String, Callable] = {
		"the room": func() -> void: occupants.anchor += Vector3(0.01, 0.0, 0.0),
		"a short time": func() -> void: OS.delay_msec(120),
	}
	for name: String in changes:
		card.step(0.016)
		asked = counting.asked
		changes[name].call()
		card.step(0.016)
		check(counting.asked > asked, "a change of %s picks again in the same frame" % name)
	occupants.anchor = anchor
	card.step(0.016)
	asked = counting.asked
	await point_at(screen_of(1))
	card.step(0.016)
	check(counting.asked > asked, "a change of the pointer picks again in the same frame")

func run() -> void:
	# -- The lines, from made-up records.
	var wolf: Dictionary = {"id": 1, "name": "a black wolf", "type": "npc", "position": "resting", "flags": PackedStringArray(["aggressive"])}
	var entry: Dictionary = {"met": true, "rooms": ["mume:1", "mume:2"], "first_seen": "2026-09-24", "flags": ["aggressive", "hidden"],
		"description": "A lean wolf, black from nose to tail. Its eyes follow you.\nIt is in good health.",
		"sources": imported_file()["mobs"]["black wolf"]["sources"]}
	var all: String = texts(HoverCard.describe(wolf, entry, {}, "Fighting you"))
	check(all == "\n".join(["A black wolf", "Fighting you", "Resting", "Flags: aggressive, hidden", "Level 6 · animal",
		"OB good · DB fair · PB none", "Alignment: Neutral", "Attacks: NORM", "Defences: NORM ANI", "Known for: bash",
		"Hunts in packs!", "Gnaw", "Good moves, poor defence", "A lean wolf, black from nose to tail.",
		"Met in 2 rooms, first on 2026-09-24", "Written down in a players' mob list, MUME wiki"]),
		"everything known of a creature, in order: %s" % all.c_escape())
	# FIX.454: the file name of a source only while the developer options are on.
	var developer_lines: String = texts(HoverCard.describe(wolf, entry, {}, "Fighting you", true, true))
	check(developer_lines.ends_with("Written down in mobs.yml, MUME wiki") and not all.contains("mobs.yml"),
		"a source's file name with Developer on only: %s" % developer_lines.get_slice("\n", developer_lines.count("\n")))
	var hidden_words: String = texts(HoverCard.describe(wolf, entry, {}, "", false))
	check(hidden_words == "\n".join(["A black wolf", "Resting", "Flags: aggressive, hidden", "A lean wolf, black from nose to tail.",
		"Met in 2 rooms, first on 2026-09-24"]), "in Discovery mode what players wrote down is left out: %s" % hidden_words.c_escape())
	var bare: String = texts(HoverCard.describe({"id": 2, "name": "a shy vole", "type": "npc"}, {"met": true, "rooms": ["mume:1"],
		"first_seen": "2026-10-01"}, {}))
	check(bare == "A shy vole\nMet in 1 room, first on 2026-10-01", "a creature nobody wrote about: its name and when it was met: %s" % bare.c_escape())
	check(texts(HoverCard.describe({"id": 2, "name": "a shy vole"}, {}, {})) == "A shy vole", "one not even met: its name")
	var only_name: String = texts(HoverCard.describe({"id": 2, "name": "an old man", "type": "npc"}, {"met": false,
		"sources": {"mobs.yml": [{"name_from": "guessed from the line", "trophy": "An old man"}]}}, {}))
	check(only_name == "An old man", "a source that gave nothing shown is not named: %s" % only_name.c_escape())
	var smob: String = texts(HoverCard.describe({"id": 2, "name": "the wight captain", "type": "npc"}, {"met": false, "sources":
		{"wiki:super mobs": [{"level": "Legend buffer and a legend mage; " + "more of the same ".repeat(12), "loads": "A black blade."}]}}, {}))
	check(smob.begins_with("The wight captain\nNeeds: Legend buffer and a legend mage;") and smob.contains("…\nLoads: A black blade.\nWritten down in MUME wiki"),
		"a level that is a sentence is a note, cut short: %s" % smob.c_escape())
	var gandalf: Dictionary = {"id": 3, "name": "*Gandalf*", "type": "ally", "position": "standing", "weapon": "an oaken staff"}
	var player: String = texts(HoverCard.describe(gandalf, {}, {}))
	check(player == "Gandalf\nPlayer, an ally\nHolds an oaken staff", "a player: the name and what the session knows: %s" % player.c_escape())
	var member: Dictionary = {"id": 9, "name": "Gandalf", "label": "Grey", "hp": 40.0, "maxhp": 100.0, "hp-string": "Hurt",
		"mana": 90.0, "maxmana": 100.0, "mana-string": "Burning"}
	var grouped: String = texts(HoverCard.describe(gandalf, {}, member, "Fighting a black wolf"))
	check(grouped == "Gandalf\nPlayer, an ally\nFighting a black wolf\nHolds an oaken staff\nIn your group, labelled \"grey\"\nHealth hurt · mana burning",
		"one of the group: the label and the pools' words: %s" % grouped.c_escape())
	check(HoverCard.fighting_words({"fighting": 1.0}, null) == "Fighting" and HoverCard.fighting_words({"fighting": null}, null) == ""
		and HoverCard.fighting_words({}, null) == "", "whom it fights: an id nobody has, nobody")

	# -- The scene.
	var path: String = "user://hover_card_smoke_%d.json" % OS.get_process_id()
	var handle := FileAccess.open(path, FileAccess.WRITE)
	handle.store_string(JSON.stringify(imported_file(), " ", true) + "\n")
	handle.close()
	var host := Node3D.new()
	host.name = "Host"
	root.add_child(host)
	camera = Camera3D.new()
	host.add_child(camera)
	camera.position = Vector3(0.0, 9.0, 12.0)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	chars = RoomChars.new()
	host.add_child(chars)
	db = MobDatabase.new()
	db.persist = false
	check(db.load_file(path), "the test's own database is read")
	host.add_child(db)
	db.listen(chars)
	db.room = "mume:123"
	group = GroupState.new()
	host.add_child(group)
	occupants = CountingOccupants.new()
	host.add_child(occupants)
	occupants.bind(chars)
	occupants.database = db
	# What is under the Hud's layers: a button the size of the window, standing for the world's clicks.
	var under := CanvasLayer.new()
	under.layer = 0
	host.add_child(under)
	var world := Button.new()
	world.name = "World"
	world.flat = true
	world.set_anchors_preset(Control.PRESET_FULL_RECT)
	world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.pressed.connect(func() -> void: presses += 1)
	under.add_child(world)
	hud = Hud.new()
	host.add_child(hud)
	var panel := MobPanel.new()
	hud.add_side_panel(panel)
	await settle(2)
	card = hud.popup_layer.get_node_or_null("HoverCard") as HoverCard if hud.popup_layer != null else null
	check(card != null, "the Hud registers the card on its popup layer")
	if card == null:
		end_test(1)
		return
	card.set_process(false)
	chars.receive("Room.Chars.Set", [
		{"id": 1, "name": "a black wolf", "type": "npc", "position": "resting", "flags": ["aggressive"]},
		{"id": 3, "name": "*Gandalf*", "type": "ally", "weapon": "an oaken staff"},
	])
	group.receive("Group.Set", [{"id": 8, "name": "Frodo", "type": "you"}, member])
	await settle(3)
	check(occupants.view_of(1) != null and occupants.view_of(3) != null, "the two figures stand in the room")
	var bounds: Rect2 = root.get_visible_rect()
	var wolf_at: Vector2 = screen_of(1)
	var gandalf_at: Vector2 = screen_of(3)
	check(bounds.has_point(wolf_at) and bounds.has_point(gandalf_at) and wolf_at.distance_to(gandalf_at) > 90.0,
		"both are in view and apart: %s, %s" % [str(wolf_at), str(gandalf_at)])
	var empty: Vector2 = Vector2(bounds.size.x * 0.5, 40.0)
	check(occupants.figure_at(empty, camera) < 0, "(a point of the window with nobody under it)")

	# -- Rest.
	card.step(0.1)
	check(card.occupants == occupants and card.group == group, "the card finds the figures and the group beside the Hud")
	pass_time(1.0)
	await point_at(wolf_at)
	check(root.get_mouse_position().distance_to(wolf_at) < 1.0, "(the pointer is where the test put it: %s)" % str(root.get_mouse_position()))
	card.step(0.1)
	card.step(0.1)
	check(not card.card.visible and card.text() == "", "nothing at once")
	pass_time(0.2)
	check(not card.card.visible, "nothing before the rest is over (0.3 s of %.2f)" % HoverCard.REST_SECONDS)
	pass_time(0.1)
	check(card.card.visible and card.shown_id == 1, "the card after the rest")
	var said: String = card.text()
	check(said.begins_with("A black wolf\nResting\nFlags: aggressive\nLevel 6 · animal\nOB good · DB fair · PB none\n")
		and said.ends_with("Met in 1 room, first on %s\nWritten down in a players' mob list, MUME wiki" % JsonStore.today()),
		"it says what is known of the wolf: %s" % said.c_escape())
	check(Rect2(Vector2.ZERO, bounds.size).encloses(Rect2(card.card.position, card.card.size))
		and not Rect2(card.card.position, card.card.size).has_point(wolf_at), "beside the pointer, inside the window: %s" % str(card.card.position))
	# What it is doing changes under the card.
	chars.receive("Room.Chars.Update", {"id": 1, "fighting": "you", "position": "fighting"})
	pass_time(0.3)
	check(card.card.visible and card.text().begins_with("A black wolf\nFighting you\nFlags: aggressive"), "the card follows what the figure does: %s"
		% card.text().get_slice("\n", 1))

	# -- The pointer leaves.
	await point_at(empty)
	card.step(0.016)
	check(not card.card.visible and card.shown_id == -1, "put away at once when the pointer leaves the figure")
	pass_time(1.0)
	check(not card.card.visible, "and nothing over empty ground, however long")
	# A pointer that keeps moving over the figure never rests.
	for i: int in range(8):
		await point_at(wolf_at + Vector2(float(i % 2) * 6.0 - 3.0, 0.0))
		card.step(0.1)
	check(not card.card.visible, "a pointer that keeps moving does not rest")
	pass_time(0.4)
	check(card.card.visible and card.shown_id == 1, "and rests once it stops")
	# A small move on the same figure keeps the card, beside the pointer.
	await point_at(wolf_at + Vector2(5.0, 0.0))
	card.step(0.016)
	check(card.card.visible and card.shown_id == 1, "a move on the same figure keeps the card")

	# -- The player.
	await point_at(gandalf_at)
	card.step(0.016)
	check(not card.card.visible, "another figure: the wolf's card is put away")
	pass_time(0.5)
	check(card.card.visible and card.shown_id == 3 and card.text() == "Gandalf\nPlayer, an ally\nHolds an oaken staff\nIn your group, labelled \"grey\"\nHealth hurt · mana burning",
		"the player's card: %s" % card.text().c_escape())

	# -- A mouse button down.
	await button(gandalf_at, true)
	check(not card.card.visible, "put away at once by a mouse button going down")
	pass_time(1.0)
	check(not card.card.visible, "and not back while the button is held")
	await button(gandalf_at, false)
	pass_time(0.5)
	check(card.card.visible and card.shown_id == 3, "back after the release and a rest")

	# -- The camera moving.
	camera.position += Vector3(0.05, 0.0, 0.0)
	camera.look_at(Vector3.ZERO)
	await point_at(screen_of(3))
	card.step(0.016)
	check(not card.card.visible, "put away at once when the camera moves")
	pass_time(0.2)
	check(not card.card.visible, "still away before the camera has settled")
	camera.fov += 2.0
	await point_at(screen_of(3))
	pass_time(0.2)
	check(not card.card.visible, "a zoom is a move too")
	await point_at(screen_of(3))
	pass_time(0.2)
	check(not card.card.visible, "nothing before the camera has settled and the pointer rested")
	pass_time(0.6)
	check(card.card.visible and card.shown_id == 3, "back once it has")

	# -- An interface control under the pointer.
	var chrome := Button.new()
	chrome.name = "Chrome"
	chrome.text = "A button of the interface"
	hud.base.add_child(chrome)
	chrome.position = screen_of(3) - Vector2(30.0, 30.0)
	chrome.size = Vector2(60.0, 60.0)
	await settle(2)
	await point_at(screen_of(3) + Vector2(2.0, 0.0))
	card.step(0.016)
	check(root.gui_get_hovered_control() == chrome, "(the pointer is over the control)")
	check(not card.card.visible, "put away when an interface control is under the pointer")
	pass_time(1.0)
	check(not card.card.visible, "and not back while it is")
	chrome.free()
	await point_at(screen_of(3))
	pass_time(0.6)
	check(card.card.visible, "back when the control is gone")

	# -- A window of the Hud open.
	var window := PanelContainer.new()
	window.name = "SomeWindow"
	window.custom_minimum_size = Vector2(80.0, 60.0)
	window.visible = false
	HudStyle.window_ground(window, 8.0)
	hud.add_popup(window, false)
	await settle(1)
	pass_time(0.2)
	check(card.card.visible, "a window that is not open changes nothing")
	window.visible = true
	await settle(1)
	card.step(0.016)
	check(not card.card.visible, "put away while a window of the Hud is open, wherever the pointer is")
	pass_time(1.0)
	check(not card.card.visible, "and not back while it is open")
	window.visible = false
	await settle(1)
	pass_time(0.6)
	check(card.card.visible, "back when it is shut")
	# -- A menu open.
	var menu := PopupMenu.new()
	menu.add_item("An entry")
	host.add_child(menu)
	menu.popup(Rect2i(Vector2i(20, 20), Vector2i(120, 40)))
	await settle(2)
	card.step(0.016)
	check(not card.card.visible, "put away while a menu is open")
	menu.hide()
	menu.free()
	await settle(2)
	await point_at(screen_of(3))
	pass_time(0.6)
	check(card.card.visible, "back when the menu is shut")

	# -- Discovery mode.
	panel.discovery_mode = true
	await point_at(screen_of(1))
	pass_time(0.6)
	check(card.card.visible and card.shown_id == 1 and not card.text().contains("Level") and not card.text().contains("Written down")
		and card.text().begins_with("A black wolf\nFighting you"), "in Discovery mode the wolf's card leaves out what players wrote: %s"
		% card.text().c_escape())
	panel.discovery_mode = false
	pass_time(0.3)
	check(card.text().contains("Level 6 · animal"), "and has it again with Discovery mode off")

	# -- Never in the pointer's way.
	var all_ignore: bool = card.mouse_filter == Control.MOUSE_FILTER_IGNORE
	for control: Node in card.find_children("*", "Control", true, false):
		all_ignore = all_ignore and (control as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE
	check(all_ignore, "every control of the card ignores the mouse")
	world.mouse_filter = Control.MOUSE_FILTER_STOP
	var on_card: Vector2 = card.card.position + card.card.size * 0.5
	check(card.card.visible and Rect2(card.card.position, card.card.size).has_point(on_card), "(the card is up, and the click goes on it)")
	await button(on_card, true)
	await button(on_card, false)
	check(presses == 1, "a click on the card reaches what is under it (%d)" % presses)
	world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The corners: the card stays inside the window.
	for corner: Vector2 in [Vector2.ZERO, Vector2(bounds.size.x, 0.0), Vector2(0.0, bounds.size.y), bounds.size,
			bounds.size - Vector2(40.0, 30.0)]:
		card.place(corner, bounds)
		check(bounds.grow(0.01).encloses(Rect2(card.card.position, card.card.size)), "with the pointer at %s the card is inside the window: %s"
			% [str(corner), str(Rect2(card.card.position, card.card.size))])

	await check_resting()

	# -- The room emptied under the card.
	await point_at(screen_of(1))
	pass_time(0.6)
	check(card.card.visible, "(the card is up)")
	chars.receive("Room.Chars.Set", [])
	await settle(2)
	card.step(0.016)
	check(not card.card.visible and card.text() == "", "the figure gone, so is its card")
	check(not db.dirty or not db.persist, "(the database is never saved from here)")
	host.queue_free()
	await settle(2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	end_test(1 if failed else 0)
