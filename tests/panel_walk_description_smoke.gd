# tier: fast
extends "res://tests/test_support.gd"

# FIX.229: the user's screenshot, 2026-10-16, offline: after `mgoto 34276`, `mgoto 60221` (Ice Mound) and `mgoto
# 110683` (Shallow Gulf), then walking, the room panel named "Low Rise #110631" with Low Rise's exits but Ice
# Mound's description. Replays that in the whole explorer on the small world: three mgotos typed on the command line, then a walk
# through the Exits menu's way (Navigator.follow_exit()), and after each the
# panel's name, number, description (the flow's text with View > Room description on, and the words the tooltip and
# Details window keep) and exits are the shown room's own. tests/panel_description_smoke.gd checks InfoBar alone.
#
#   ./run.sh --headless --script tests/panel_walk_description_smoke.gd

const SmallWorld = preload("res://tests/small_world.gd")

const WALK: Array = [["south", "1"], ["east", "5"], ["south", "8"], ["east", "11"], ["north", "7"], ["east", "10"]]

var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func panel_is(id: String, how: String) -> void:
	var info: InfoBar = app.hud.info
	var words: String = app.catalogue.field(id, "description").strip_edges()
	var name: String = str(app.catalogue.rooms[id]["name"])
	check(app.body_view.current == id, "%s: the view is at %s (%s)" % [how, id, app.body_view.current])
	check(info.title.text == name and info.room_id_copied() == id, "%s: the panel names %s #%s (%s #%s)"
		% [how, name, id, info.title.text, info.room_id_copied()])
	check(info._description_words == words, "%s: the panel keeps %s's own words, not another room's: '%s'"
		% [how, id, info._description_words.left(60)])
	# The flow's text: all the words, MUME's lines joined into paragraphs (FIX.625).
	var shown: String = info.description.text
	check(info.description.visible and shown == InfoBar.reflow(words), "%s: the shown description is %s's own: '%s'" % [how, id, shown.left(60)])
	var exits: Array = []
	var line: String = info.exits.get_parsed_text()
	for direction: String in ["north", "east", "south", "west", "up", "down"]:
		if RegEx.create_from_string("\\b%s\\b" % direction).search(line) != null:
			exits.append(direction)
	var own_exits: Array = app.catalogue.rooms[id]["exits"].keys()
	check(exits.size() > 0 and exits.all(func(d: Variant) -> bool: return d in own_exits),
		"%s: the exits listed are %s's own: %s of %s ('%s')" % [how, id, exits, own_exits, line])

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await settle()
	if not await SmallWorld.load_into(self, app):
		return
	await settle(5)
	check(app.navigator.free_travel(), "offline, the explorer travels freely")
	app.hud.info.set_description_shown(true)
	await settle()
	for id: String in ["11", "9", "3"]:
		app.session_controller.submit_typed("#goto " + id)
		await settle(5)
		panel_is(id, "mgoto " + id)
	for step: Array in WALK:
		app.navigator.follow_exit(str(step[0]), str(step[1]))
		await settle(5)
		panel_is(str(step[1]), "walking %s to %s" % step)
	end_test(1 if failed else 0)
