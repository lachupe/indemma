# tier: fast
extends "res://tests/test_support.gd"

const HERE: Array[int] = [11, 12, 13]
const NAMES: PackedStringArray = ["an orc", "a warg", "a soldier", "a dwarf"]

class Wire extends LinkTransport:
	var coming: Array = []

	func is_open() -> bool:
		return true

	func poll() -> void:
		var now: Array = coming
		coming = []
		for pair: Array in now:
			link.receive("%s %s" % [pair[0], JSON.stringify(pair[1])])

class Listener:
	var link := MumeLink.new()
	var wire := Wire.new()
	var chars := RoomChars.new()
	var crowd := RoomOccupants.new()

	func _init(root: Node) -> void:
		wire.link = link
		link.transport = wire
		link.held = true
		for node: Node in [link, chars, crowd]:
			root.add_child(node)
		chars.listen(link)
		crowd.bind(chars)

	func at_once(packages: Array) -> void:
		for pair: Array in packages:
			link.receive("%s %s" % [pair[0], JSON.stringify(pair[1])])

	func in_a_frame(packages: Array) -> void:
		wire.coming = packages
		link.process_frame_work(0.0)

	func free_all() -> void:
		for node: Node in [crowd, chars, link]:
			node.queue_free()

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failed = true
		push_error(message)

func person(id: int, position: String = "standing") -> Dictionary:
	return {"id": id, "name": NAMES[id % NAMES.size()], "type": "npc", "position": position}

func room(ids: Array[int]) -> Array:
	return [Protocol.ROOM_CHARS_SET, ids.map(func(id: int) -> Dictionary: return person(id))]

func line(text: String) -> Array:
	return [Protocol.MMAPPER_TERMINAL_OUTPUT, {"text": text, "source": "mud", "goAhead": false}]

func drawn(side: Listener) -> Array[int]:
	var ids: Array[int] = side.crowd.views.keys()
	ids.sort()
	return ids

func run() -> void:
	await text_before_figures()
	await asked_for_is_there()
	await passed_through_never_drawn()
	await left_before_the_step()
	await same_as_at_once()
	await held_reads_nothing()
	print("late people smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func text_before_figures() -> void:
	var side := Listener.new(root)
	var told: Array = []
	PackageRouter.of(side.link).on_terminal(func(text: String, _source: String, _go: bool) -> void:
		told.append([text, side.chars.occupants.size(), side.crowd.behind()]))
	await process_frame
	side.in_a_frame([room(HERE), line("Three stand here.")])
	check(told == [["Three stand here.", 3, true]], "the text is read with the room's people known and none of them built yet: %s" % str(told))
	check(side.link.late.waiting() and drawn(side).is_empty(), "the frame that shows the text builds nobody")
	check(RoomOccupantsDrawn.undrawn(side.crowd) == 0, "nobody is called undrawn while the crowd is only late")
	await process_frame
	side.in_a_frame([])
	check(drawn(side) == HERE and not side.link.late.waiting(), "the next frame builds them")
	check(side.link.late.forced == 0, "nothing had to be built early")
	side.free_all()

func asked_for_is_there() -> void:
	var side := Listener.new(root)
	var found: Array[bool] = []
	PackageRouter.of(side.link).on_terminal(func(_text: String, _source: String, _go: bool) -> void:
		found.append(side.crowd.view_of(12) != null))
	await process_frame
	side.in_a_frame([room(HERE), line("The orc hits you.")])
	check(found == [true] and side.link.late.forced == 1, "a reader that needs a figure in the same delivery gets it")
	side.free_all()

func passed_through_never_drawn() -> void:
	var side := Listener.new(root)
	var resets: Array[int] = []
	side.chars.late_reset.connect(func() -> void: resets.append(side.chars.occupants.size()))
	await process_frame
	side.in_a_frame([room(HERE), [Protocol.ROOM_CHARS_ADD, person(14)], [Protocol.ROOM_INFO, {"id": 2}], room([21, 22] as Array[int])])
	await process_frame
	side.in_a_frame([])
	check(resets == [2] and drawn(side) == [21, 22], "a room left again within one delivery is never built: %s, %s" % [str(resets), str(drawn(side))])
	side.free_all()

func left_before_the_step() -> void:
	var side := Listener.new(root)
	side.at_once([room(HERE)])
	var gone: Array = []
	side.chars.late_removed.connect(func(id: int, _mob: Dictionary) -> void: gone.append([id, side.chars.occupants.size()]))
	await process_frame
	side.in_a_frame([[Protocol.ROOM_CHARS_REMOVE, 12], [Protocol.ROOM_INFO, {"id": 2}], room([21] as Array[int])])
	check(gone.is_empty() and side.link.late.waiting(), "the room left is not drawn again before the new one's text: %s" % str(gone))
	await process_frame
	side.in_a_frame([])
	check(drawn(side) == [21], "then the new room stands")
	side.free_all()

func held_reads_nothing() -> void:
	var side := Listener.new(root)
	side.wire.coming = [room(HERE)]
	await process_frame
	await process_frame
	check(side.chars.order.is_empty() and not side.wire.coming.is_empty(), "a held link leaves what waits unread")
	side.link.held = false
	await process_frame
	await process_frame
	check(side.chars.order.size() == HERE.size() and side.wire.coming.is_empty(), "and reads it when it is let go")
	side.free_all()

func same_as_at_once() -> void:
	var late := Listener.new(root)
	var straight := Listener.new(root)
	var draw := RandomNumberGenerator.new()
	draw.seed = 307
	var next: int = 30
	for step: int in 60:
		var packages: Array = []
		for turn: int in draw.randi_range(1, 6):
			var known: Array = straight.chars.order
			var pick: int = known[draw.randi() % known.size()] if not known.is_empty() else -1
			match draw.randi_range(0, 4):
				0:
					next += 3
					packages.append([Protocol.ROOM_INFO, {"id": next}])
					packages.append(room([next, next + 1] as Array[int]))
				1, 2:
					next += 1
					packages.append([Protocol.ROOM_CHARS_ADD, person(next)])
				3:
					packages.append([Protocol.ROOM_CHARS_REMOVE, pick])
				4:
					packages.append([Protocol.ROOM_CHARS_UPDATE, {"id": pick, "position": "sitting"}])
		await process_frame
		straight.at_once(packages)
		late.in_a_frame(packages)
		await process_frame
		late.in_a_frame([])
		if drawn(late) != drawn(straight) or late.chars.order != straight.chars.order:
			check(false, "step %d: late draws %s, at once %s, after %s" % [step, str(drawn(late)), str(drawn(straight)), str(packages)])
			break
	check(drawn(late) == drawn(straight), "sixty mixed deliveries end with the same people drawn")
	late.free_all()
	straight.free_all()
