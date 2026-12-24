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
	await unseen_checks()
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

func wears_unseen(view: EntityView) -> bool:
	var meshes: Array[Node] = view.model.find_children("*", "MeshInstance3D", true, false)
	return not meshes.is_empty() and meshes.all(func(node: Node) -> bool:
		var mesh := node as MeshInstance3D
		return range(mesh.get_surface_override_material_count()).all(func(surface: int) -> bool:
			return UnseenLook.is_worn(mesh.get_active_material(surface))))

func solid(view: EntityView) -> bool:
	return view.model.find_children("*", "MeshInstance3D", true, false).all(func(node: Node) -> bool:
		var mesh := node as MeshInstance3D
		return range(mesh.get_surface_override_material_count()).all(func(surface: int) -> bool:
			var plain := mesh.get_active_material(surface) as BaseMaterial3D
			return plain != null and plain.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED))

func held_models(view: EntityView) -> int:
	var count: int = 0
	for mount: String in EntityView.WeaponProps.MOUNTS.values():
		for child: Node in view.skeleton.get_children():
			if String(child.name).begins_with(mount):
				count += 1
	return count

func unseen_checks() -> void:
	stage()
	var unseen: String = str(occupants.catalogue.resolve("Something").get("model", ""))
	if not unseen.ends_with(".glb"):
		print("SKIP the unseen figure: its body is not installed")
		await strike()
		return
	link.receive('Room.Chars.Add {"desc":"Something is here.","flags":[],"id":14.0,"labels":[],"name":"Something"}')
	link.receive('Room.Chars.Add {"desc":"Someone is here.","flags":[],"id":15.0,"labels":[],"name":"Someone"}')
	link.receive('Room.Chars.Add {"id":16,"name":"a stray dog","type":"npc","position":"standing"}')
	await bodied()
	var grey: EntityView = occupants.views[14]
	var other: EntityView = occupants.views[15]
	var dog: EntityView = occupants.views[16]
	check(wears_unseen(grey) and wears_unseen(other), "Something and Someone are both drawn grey")
	check(solid(grey) and solid(other), "and it is solid, not see-through")
	check(body_path(grey) == body_path_of("Something") and body_path(other) == body_path_of("Someone"), "a beast for the one, a figure for the other")
	check(grey.plate.label.text == "Something", "its plate says what MUME says: %s" % grey.plate.label.text)
	grey.weapons.set_weapon("a broadsword")
	grey.weapons.set_shield("a round shield")
	check(held_models(grey) == 0, "it shows nothing in its hands")
	grey.fader.by_materials = true
	grey.fader.apply(0.5)
	check(wears_unseen(grey), "half faded it is still the grey figure")
	grey.fader.apply(0.0)
	grey.set_pose("sleeping")
	check(wears_unseen(grey), "lying down it is still the grey figure")
	var dog_model: Node3D = dog.model
	link.receive('Room.Chars.Update {"desc":"Something is here.","id":16,"name":"Something"}')
	link.receive('Room.Chars.Update {"desc":"Something is here fighting YOU.","flags":["opponent"],"id":14.0}')
	await create_timer(0.3).timeout
	check(dog.model == dog_model, "a creature already known keeps its body when it goes out of sight")
	check(wears_unseen(grey), "fighting it is still the grey figure")
	link.receive('Room.Chars.Update {"desc":"A trained horse is standing here.","id":14.0,"name":"trained horse"}')
	link.receive('Room.Chars.Update {"desc":"A tall man is standing here.","id":15.0,"name":"tall man"}')
	await create_timer(0.3).timeout
	await bodied()
	check(body_path(grey) == body_path_of("trained horse"), "once named it is drawn as the horse it is: %s" % body_path(grey))
	check(not wears_unseen(grey) and not wears_unseen(other), "and nothing of the grey figure stays on it")
	check(grey.plate.label.text == "Trained horse", "its plate says its name: %s" % grey.plate.label.text)
	link.receive('Room.Chars.Add {"id":17,"name":"a shade","type":"npc","position":"standing"}')
	link.receive('Room.Chars.Add {"id":18,"name":"a huge wolfkin wolf","type":"npc","position":"standing"}')
	await bodied()
	var shade: EntityView = occupants.views[17]
	var wolf: EntityView = occupants.views[18]
	var plain: Dictionary = occupants.catalogue.resolve("Someone").duplicate()
	plain.erase("finish")
	shade.rebody(plain, "Shade")
	check(body_path(shade) == body_path_of("Someone"), "another creature takes the unseen person's body: %s" % body_path(shade))
	check(body_path(wolf).get_file().begins_with("Huge_Wolfkin"), "the wolf has the unseen beast's body: %s" % body_path(wolf))
	check(not wears_unseen(shade) and not wears_unseen(wolf), "and both keep their own colours after it")
	await strike()

func body_path_of(name: String) -> String:
	return ModelTextures.resolve(str(occupants.catalogue.resolve(name).get("model", "")))
