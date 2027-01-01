# tier: fast
extends "res://tests/test_support.gd"

# FEAT.24's interim step, synthetic: the ground's loot rows (LootRows), the loot dialog (LootDialog) on its own, and
# the loot pictures, the dialog and the right click in the world scene on a small catalogue made here, fed
# MMapper.Room.Contents by hand through a link that records what would have been sent.
#
# The rows: one per kind of loose thing, containers left out, identical names counted together, the target MUME's
# numbered keyword ("2.sword") and none where MMapper gave no name; herbs told apart; the prominence rule (Faine's
# lists' first rows first, then his other rows, then things known otherwise, then things of a kind, MUME's order
# between equals) and the cap of pictures per marker; a container's listing's rows (`get ring 2.corpse`). The dialog:
# a row per thing with its count, Grab all and a row's click asking the take, the row marked "taking…" and not taken
# off, the item card as a row's tooltip, Close. In the world: the heap and the herb patch only with such things lying
# there, at most five pictures over each, each with its short name, about ICON_PIXELS high on screen and inside the
# window; nothing in a dark room; a left click on a picture or on the heap opens the dialog in Hud.dialog_region(),
# clear of the room info panel, top of DialogStack, closed by Escape; a row's click sends `get 2.sword` and Grab all
# `get all`; the right click on a picture sends `examine 2.sword` (the shipped `play:Right on item`, #examine, FEAT.125)
# and on a picture with no sure word sends nothing; the double left click on a picture sends `get 2.sword` (`play:Double
# Left on item`, #take) and on one with no sure word puts `get torch` on the command line; the pointer resting on a
# picture shows the item card. FEAT.433: a take is pending in the receipt beside Grab all, which waits meanwhile; the next
# listing settles it as done, partial (the rows left marked) or refused; no answer is given up; an empty list is a line.
#
#   ./run.sh --headless --script tests/loot_dialog_smoke.gd

const InventoryScript = preload("res://src/runtime/hud/inventory.gd")

class CountingView extends GroundItemsView:
	var asked: int = 0

	func loot_at(point: Vector2, camera: Camera3D) -> Dictionary:
		asked += 1
		return super(point, camera)

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

## An object as MMapper.Room.Contents lists it.
static func thing(index: int, line: String, name: Variant = null, count: int = 1, keyword: Variant = null) -> Dictionary:
	return {"index": index, "line": line, "name": name, "count": count, "container": keyword != null, "keyword": keyword,
		"target": keyword, "state": {"open": null, "locked": null, "pickproof": null, "empty": null, "known": 0}}

static func typed(objects: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for object: Variant in objects:
		result.append(object)
	return result

static func names_of(rows: Array[Dictionary]) -> PackedStringArray:
	var names: PackedStringArray = []
	for row: Dictionary in rows:
		names.append(str(row["name"]))
	return names

func run() -> void:
	coin_checks()
	rows_alone()
	grouped_ground()
	get_all_takes()
	dialog_alone()
	await in_the_game()
	end_test(1 if failed else 0)

func coin_checks() -> void:
	var coins := CoinLoot.new()
	coins.clock = SessionClock.frozen_at(100.0)
	var before: Dictionary = {"serverId": 1, "snapshotId": "before", "seen": true, "entered": true, "objects": []}
	var xp: Dictionary = {"kind": Protocol.COMBAT_KIND_EXPERIENCE}
	var death: Dictionary = {"kind": Protocol.COMBAT_KIND_DEATH, "actor": "A rooster"}
	var mob: Dictionary = {"name": "rooster", "type": "npc"}
	var corpse: Dictionary = thing(0, "The corpse of a rooster is lying here.", null, 1, "corpse")
	coins.receive(Protocol.ROOM_INFO, {"id": 1})
	coins.receive(Protocol.MMAPPER_ROOM_CONTENTS, before)
	check(not coins.enabled, "coin looting starts off")
	coins.configure("on")
	coins.combat(xp)
	coins.removed(7, mob)
	coins.combat(death)
	coins.combat(death)
	check(coins.eligible(), "duplicate kill leaves one request")
	coins.begin_look()
	coins.listing(before.merged({"snapshotId": "after", "objects": [corpse]}, true))
	check(coins.command == "get coins corpse", "fresh matching corpse")
	coins.cancel()
	check(not coins.eligible() and coins.command.is_empty(), "consumed kill cannot loot twice")
	coins.listing(before)
	coins.combat(xp)
	coins.removed(7, {"name": "rooster", "type": "pc"})
	coins.combat(death)
	check(not coins.eligible(), "player removal never authorizes loot")
	coins.combat(xp)
	coins.clock.set_to(105.0)
	coins.removed(7, mob)
	coins.combat(death)
	check(not coins.eligible(), "old XP ignored")
	coins.combat(xp)
	coins.combat(death)
	coins.removed(7, mob)
	coins.begin_look()
	coins.listing(before.merged({"snapshotId": "two", "objects": [corpse, corpse]}, true))
	check(not coins.eligible() and coins.command.is_empty(), "ambiguous corpses")
	coins.listing(before)
	coins.combat(xp)
	coins.combat({"kind": Protocol.COMBAT_KIND_DEATH, "actor": "A wight", "detail": "disappeared"})
	coins.removed(8, {"name": "wight", "type": "npc"})
	coins.begin_look()
	var pile: Dictionary = thing(0, "Some coins lie here.", "some coins", 1, "coins")
	pile.container = false
	coins.listing(before.merged({"snapshotId": "loose", "objects": [pile]}, true))
	check(coins.command == "get coins", "disappearing mob leaves loose coins")
	coins.receive(Protocol.ROOM_INFO, {"id": 2})
	check(not coins.eligible() and coins.command.is_empty(), "moving cancels loot")
	coins.receive(Protocol.ROOM_INFO, {"id": 1})
	coins.listing(before)
	coins.combat(xp)
	coins.combat(death)
	coins.removed(7, mob)
	coins.begin_look()
	coins.clock.set_to(111.0)
	coins.listing(before.merged({"snapshotId": "late", "objects": [corpse]}, true))
	check(not coins.eligible() and coins.command.is_empty(), "ignore a delayed look")
	coins.reset()
	check(not coins.enabled, "disconnect forgets opt-in")

## The rows from what is handed in alone.
func rows_alone() -> void:
	var loot := LootRows.new(SessionReaders.new().classifier())
	check(loot.faine_row("black sword") == 0 and loot.faine_row("great black scimitar") == 0 and loot.faine_row("dragonhelm") == 0,
		"Faine's first rows: the Black Sword heads the slashing weapons, the scimitar the two-handed, the dragonhelm the helmets")
	check(loot.faine_row("tower shield") == 0 and loot.faine_row("no such thing") == -1, "the shields' list too; an unlisted name has no row")
	# FIX.349: things MUME lets nobody take are fixtures (the item data's rule), flagged on their row; real loot is not.
	for fixture: String in ["a bulletin board", "a mailbox", "a chessboard", "a stone sarcophagus", "a marble fountain", "a large stone fireplace"]:
		check(bool(loot.make_row(fixture, 1, true).get("fixture", false)), "a fixture is flagged: " + fixture)
	# FIX.349: a room object that stays (a board, snow on the ground: data/items/room_objects.json, or a fixture by name) is no loot row.
	var staying: Array[Dictionary] = typed([thing(0, "A large bulletin board, entitled \"Board of the Free Peoples\", is mounted here.", "a large bulletin board"),
		thing(1, "There is some snow on the ground.", null), thing(2, "A short sword lies here.", "a short sword"), thing(3, "A marble fountain stands here.", "a marble fountain")])
	check(names_of(loot.from_objects(staying)) == PackedStringArray(["a short sword"]), "only what can be taken is a loot row: %s" % [names_of(loot.from_objects(staying))])
	var ground := GroundItems.new()
	ground.fixed = FixedObjects.new()
	ground.take_contents(staying)
	check(ground.pile_items() == PackedStringArray(["a short sword"]) and ground.items.size() == 4,
		"the heap stands for what can be taken, the room panel still names everything: %s" % [ground.pile_items()])
	for real: String in ["a short sword", "a torch", "some athelas", "a wooden cup", "a key"]:
		check(not bool(loot.make_row(real, 1, true).get("fixture", false)), "real loot is not a fixture: " + real)
	var lying: Array[Dictionary] = typed([thing(0, "A torch lies here.", null, 2), thing(1, "A short sword lies here.", "a short sword"),
		thing(2, "A long sword has been left here.", "a long sword"), thing(3, "A long sword has been left here.", "a long sword"),
		thing(4, "A wooden chest stands in the corner.", null, 1, "chest"), thing(5, "Some athelas grows here.", "some athelas"),
		thing(6, "A dragonhelm lies here.", "a dragonhelm")])
	var rows: Array[Dictionary] = loot.from_objects(lying)
	check(names_of(rows) == PackedStringArray(["A torch lies here", "a short sword", "a long sword", "some athelas", "a dragonhelm"]),
		"a row per kind of loose thing, in MUME's order, the chest left out: %s" % [names_of(rows)])
	var torch: Dictionary = rows[0]
	var long_sword: Dictionary = rows[2]
	check(int(torch["count"]) == 2 and str(torch["target"]) == "" and str(torch["word"]) == "torch" and str(torch["short"]) == "torch",
		"a line MMapper gave no name for: counted as MUME folded it, no sure target, the table's word as its short name: %s" % [torch])
	check(int(long_sword["count"]) == 2 and long_sword["indices"] == [2, 3] and str(long_sword["target"]) == "2.sword"
		and str(long_sword["short"]) == "long sword",
		"identical things counted together, taken by MUME's numbered keyword after the short sword: %s" % [long_sword])
	check(str(rows[1]["target"]) == "sword" and bool(rows[3]["herb"]) and not bool(rows[2]["herb"]) and str(rows[3]["short"]) == "athelas",
		"the first sword is `sword`; athelas is a herb, the swords are not")
	var heap: Array[Dictionary] = LootRows.shown(rows, false, 5)
	check(names_of(heap) == PackedStringArray(["a dragonhelm", "A torch lies here", "a short sword", "a long sword"]),
		"over the heap the dragonhelm (a first row of Faine's) comes first, then MUME's order among things of a kind: %s" % [names_of(heap)])
	check(names_of(LootRows.shown(rows, true, 5)) == PackedStringArray(["some athelas"]), "over the herb patch only the herbs")
	var many: Array[Dictionary] = []
	for index: int in range(8):
		many.append(thing(index, "Thing %d lies here." % index, "a plain thing number%d" % index))
	check(LootRows.shown(loot.from_objects(many), false, GroundItemsView.MAX_ICONS).size() == GroundItemsView.MAX_ICONS,
		"at most MAX_ICONS pictures over a marker")
	var tiers: Array[int] = [loot.prominence("a dragonhelm", loot.classifier.classify("a dragonhelm")),
		loot.prominence("a metal helmet", loot.classifier.classify("a metal helmet")),
		loot.prominence("a short sword", loot.classifier.classify("a short sword")),
		loot.prominence("a plain thing", loot.classifier.classify("a plain thing"))]
	check(tiers[0] < tiers[1] and tiers[1] < LootRows.TIER_KNOWN * LootRows.RANK_STEP + 1 and tiers[2] <= LootRows.TIER_KIND * LootRows.RANK_STEP
		and tiers[3] == LootRows.TIER_OTHER * LootRows.RANK_STEP, "the tiers: a first row, another row, a kind, the rest: %s" % [tiers])
	check(LootRows.plain_target(lying, 3, loot.classifier) == "3.sword", "the room menu's rule is the same one (LootRows.plain_target())")

static func object(index: int, line: String, name: String, keyword: String) -> Dictionary:
	return {"index": index, "line": line, "name": name, "count": 1, "container": false, "keyword": keyword, "target": keyword, "state": {}}

func grouped_ground() -> void:
	var contents_read: RoomContentsScript = RoomContentsScript.new()
	contents_read.classifier = SessionReaders.new().classifier()
	var loot := LootRows.new(contents_read.classifier)
	contents_read.on_contents({"serverId": 1, "seen": true, "entered": true, "objects": [
		object(0, "There are two bulbs of garlic here.", "bulbs of garlic", "garlic"),
		object(1, "There are two potatoes here.", "potatoes", "potatoes"),
		object(2, "A large potato is growing here.", "potato", "potato"),
		object(3, "A carrot is growing here.", "carrot", "carrot")]})
	var rows: Array[Dictionary] = loot.from_objects(contents_read.objects)
	var told: Array = rows.map(func(row: Dictionary) -> Array: return [row["name"], row["count"], row["target"]])
	check(told == [["bulb of garlic", 2, "bulb"], ["potato", 3, "potato"], ["carrot", 1, "carrot"]],
		"a counted line is that many of one thing, taken by one's word, and what grows can be taken: %s" % [told])
	contents_read.apply_item_event({"action": "get", "item": "a potato", "text": "You get a potato."})
	contents_read.apply_item_event({"action": "get", "item": "a potato", "text": "You get a potato."})
	rows = loot.from_objects(contents_read.objects)
	check(rows.size() == 3 and rows[1]["count"] == 1 and rows[1]["target"] == "potato", "the group counts down as one thing: %s" % [rows])
	contents_read.free()

func get_all_takes() -> void:
	var loot := LootRows.new(SessionReaders.new().classifier())
	var bed: Dictionary = thing(2, "A sturdy bed made from solid oak lies here, covered in warm blankets.", "sturdy bed", 1, "bed")
	bed["holds"] = [{"name": "well-thumbed book", "count": 1, "text": "well-thumbed book"}]
	var listed: Array[Dictionary] = typed([thing(0, "A sturdy leather backpack has been left here.", "leather backpack", 1, "backpack"),
		thing(1, "A brass lantern has been set on the ground.", "lantern"), bed,
		thing(3, "A sturdy crate made of nailed wooden planks sits on the floor.", "crate", 1, "crate")])
	var rows: Array[Dictionary] = loot.from_objects(listed)
	check(names_of(rows) == PackedStringArray(["leather backpack", "lantern", "well-thumbed book"]),
		"the list names all `get all` takes: the carried bag, the loose thing and what lies on the bed: %s" % [names_of(rows)])
	check(str(rows[0]["target"]) == "backpack" and str(rows[2]["target"]) == "book bed",
		"each taken as MUME names it, the book from the bed: %s, %s" % [rows[0]["target"], rows[2]["target"]])
	var dialog := LootDialog.new()
	root.add_child(dialog)
	dialog.show_rows("On the ground", rows)
	check(dialog.grab_all.text == "Grab all 3", "Grab all counts what it takes: %s" % dialog.grab_all.text)
	dialog.queue_free()
	var view := GroundItemsView.new()
	view.loot = loot
	root.add_child(view)
	var source := GroundItems.new()
	view.bind(source)
	source.take_contents(listed)
	check(view.pile.visible and shapes(view) == 1,
		"the bag and the book stand where they are, only the lantern is heaped: %d shapes" % shapes(view))
	check(view.heap_icons.get_child_count() == 3, "and all three are pictured: %d" % view.heap_icons.get_child_count())
	source.take_contents([listed[0]])
	check(view.pile.visible and shapes(view) == 0 and view.tooltip_target() != null, "a bag alone keeps the marker to click")
	view.queue_free()
	source.free()
	var contents := RoomContentsScript.new()
	contents.classifier = SessionReaders.new().classifier()
	contents.on_contents({"objects": listed, "entered": true})
	contents.apply_item_event({"action": "get", "item": "a leather backpack"})
	contents.apply_item_event({"action": "get", "item": "a lantern"})
	contents.apply_item_event({"action": "get", "item": "a well-thumbed book", "container": "a sturdy bed"})
	check(loot.from_objects(contents.objects).is_empty(), "after the gets nothing is listed: %s" % [names_of(loot.from_objects(contents.objects))])
	contents.free()

func shapes(view: GroundItemsView) -> int:
	return view.pile.get_children().filter(func(child: Node) -> bool: return not child.is_queued_for_deletion()).size()

## The dialog alone: rows, takes, Grab all, the card, Close.
func dialog_alone() -> void:
	var loot := LootRows.new(SessionReaders.new().classifier())
	var dialog := LootDialog.new()
	root.add_child(dialog)
	var asked: Array = []
	dialog.take = func(row: Dictionary) -> bool:
		asked.append(str(row["target"]))
		return true
	dialog.take_all = func() -> bool:
		asked.append("all")
		return true
	dialog.card_for = func(row: Dictionary) -> Control: return ItemTooltipScript.for_item(LootRows.as_item(row), loot.classifier, loot.stats)
	dialog.picture_for = loot.picture
	var rows: Array[Dictionary] = loot.from_objects(typed([thing(0, "A short sword lies here.", "a short sword"),
		thing(1, "A long sword lies here.", "a long sword", 3)]))
	dialog.show_rows("On the ground", rows)
	dialog.visible = true
	check(dialog.list.get_child_count() == 2 and dialog.title.text == "On the ground", "a row per thing")
	var second: Node = dialog.list.get_child(1)
	check(second is ListRow and (dialog.row_cell(1, 1) as Label).text == "A long sword" and (dialog.row_cell(1, 2) as Label).text == "×3"
		and (dialog.row_cell(1, 0) as TextureRect).texture != null, "a row is a ListRow: its picture, its name and how many")
	dialog.press_row(1)
	check(asked == ["2.sword"] and (dialog.row_cell(1, 2) as Label).text == LootDialog.TAKING and dialog.rows.size() == 2,
		"a click on a row asks its take, marks it taking… and does not take it off the list")
	var card: Variant = second.call("_make_custom_tooltip", "")
	check(card is PanelContainer, "the row's tooltip is the one item card")
	if card is Node:
		(card as Node).free()
	dialog.show_rows("On the ground", rows)
	check((dialog.row_cell(1, 2) as Label).text == LootDialog.TAKING, "still taking… while the next listing still lists it")
	# FEAT.433: the take is pending beside Grab all; nothing more is asked until it is settled.
	check(dialog.receipt.is_pending() and dialog.receipt.visible and dialog.grab_all.disabled, "a take is pending beside Grab all, which waits")
	dialog.press_all()
	dialog.press_row(0)
	check(asked == ["2.sword"], "while pending, neither Grab all nor a row asks anything: %s" % [asked])
	check(dialog.receipt.get_parent() == dialog.grab_all.get_parent(), "the receipt stands in Grab all's own foot")
	dialog.show_rows("On the ground", rows.slice(0, 1))
	check(dialog.list.get_child_count() == 1, "the next listing is what is left")
	dialog.settle()
	check(dialog.receipt.state == ActionReceipt.DONE and dialog.receipt.text.contains("a long sword") and not dialog.grab_all.disabled,
		"settled with the thing gone: done, named, and Grab all back: %s" % dialog.receipt.text)
	dialog.show_rows("On the ground", rows)
	dialog.press_all()
	check(asked == ["2.sword", "all"], "Grab all asks for everything")
	check(dialog.receipt.is_pending() and dialog.grab_all.disabled, "Grab all is pending and disabled until its answer")
	# Partial: the long swords (3) went down to one, the short sword went: 3 of 4 taken, the long sword's row marked left.
	var after: Array[Dictionary] = loot.from_objects(typed([thing(1, "A long sword lies here.", "a long sword", 1)]))
	dialog.show_rows("On the ground", after)
	dialog.settle()
	check(dialog.receipt.state == ActionReceipt.PARTIAL and dialog.receipt.text == "Took 3 of 4; 1 left (marked).",
		"a partial result is named beside the action: %s" % dialog.receipt.text)
	check((dialog.row_cell(0, 2) as Label).text == LootDialog.LEFT, "and the row left is marked beside it")
	# Refused: nothing went.
	dialog.press_all()
	dialog.show_rows("On the ground", after)
	dialog.settle()
	check(dialog.receipt.state == ActionReceipt.UNCLEAR and not dialog.grab_all.disabled, "nothing taken: unclear, Grab all back: %s" % dialog.receipt.text)
	dialog.press_all()
	var line: CommandLine = CommandLine.of("test", "get all")
	dialog.taking_press.lines.append(line)
	line.take({"state": CommandLine.UNCLEAR})
	dialog.taking_press.changed.emit()
	check(dialog.receipt.state == ActionReceipt.UNCLEAR and not dialog.grab_all.disabled
		and asked.size() == 4, "a take with no clear answer says so, Grab all back, nothing resent")
	check((dialog.row_cell(0, 2) as Label).text != LootDialog.TAKING, "and no row is still being taken")
	line.take({"state": CommandLine.DONE, "ground": "words", "answer": ["You get a long sword."]})
	dialog.taking_press.changed.emit()
	check(dialog.receipt.state == ActionReceipt.DONE and dialog.receipt.text == "You get a long sword.", "a late answer replaces the doubt: %s" % dialog.receipt.text)
	dialog.show_rows("On the ground", rows)
	dialog.press_all()
	var late: CommandLine = CommandLine.of("test", "get all")
	var left_behind: CommandPress = dialog.taking_press
	left_behind.lines.append(late)
	late.take({"state": CommandLine.UNCLEAR})
	left_behind.changed.emit()
	dialog.close()
	dialog.show_rows("On the ground", rows)
	dialog.visible = true
	late.take({"state": CommandLine.DONE, "ground": "words", "answer": ["You get a long sword."]})
	left_behind.changed.emit()
	check(dialog.receipt.state == ActionReceipt.IDLE, "a late answer is not shown on the list opened again: %s" % dialog.receipt.text)
	dialog.show_rows("On the ground", [])
	check(dialog.grab_all.disabled and dialog.note.visible and not dialog.scroll.visible,
		"nothing listed: Grab all off, a short word that nothing is here, no empty frame")
	dialog.close()
	check(not dialog.visible, "Close puts it away")
	dialog.free()

const ItemTooltipScript = preload("res://src/runtime/hud/item_tooltip.gd")
const RoomContentsScript = preload("res://src/runtime/session/room_contents.gd")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, name: String) -> void:
	map.index_room({"room_id": id, "server_id": str(700 + int(id)), "name": name, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["CITY"], "mobflag": [], "description": ["Cobbles, and a lamp post."]}, "exits": {}})

## Sends MMapper.Room.Contents for the body's room, as MMapper writes it.
func contents(objects: Array, seen: bool = true) -> void:
	link.feed([[Protocol.MMAPPER_ROOM_CONTENTS, {"serverId": 700 + int(app.body_view.body_room), "seen": seen,
		"entered": true, "objects": objects}]])

## The pointer at a point of the canvas.
func pointer(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * at
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	await settle(2)

## A press and release at a point of the canvas, as the mouse gives it.
func click_at(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT, double: bool = false) -> void:
	await pointer(at)
	var point: Vector2 = root.get_final_transform() * at
	var down := InputEventMouseButton.new()
	down.position = point
	down.global_position = point
	down.double_click = double
	down.button_index = button
	down.button_mask = MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
	down.pressed = true
	Input.parse_input_event(down)
	await settle(1)
	var up: InputEventMouseButton = down.duplicate()
	up.button_mask = 0
	up.pressed = false
	Input.parse_input_event(up)
	await settle(3)

## The middle of the picture of the thing named `wanted`, on screen; (-1, -1) where none is shown.
func icon_point(wanted: String) -> Vector2:
	var view: GroundItemsView = app.objects_view
	var camera: Camera3D = app.get_viewport().get_camera_3d()
	for icon: Node3D in view.icons():
		if str((icon.get_meta("loot_row") as Dictionary)["name"]) == wanted:
			return view.icon_rect(icon, camera).get_center()
	return Vector2(-1.0, -1.0)

func ground_tab_clicks() -> void:
	var inventory: InventoryScript = null
	for feature: Node in app.features:
		if feature is InventoryScript:
			inventory = feature
	var loot: GroundLoot = app.ground_loot
	DialogStack.close_top(app.get_tree())
	inventory.open()
	inventory.window.show_tab(inventory.window.GROUND_TAB)
	await settle(4)
	link.sent.clear()
	await click_at(row_point(inventory, "long sword"))
	check(link.sent == ["get 2.sword"] and not loot.dialog.visible,
		"a click on the long sword's Ground tab row takes it, with no list in between: %s" % [link.sent])
	await click_at(row_point(inventory, "long sword"), MOUSE_BUTTON_LEFT, true)
	check(link.sent == ["get 2.sword"], "and the second press of a double click takes nothing more: %s" % [link.sent])
	inventory.operations.cancel()
	await settle(2)
	link.sent.clear()
	await click_at(row_point(inventory, "chest"))
	check(app.thing_card.up() and app.thing_card.kind == ThingCard.THING and app.thing_card.key == 3 and link.sent.is_empty(),
		"a click on the chest's row opens the card a click on the chest opens: %s %s" % [app.thing_card.kind, app.thing_card.key])
	app.thing_card.close()
	await settle(2)
	link.sent.clear()
	await click_at(row_point(inventory, "chest"))
	await click_at(row_point(inventory, "chest"), MOUSE_BUTTON_LEFT, true)
	check(inventory.window.shown_tab == "room|chest" and not app.thing_card.up(),
		"a double click on the chest's row opens its tab, the card gone: %s %s" % [inventory.window.shown_tab, app.thing_card.up()])
	inventory.close()

func row_point(inventory: InventoryScript, word: String) -> Vector2:
	for index: int in range(inventory.window.ground_items.size()):
		if word in str(inventory.window.ground_items[index].get("name", "")):
			return (inventory.window.cell_for("ground", index) as Control).get_global_rect().get_center()
	return Vector2(-1.0, -1.0)

func in_the_game() -> void:
	root.size = Vector2i(1280, 960)
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "Old East Road")
	add_room(map, "2", Vector3i(1, 0, 0), "A Quiet Lane")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.objects_view.free()
	app.objects_view = CountingView.new()
	root.add_child(app)
	current_scene = app
	await settle(3)
	app.catalogue = map
	app.overlay = MapOverlay.new()
	app.window.configure(map, app.overlay, "1")
	var hud: Hud = app.hud
	var loot: GroundLoot = app.ground_loot
	var view: GroundItemsView = app.objects_view
	link.feed([[Protocol.CHAR_NAME, {"name": "Tester"}]])
	link.feed([[Protocol.CHAR_STATUS_VARS, {"name": "Tester", "level": 10, "race": "Man"}]])
	link.feed([[Protocol.CHAR_VITALS, {"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90, "position": "standing"}]])
	await settle(2)
	app.navigator.confirm_room("1", true)
	await settle(3)
	check(loot.dialog.get_parent() == hud.popup_layer and not loot.dialog.visible, "the dialog stands on the HUD's popup layer, down to begin with")
	check(not view.pile.visible and not view.herbs.visible and view.icons().is_empty(), "nothing lying here: no heap, no herb patch, no picture")
	contents([thing(0, "A torch lies here.", null, 2), thing(1, "A short sword lies here.", "a short sword"),
		thing(2, "A long sword has been left here.", "a long sword"), thing(3, "A wooden chest stands in the corner.", null, 1, "chest"),
		thing(4, "Some athelas grows here.", "some athelas")])
	await settle(4)
	check(view.pile.visible and view.herbs.visible, "a heap for the things and a herb patch for the herb")
	check(view.heap_icons.get_child_count() == 3 and view.herb_icons.get_child_count() == 1,
		"a picture each over the heap (the chest is drawn as itself) and over the patch: %d, %d" % [view.heap_icons.get_child_count(), view.herb_icons.get_child_count()])
	var camera: Camera3D = app.get_viewport().get_camera_3d()
	var screen: Rect2 = app.get_viewport().get_visible_rect()
	for icon: Node3D in view.icons():
		var rect: Rect2 = view.icon_rect(icon, camera)
		var label: Label3D = icon.get_child(1) as Label3D
		check(screen.encloses(rect) and absf(rect.size.y - (GroundItemsView.NAME_PIXELS + 1.1 * GroundItemsView.ICON_PIXELS)) < 10.0
			and not label.text.is_empty(), "the picture of %s is in the window, about %d px high with its name under it (%s): %s"
			% [(icon.get_meta("loot_row") as Dictionary)["name"], int(GroundItemsView.ICON_PIXELS), label.text, rect])
	var long_at: Vector2 = icon_point("a long sword")
	check(long_at.x >= 0.0 and (loot.loot_at(long_at).get("row", {}) as Dictionary).get("target") == "2.sword",
		"under the long sword's picture is its row, taken as `2.sword`")
	# The pointer resting on a picture: the item card.
	await pointer(long_at)
	await await_until(func() -> bool: return loot.card_up(), 3.0, "the item card over a picture")
	check(loot.card_up(), "the pointer resting on a picture shows the item card")
	# Left click: the dialog.
	await click_at(long_at)
	check(loot.dialog.visible and DialogStack.top(app.get_tree()) == loot.dialog, "a left click on a picture opens the loot dialog, the top dialog")
	check(not loot.card_up(), "and the card over the picture goes")
	check(names_of(loot.dialog.rows) == PackedStringArray(["A torch lies here", "a short sword", "a long sword", "some athelas"]),
		"the dialog lists everything lying here, herbs too: %s" % [names_of(loot.dialog.rows)])
	var region: Rect2 = hud.dialog_region(loot.dialog.get_combined_minimum_size())
	check(region.encloses(loot.dialog.get_global_rect()) and not loot.dialog.get_global_rect().intersects(hud.frame.get_global_rect()),
		"in Hud.dialog_region(), clear of the player's frame (ADR 0235): %s in %s" % [loot.dialog.get_global_rect(), region])
	link.sent.clear()
	loot.dialog.press_row(2)
	check(link.sent == ["get 2.sword"], "a row's click sends `get 2.sword`: %s" % [link.sent])
	loot.dialog.press_all()
	check(link.sent == ["get 2.sword"] and loot.dialog.receipt.is_pending(), "Grab all waits while the take is pending: %s" % [link.sent])
	# The server's word on what is left: the long sword went (FEAT.433, settled through the offline link).
	contents([thing(0, "A torch lies here.", null, 2), thing(1, "A short sword lies here.", "a short sword"),
		thing(2, "A wooden chest stands in the corner.", null, 1, "chest"), thing(3, "Some athelas grows here.", "some athelas")])
	await await_until(func() -> bool: return not loot.dialog.receipt.is_pending(), 5.0, "the take settled")
	check(loot.dialog.receipt.state == ActionReceipt.DONE, "the take is settled by the next listing: %s" % loot.dialog.receipt.text)
	var router: PackageRouter = PackageRouter.of(link)
	var plain: SessionState = router.session
	router.session = SessionState.of({"role": "driving", "upstream": "connected", "game": "playing", "commandState": 1})
	loot.dialog.press_all()
	check(link.sent.has("get all"), "then Grab all sends `get all`: %s" % [link.sent])
	contents([thing(0, "A torch lies here.", null, 2)])
	for _second: int in range(20):
		loot.process_frame_work(1.0)
	check(loot.dialog.receipt.is_pending(), "however long the take runs, the floor is judged only after it")
	link.feed([ProtocolFrames.command_state(loot.dialog.taking_press.lines[0].id, "done", {"ground": "order"})])
	router.session = plain
	await await_until(func() -> bool: return not loot.dialog.receipt.is_pending(), 5.0, "Grab all settled")
	check(loot.dialog.receipt.state == ActionReceipt.PARTIAL, "the torches left: a partial result: %s" % loot.dialog.receipt.text)
	# Everything back on the ground for the clicks below.
	contents([thing(0, "A torch lies here.", null, 2), thing(1, "A short sword lies here.", "a short sword"),
		thing(2, "A long sword has been left here.", "a long sword"), thing(3, "A wooden chest stands in the corner.", null, 1, "chest"),
		thing(4, "Some athelas grows here.", "some athelas")])
	await settle(4)
	check(DialogStack.close_top(app.get_tree()) and not loot.dialog.visible, "Escape (Close dialog) closes it")
	link.sent.clear()
	await click_at(long_at, MOUSE_BUTTON_RIGHT)
	check(link.sent.is_empty() and app.combat.targets.target_word() == "room.2.sword",
		"a right click on the long sword's picture sets Red Target to room.2.sword (play:Right on item): %s / %s" % [link.sent, app.combat.targets.target_word()])
	link.sent.clear()
	var torch_at: Vector2 = icon_point("A torch lies here")
	await click_at(torch_at, MOUSE_BUTTON_RIGHT)
	check(link.sent.is_empty() and app.combat.targets.target_word() == "room.2.sword",
		"no sure word: nothing sent and red target unchanged: %s / %s" % [link.sent, app.combat.targets.target_word()])
	app.room_context.hide()
	# Double left click: get that very thing (play:Double Left on item, #take).
	link.sent.clear()
	await click_at(long_at, MOUSE_BUTTON_LEFT, true)
	check(link.sent == ["get 2.sword"], "a double click on the long sword's picture sends `get 2.sword`: %s" % [link.sent])
	DialogStack.close_top(app.get_tree())
	link.sent.clear()
	await click_at(torch_at, MOUSE_BUTTON_LEFT, true)
	check(link.sent.is_empty() and app.console.input.text == "get torch",
		"no sure word: nothing sent, `get torch` on the command line: %s, %s" % [link.sent, app.console.input.text])
	DialogStack.close_top(app.get_tree())
	app.console.input.text = ""
	await ground_tab_clicks()
	var heap: Rect2 = view.marker_rect(view.pile, camera)
	var heap_at: Vector2 = heap.get_center()
	if view.loot_at(heap_at, camera).has("row"):
		heap_at = Vector2(heap.get_center().x, heap.end.y - 2.0)
	check(view.loot_at(heap_at, camera).get("marker") == "heap", "the heap is pointed at below its pictures")
	await click_at(heap_at)
	check(loot.dialog.visible, "a left click on the heap opens the dialog too")
	DialogStack.close_top(app.get_tree())
	link.sent.clear()
	await click_at(heap_at, MOUSE_BUTTON_RIGHT)
	check(loot.dialog.visible and link.sent.is_empty(), "a right click on the heap opens its list, nothing sent: %s %s" % [loot.dialog.visible, link.sent])
	app.room_context.hide()
	await figure_beside_a_picture(long_at)
	# The next listing replaces the rows; a dark room shows nothing.
	contents([thing(0, "A short sword lies here.", "a short sword")])
	await settle(4)
	check(names_of(loot.dialog.rows) == PackedStringArray(["a short sword"]) and view.herb_icons.get_child_count() == 0 and not view.herbs.visible,
		"the next listing is what is left: the dialog and the pictures follow it")
	var readers_quiet: QuietRead = loot.ctx.session.quiet
	var asked: Array[String] = []
	var reader := QuietRead.new()
	reader.quiet = 1
	reader.playing = true
	reader.send_package = func(_package: String, payload: Dictionary) -> bool:
		asked.append(str(payload["text"]))
		return true
	loot.ctx.session.quiet = reader
	loot.look_again()
	check(asked == ["examine"], "the ground is read with `examine`, which lists each thing by itself: %s" % [asked])
	loot.ctx.session.quiet = readers_quiet
	reader.free()
	contents([], false)
	await settle(4)
	check(not view.pile.visible and not view.herbs.visible and view.icons().is_empty() and not loot.dialog.visible,
		"a dark room: no heap, no patch, no picture, and the dialog goes")
	await resting_on_a_picture()

func figure_beside_a_picture(long_at: Vector2) -> void:
	const ORC: int = 41
	link.feed([ProtocolFrames.room_chars_set([{"id": ORC, "name": "a big orc", "type": "npc", "desc": "A big orc is standing here.", "position": "standing"}])])
	await await_until(func() -> bool: return app.occupants.view_of(ORC) != null and app.occupants.view_of(ORC).is_visible_in_tree(), 5.0, "the orc stands here")
	var orc: EntityView = app.occupants.view_of(ORC)
	var view: GroundItemsView = app.objects_view
	var camera: Camera3D = app.get_viewport().get_camera_3d()
	var sword: Node3D = view.loot_at(long_at, camera)["icon"]
	var tall: float = orc.figure_height() * orc.scale.y
	orc.scale *= minf(1.0, 150.0 / camera.unproject_position(sword.global_position).distance_to(camera.unproject_position(sword.global_position + Vector3.UP * tall)))
	tall = orc.figure_height() * orc.scale.y
	stand_at(orc, long_at + Vector2(37.0, 0.0), sword.global_position, 0.0, tall)
	check(FigurePick.score(orc, long_at, camera) < 1.0 and FigurePick.score(orc, long_at, camera, 16.0) >= 1.0, "(the orc is near the sword's picture, not over it)")
	var picked: Dictionary = {}
	var kind: String = app.commands.object_at(long_at, false, picked)
	check(kind == "item" and picked.get("item") == "2.sword", "a sword beside an orc: the pointer on the sword takes the sword: %s %s" % [kind, picked])
	var beside: Vector2 = long_at + Vector2(400.0, -150.0)
	stand_at(orc, beside + Vector2(37.0, 0.0), sword.global_position, 0.0, tall)
	kind = app.commands.object_at(beside, false, {})
	check(view.loot_at(beside, camera).is_empty() and kind == "mob", "near an orc with nothing else there, the orc is taken as before: %s" % kind)
	stand_at(orc, long_at, sword.global_position, 1.5, tall)
	check(FigurePick.score(orc, long_at, camera, 16.0) < 1.0, "(the orc is behind the sword's picture)")
	kind = app.commands.object_at(long_at, false, {})
	check(kind == "item", "an orc behind the sword: the sword is taken: %s" % kind)
	stand_at(orc, long_at, sword.global_position, -1.5, tall)
	check(FigurePick.score(orc, long_at, camera, 16.0) < 1.0, "(the orc is before the sword's picture)")
	kind = app.commands.object_at(long_at, false, {})
	check(kind == "mob", "an orc standing before the sword: the orc is taken: %s" % kind)
	link.feed([ProtocolFrames.room_chars_set([])])
	await settle(3)

func stand_at(figure: Node3D, at: Vector2, thing_at: Vector3, farther: float, tall: float) -> void:
	var camera: Camera3D = app.get_viewport().get_camera_3d()
	var ahead: Vector3 = (-camera.global_basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
	var from: Vector3 = camera.project_ray_origin(at)
	var ray: Vector3 = camera.project_ray_normal(at)
	var middle: Vector3 = from + ray * ((farther - ahead.dot(from - thing_at)) / ahead.dot(ray))
	figure.global_position = middle - Vector3.UP * tall / 2.0

func resting_on_a_picture() -> void:
	contents([thing(0, "A short sword lies here.", "a short sword")])
	await settle(4)
	var loot: GroundLoot = app.ground_loot
	var view := app.objects_view as CountingView
	var at: Vector2 = icon_point("a short sword")
	loot.set_process(false)
	loot.put_away()
	var started: int = Time.get_ticks_msec()
	await pointer(at)
	loot.step(0.016)
	var asked: int = view.asked
	for frame: int in range(200):
		loot.step(0.016)
	var due: int = floori(float(Time.get_ticks_msec() - started) / 100.0)
	check(view.asked - asked <= due and loot.card_up(), "resting, the picture is picked again only as time passes: %d for %d" % [view.asked - asked, due])
	var camera: Camera3D = app.get_viewport().get_camera_3d()
	var changes: Dictionary[String, Callable] = {
		"the picture's lift": func() -> void: camera.v_offset += 0.001,
		"a short time": func() -> void: OS.delay_msec(120),
	}
	for name: String in changes:
		loot.step(0.016)
		asked = view.asked
		changes[name].call()
		loot.step(0.016)
		check(view.asked > asked, "a change of %s picks again in the same frame" % name)
	loot.open()
	loot.step(0.016)
	check(not loot.card_up(), "a dialog puts the card away in the same frame")
	DialogStack.close_top(app.get_tree())
	loot.step(0.016)
	for icon: Node3D in view.icons():
		icon.free()
	asked = view.asked
	loot.step(0.016)
	check(view.asked > asked and not loot.card_up(), "a picture freed while kept is picked again, not used")

