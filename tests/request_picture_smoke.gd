# tier: fast
extends "res://tests/test_support.gd"

# FEAT.363: the picture a map request may carry. The grab draws only the 3D view (a SubViewport of the game's own 3D
# world and a copy of its camera: no HUD, chat or log text can be in it), at most 1920 px wide; the WebP fits 1 MB and
# aims at 300 KB; FindsShare asks (Yes / No / Always / Never), keeps the choice, holds the picture beside its record in the
# outbox and uploads it after the record, leaving the outbox only on success. No network, no drawing (headless).

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func request(id: String) -> Dictionary:
	return {"schema_version": 1, "request_id": id, "created_at": "2026-11-27T10:00:00Z", "description": "this wall is wrong",
		"map": {"source": "fixture.xml", "name": "fixture.xml", "sha256": "a".repeat(64)}, "rooms": [], "context": {}}

func gradient(width: int, height: int) -> Image:
	var image := Image.create_empty(16, 9, false, Image.FORMAT_RGB8)
	for y: int in 9:
		for x: int in 16:
			image.set_pixel(x, y, Color(x / 15.0, y / 8.0, 0.4))
	image.resize(width, height, Image.INTERPOLATE_BILINEAR)
	return image

func noise(width: int, height: int) -> Image:
	return Image.create_from_data(width, height, false, Image.FORMAT_RGB8, Crypto.new().generate_random_bytes(width * height * 3))

func run() -> void:
	check_encoding()
	check_view()
	check_flow()
	print("request_picture_smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

func check_encoding() -> void:
	var smooth: Dictionary = RequestPicture.encode(gradient(2560, 1440))
	check(not smooth.is_empty() and smooth["width"] == RequestPicture.WIDTH and smooth["height"] == 1080,
		"a wide view is scaled to at most 1920 px, keeping its shape")
	var bytes: PackedByteArray = smooth["bytes"]
	check(bytes.size() <= RequestPicture.TARGET and bytes.slice(0, 4).get_string_from_ascii() == "RIFF"
		and bytes.slice(8, 12).get_string_from_ascii() == "WEBP", "a plain view is a WebP within the 300 KB target")
	var busy: Dictionary = RequestPicture.encode(noise(1920, 1080))
	check(not busy.is_empty() and (busy["bytes"] as PackedByteArray).size() <= RequestPicture.HARD_CAP,
		"even the busiest view fits the 1 MB hard cap (quality, then size, lowered)")
	check(RequestPicture.encode(null).is_empty() and RequestPicture.encode(Image.new()).is_empty(), "no image, no picture")

func check_view() -> void:
	var source := SubViewport.new()
	source.size = Vector2i(2560, 1440)
	source.own_world_3d = true
	var camera := Camera3D.new()
	camera.fov = 61.0
	camera.position = Vector3(3, 4, 5)
	source.add_child(camera)
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	source.add_child(box)
	var hud := CanvasLayer.new()
	var chat := Label.new()
	chat.text = "Idwar tells you 'secret'"
	hud.add_child(chat)
	source.add_child(hud)
	root.add_child(source)
	camera.make_current()
	var view: SubViewport = RequestPicture.view_of(source)
	check(view != null and view.world_3d == source.find_world_3d(), "the grab draws the game's own 3D world")
	if view != null:
		var kinds: Array[String] = []
		for child: Node in view.get_children():
			kinds.append(child.get_class())
		check(kinds == ["Camera3D"] and view.world_2d != source.world_2d,
			"the grab holds only a camera and a 2D world of its own: no HUD, chat or log text can be in it")
		var copy: Camera3D = view.get_child(0)
		check(copy.transform.origin.is_equal_approx(camera.global_transform.origin) and is_equal_approx(copy.fov, 61.0),
			"the grab sees what the player's camera sees, as it was when #createticket was typed")
		check_eq(view.size, Vector2i(1920, 1080), "the grab is drawn at most 1920 px wide")
		view.free()
	check(RequestPicture.view_of(null) == null, "no view, no grab")
	camera.look_at(camera.position + Vector3(1, -1, 0))
	var facts: Dictionary = RequestPicture.camera_facts(camera)
	check(is_equal_approx(float(facts["heading_degrees"]), 90.0) and is_equal_approx(float(facts["looking_down_degrees"]), 45.0),
		"the camera's facts name its heading (east is 90) and how far it looks down, for the reader at intake")
	root.remove_child(source)
	source.free()

func check_flow() -> void:
	var folder: String = OS.get_user_data_dir().path_join("request_picture_smoke_%d" % Time.get_ticks_usec())
	var share := FindsShare.new()
	share.root = folder
	share.load_config()
	share.set_joined(true)
	var grabs: Array[int] = [0]
	share.grab = func() -> Image:
		grabs[0] += 1
		return gradient(640, 360)
	check_eq(share.picture_mode, FindsShare.PICTURE_ASK, "a fresh install asks before adding a picture")

	var first: String = "1".repeat(32)
	var asked: Dictionary = share.queue_request(request(first))
	check(str(asked["message"]).contains("picture") and share.outbox().is_empty() and share.asking.size() == 1 and grabs[0] == 1,
		"ask: the view is taken at once, the request waits for the answer")
	share.picture_dialog.confirmed.emit()
	var outbox: String = folder.path_join("outbox")
	check(share.outbox().size() == 1 and FileAccess.file_exists(outbox.path_join(first + FindsShare.PICTURE_SUFFIX)), "Yes: the request is queued with its picture beside it")
	var record: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(share.outbox()[0]))
	check(record["payload"]["picture"]["format"] == "webp" and int(record["payload"]["picture"]["width"]) == 640,
		"the record says a picture goes with it")
	check(share.pictures().is_empty(), "the picture waits until its record is taken")

	var second: String = "2".repeat(32)
	share.queue_request(request(second))
	share.picture_dialog.canceled.emit()
	check(share.outbox().size() == 2 and not FileAccess.file_exists(outbox.path_join(second + FindsShare.PICTURE_SUFFIX)), "No: queued without a picture")

	var third: String = "3".repeat(32)
	share.queue_request(request(third))
	# FEAT.438 slice 2: Send without picture with the lasting choice ticked is Never.
	check(share.picture_dialog.get_ok_button().text == "Attach picture" and not share.picture_dialog.get_cancel_button().visible,
		"the answers say what they do: Attach picture, Send without picture")
	share.picture_dialog.remember.button_pressed = true
	share.picture_dialog.custom_action.emit(RequestPictureDialog.WITHOUT)
	check(share.picture_mode == FindsShare.PICTURE_NEVER and not FileAccess.file_exists(outbox.path_join(third + FindsShare.PICTURE_SUFFIX)),
		"Never: no picture, and the choice is kept")
	var fourth: String = "4".repeat(32)
	var never: Dictionary = share.queue_request(request(fourth))
	check(str(never["message"]).contains("queued") and share.asking.is_empty() and grabs[0] == 3, "never: no question, no grab")

	share.set_picture_mode(FindsShare.PICTURE_ALWAYS)
	var fifth: String = "5".repeat(32)
	var always: Dictionary = share.queue_request(request(fifth))
	check(str(always["message"]).contains("with a picture") and share.asking.is_empty()
		and FileAccess.file_exists(outbox.path_join(fifth + FindsShare.PICTURE_SUFFIX)), "always: no question, the picture goes with it")
	var later := FindsShare.new()
	later.root = folder
	later.load_config()
	check_eq(later.picture_mode, FindsShare.PICTURE_ALWAYS, "the picture choice is kept over a restart (Settings › Data and logs)")
	later.free()

	check_held(folder)

	share.batch = share.outbox()
	share.took_records(200, {"accepted": [first, second, third, fourth], "duplicate": [],
		"rejected": [{"id": fifth, "reason": "too many links"}]})
	check(share.outbox().is_empty() and share.pictures() == [outbox.path_join(first + FindsShare.PICTURE_SUFFIX)],
		"once its record is taken, the picture waits for its own upload")
	check(FileAccess.file_exists(folder.path_join("rejected").path_join(fifth + FindsShare.PICTURE_SUFFIX)), "a refused record's picture goes with it to rejected/")
	var stored: PackedByteArray = Marshalls.base64_to_raw(FileAccess.get_file_as_string(share.pictures()[0]))
	check(stored.slice(8, 12).get_string_from_ascii() == "WEBP", "the outbox keeps the WebP bytes the upload sends")
	share.batch = share.pictures()
	share.took_picture(503)
	check_eq(share.pictures().size(), 1, "no answer: the picture stays for later")
	share.batch = share.pictures()
	share.took_picture(200)
	check(share.pictures().is_empty() and not FileAccess.file_exists(outbox.path_join(first + FindsShare.PICTURE_SUFFIX)), "uploaded: the picture leaves the outbox")
	share.free()

	for sub: String in ["outbox", "rejected", ""]:
		var path: String = folder.path_join(sub)
		for name: String in DirAccess.get_files_at(path):
			DirAccess.remove_absolute(path.path_join(name))
		DirAccess.remove_absolute(path)

## FIX.919: a request typed out of the program takes the view at once; on Join it goes the picture path every request
## goes (ask: the question comes, Attach sends the view as it was when typed); in "never" no grab and no question.
func check_held(base: String) -> void:
	var folder: String = base + "-held"
	var share := FindsShare.new()
	share.root = folder
	share.load_config()
	var grabs: Array[int] = [0]
	share.grab = func() -> Image:
		grabs[0] += 1
		return gradient(320, 180)
	var id: String = "6".repeat(32)
	var waiting: Dictionary = share.queue_request(request(id))
	check(str(waiting["message"]).contains("join") and share.held.size() == 1 and grabs[0] == 1 and share.asking.is_empty(),
		"held for the program: the view is taken when the request is typed, no picture question yet")
	share.dialog.confirmed.emit()
	check(share.enabled and share.held.is_empty() and share.asking.size() == 1 and share.outbox().is_empty() and grabs[0] == 1,
		"Join: the held request asks the picture question, with the view already taken")
	share.picture_dialog.confirmed.emit()
	var outbox: String = folder.path_join("outbox")
	check(share.outbox().size() == 1 and FileAccess.file_exists(outbox.path_join(id + FindsShare.PICTURE_SUFFIX)),
		"Attach: the held request goes with the picture of the view as it was when typed")
	share.set_joined(false)
	share.set_picture_mode(FindsShare.PICTURE_NEVER)
	var never: String = "7".repeat(32)
	share.queue_request(request(never))
	share.set_joined(true)
	check(grabs[0] == 1 and share.asking.is_empty() and share.outbox().size() == 2
		and not FileAccess.file_exists(outbox.path_join(never + FindsShare.PICTURE_SUFFIX)),
		"never: a held request goes on Join with no grab and no question")
	share.free()
	for sub: String in ["outbox", "rejected", ""]:
		var path: String = folder.path_join(sub)
		for name: String in DirAccess.get_files_at(path):
			DirAccess.remove_absolute(path.path_join(name))
		DirAccess.remove_absolute(path)
