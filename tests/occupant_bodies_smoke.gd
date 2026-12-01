# tier: fast
extends "res://tests/test_support.gd"

# The bodies the room's people are given (FIX.185): a mount that comes in under its rider is announced by its id
# alone (a bare Room.Chars.Add), the rider's Add with `driving` next and the mount's name only in an Update. Its
# body is chosen from that first name -- a trained horse is drawn as a horse with its rider in the saddle, not as
# a man under a man -- while a real rename (a magpie becoming an angry magpie) still keeps the body. The messages
# are the user's live capture's (captures/live/all-2026-10-14-230826.log 23:19:05 and 23:19:52).
#
#   ./run.sh --headless --script tests/occupant_bodies_smoke.gd

var failed: bool = false
var link: MumeLink
var chars: RoomChars
var occupants: RoomOccupants

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	await mount_checks("trained horse", [
		'Room.Chars.Add {"id":9.0}',
		'Room.Chars.Add {"desc":"Grekko the Dúnadan, wielding an engraved broadsword, is here riding a trained horse.","driving":9.0,"flags":[],"id":10.0,"labels":[],"name":"Grekko","position":"standing","type":"player"}',
		'Room.Chars.Update {"desc":"A trained horse is standing here, ridden by Grekko.","flags":[],"id":9.0,"labels":[],"name":"trained horse","position":"standing","type":"npc"}'],
		9, 10)
	await mount_checks("dales-pony", [
		'Room.Chars.Add {"id":2.0}',
		'Room.Chars.Add {"desc":"Twopies the Hobbit, wielding an elven dagger, is here riding a dales-pony.","driving":2.0,"flags":[],"id":3.0,"labels":[],"name":"Twopies","position":"standing","type":"player"}',
		'Room.Chars.Update {"desc":"A dales-pony is standing here, ridden by Twopies.","flags":[],"id":2.0,"labels":[],"name":"dales-pony","position":"standing","type":"npc"}'],
		2, 3)
	await rename_checks()
	print("occupant bodies smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func stage() -> void:
	link = MumeLink.new()
	chars = RoomChars.new()
	chars.listen(link)
	occupants = RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_anchor(Vector3.ZERO)
	occupants.set_viewer(Vector3(0, 0, 6), Vector3(0, 0, -1), true, Rect2(-8, -8, 16, 16))

func strike() -> void:
	occupants.queue_free()
	chars.free()
	link.free()
	await process_frame
	await process_frame

## The model a figure's body was built from (RigPool keeps it with the body), or "" without a body.
static func body_path(view: EntityView) -> String:
	if view == null or view.model == null or not view.model.has_meta(RigPool.PRISTINE):
		return ""
	return (view.model.get_meta(RigPool.PRISTINE) as RigPool.Pristine).path

## Until every figure has its body.
func bodied(most: float = 8.0) -> void:
	await await_until(func() -> bool:
		for id: int in occupants.views:
			if body_path(occupants.views[id]).is_empty():
				return false
		return true, most, "the bodies")
	await create_timer(0.3).timeout

func mount_checks(name: String, messages: Array[String], mount_id: int, rider_id: int) -> void:
	stage()
	var wanted: String = str(occupants.catalogue.resolve(name).get("model", ""))
	var townsfolk: String = str(occupants.catalogue.resolve("").get("model", ""))
	if wanted.is_empty() or wanted == townsfolk:
		print("SKIP %s: the catalogue has no installed body for it" % name)
		await strike()
		return
	# As the capture has them: the bare Add, a quarter second, the rider, a tenth, the mount's name.
	link.receive(messages[0])
	await create_timer(0.24).timeout
	link.receive(messages[1])
	await create_timer(0.08).timeout
	link.receive(messages[2])
	await bodied()
	var mount: EntityView = occupants.views.get(mount_id)
	var rider: EntityView = occupants.views.get(rider_id)
	var built: String = body_path(mount)
	print("%s: body %s (wanted %s)" % [name, built, wanted])
	check(mount != null and built.get_file().get_basename().begins_with(wanted.get_file().get_basename()),
		"the %s is drawn as its own kind (%s), not %s" % [name, wanted.get_file(), built.get_file()])
	check(built != townsfolk, "the %s is not the townsfolk a nameless record reads as" % name)
	check(mount != null and mount.plate.label.text.to_lower() == name, "its plate says %s" % name)
	check(rider != null and rider.saddle.mount == mount, "the rider sits the %s" % name)
	await strike()

func rename_checks() -> void:
	stage()
	link.receive('Room.Chars.Add {"id":4,"name":"a magpie","type":"npc","position":"standing"}')
	await bodied()
	var view: EntityView = occupants.views[4]
	var before: Node3D = view.model
	link.receive('Room.Chars.Update {"id":4,"name":"an angry magpie"}')
	await create_timer(0.3).timeout
	check(view.model == before and is_instance_valid(before), "a rename keeps the body (magpie -> angry magpie)")
	check(view.plate.label.text == "Angry magpie", "and relabels it: %s" % view.plate.label.text)
	await strike()
