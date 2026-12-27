# tier: fast
extends "res://tests/occupant_bodies_smoke.gd"

func run() -> void:
	stage()
	link.receive('Room.Chars.Add {"id":1,"name":"Kwarin","desc":"Kwarin the Broadbeam, wielding a woodsman\'s axe, is standing here.","type":"player","flags":[],"labels":[],"position":"standing"}')
	await bodied()
	var drawn: String = str(RoomOccupantsBodies.appearance_for(occupants, chars.occupants[1]).get("archetype", ""))
	check(drawn == "dwarf", "Kwarin the Broadbeam is drawn as a dwarf, got '%s' %s" % [drawn, body_path(occupants.views[1])])
	end_test(1 if failed else 0)
