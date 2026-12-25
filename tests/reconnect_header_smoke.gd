# tier: fast
extends "res://tests/test_support.gd"

const SmallWorld = preload("res://tests/small_world.gd")

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func playing() -> void:
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}]])

func told_room(id: String) -> void:
	var position: Dictionary = position_at(app.catalogue, id, app.catalogue.room_table.name_of(id))
	link.feed([[Protocol.ROOM_INFO, {"id": position["serverId"], "name": position["name"], "exits": {}}]])

func header_names(info: InfoBar, id: String) -> bool:
	return info.room_id_copied() == id and info.room_id_label.text == "#" + id and info.room_id_label.visible and info.copy_id.visible

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle()
	if not await SmallWorld.load_into(self, app):
		return
	await settle(5)
	var info: InfoBar = app.hud.info

	link.set_state("connected")
	playing()
	told_room("5")
	app.session_controller.on_remote_position(position_at(app.catalogue, "5", app.catalogue.room_table.name_of("5")))
	await settle(5)
	check(app.body_view.body_room == "5" and app.body_view.body_confirmed, "MMapper puts the body in room 5: %s" % app.body_view.body_room)
	check(header_names(info, "5"), "the header names the map's room and offers its copy: '%s'" % info.room_id_label.text)

	link.set_state("disconnected")
	await settle()
	link.set_state("connected")
	playing()
	told_room("5")
	await settle()
	check(not app.body_view.body_placed() and info.room_id_copied().is_empty() and not info.copy_id.visible,
		"connected again and not yet placed, the panel shows MUME's room with no map number: '%s'" % info.room_id_copied())

	app.session_controller.on_remote_position(position_at(app.catalogue, "5", app.catalogue.room_table.name_of("5")))
	await settle(5)
	check(app.body_view.body_room == "5" and app.body_view.body_confirmed, "MMapper places the body again in the same room")
	check(header_names(info, "5"), "the header names the map's room again, with its copy, without a step: '%s'" % info.room_id_label.text)

	app.session_controller.on_remote_position(position_at(app.catalogue, "1", app.catalogue.room_table.name_of("1")))
	await settle(5)
	check(header_names(info, "1"), "and a step still moves it: '%s'" % info.room_id_label.text)

	print("reconnect_header_smoke: %s" % ("FAIL" if failed else "PASS"))
	end_test(1 if failed else 0)
