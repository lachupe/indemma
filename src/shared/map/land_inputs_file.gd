class_name LandInputsFile
extends RefCounted
const LapSpy_land_inputs_file = preload("res://tools/lap_spy.gd")

const FILE: String = "land_inputs.bin"
const FORMAT: String = "land_inputs"
const VERSION: int = 3

var west: int = 0
var north: int = 0
var width: int = 0
var height: int = 0
var palette: Dictionary = {}
var plate_cuts: Array[Rect2] = []
var held_rooms: Dictionary[String, Dictionary] = {}
var _country := PackedByteArray()
var _rock := PackedByteArray()
var _owned := PackedByteArray()

static func open(folder: String) -> LandInputsFile:
	LapSpy_land_inputs_file.lap("land_inputs_file:20")
	var made := LandInputsFile.new()
	LapSpy_land_inputs_file.lap("land_inputs_file:21")
	var why: String = made.read_in(folder)
	LapSpy_land_inputs_file.lap("land_inputs_file:22")
	if not why.is_empty():
		LapSpy_land_inputs_file.lap("land_inputs_file:23")
		push_warning(why)
		LapSpy_land_inputs_file.lap("land_inputs_file:24")
		return null
	LapSpy_land_inputs_file.lap("land_inputs_file:25")
	return made

func read_in(folder: String) -> String:
	LapSpy_land_inputs_file.lap("land_inputs_file:28")
	var why: String = read(folder.path_join(FILE))
	LapSpy_land_inputs_file.lap("land_inputs_file:29")
	if why.is_empty():
		LapSpy_land_inputs_file.lap("land_inputs_file:30")
		return ""
	LapSpy_land_inputs_file.lap("land_inputs_file:31")
	return "%s %s; bake it again" % [folder.path_join(FILE), why]

func read(path: String) -> String:
	LapSpy_land_inputs_file.lap("land_inputs_file:34")
	var file: CompressedFile = CompressedFile.read(path)
	LapSpy_land_inputs_file.lap("land_inputs_file:35")
	if not file.error.is_empty():
		LapSpy_land_inputs_file.lap("land_inputs_file:36")
		return file.error
	LapSpy_land_inputs_file.lap("land_inputs_file:37")
	var value: Variant = file.value
	LapSpy_land_inputs_file.lap("land_inputs_file:38")
	if not value is Dictionary or (value as Dictionary).get("format") != FORMAT or (value as Dictionary).get("version") != VERSION:
		LapSpy_land_inputs_file.lap("land_inputs_file:39")
		return "is not version %d of %s: the world was baked for another client" % [VERSION, FORMAT]
	LapSpy_land_inputs_file.lap("land_inputs_file:40")
	var made: Dictionary = value
	LapSpy_land_inputs_file.lap("land_inputs_file:41")
	var box: Rect2 = made["box"]
	LapSpy_land_inputs_file.lap("land_inputs_file:42")
	west = roundi(box.position.x)
	LapSpy_land_inputs_file.lap("land_inputs_file:43")
	north = roundi(box.position.y)
	LapSpy_land_inputs_file.lap("land_inputs_file:44")
	width = roundi(box.size.x)
	LapSpy_land_inputs_file.lap("land_inputs_file:45")
	height = roundi(box.size.y)
	LapSpy_land_inputs_file.lap("land_inputs_file:46")
	palette = made["palette"]
	LapSpy_land_inputs_file.lap("land_inputs_file:47")
	plate_cuts.assign(made["plate_cuts"])
	LapSpy_land_inputs_file.lap("land_inputs_file:48")
	held_rooms.clear()
	LapSpy_land_inputs_file.lap("land_inputs_file:49")
	var held: Dictionary = made["held_rooms"]
	LapSpy_land_inputs_file.lap("land_inputs_file:50")
	for frame: Variant in held:
		LapSpy_land_inputs_file.lap("land_inputs_file:51")
		var rooms: Dictionary[String, bool] = {}
		LapSpy_land_inputs_file.lap("land_inputs_file:52")
		for id: Variant in held[frame] as Array:
			LapSpy_land_inputs_file.lap("land_inputs_file:53")
			rooms[str(id)] = true
		LapSpy_land_inputs_file.lap("land_inputs_file:54")
		held_rooms[str(frame)] = rooms
	LapSpy_land_inputs_file.lap("land_inputs_file:55")
	_country = made["country"]
	LapSpy_land_inputs_file.lap("land_inputs_file:56")
	_rock = made["rock"]
	LapSpy_land_inputs_file.lap("land_inputs_file:57")
	_owned = made["owned"]
	LapSpy_land_inputs_file.lap("land_inputs_file:58")
	if _country.size() != width * height or _owned.size() != width * height or not (_rock.is_empty() or _rock.size() == width * height * 4):
		LapSpy_land_inputs_file.lap("land_inputs_file:59")
		return "holds images that are not %d x %d cells" % [width, height]
	LapSpy_land_inputs_file.lap("land_inputs_file:60")
	return ""

func held_in(frame: StringName) -> Dictionary[String, bool]:
	LapSpy_land_inputs_file.lap("land_inputs_file:63")
	if held_rooms.has(str(frame)):
		LapSpy_land_inputs_file.lap("land_inputs_file:64")
		return held_rooms[str(frame)]
	LapSpy_land_inputs_file.lap("land_inputs_file:65")
	var none: Dictionary[String, bool] = {}
	LapSpy_land_inputs_file.lap("land_inputs_file:66")
	return none

func country() -> Image:
	LapSpy_land_inputs_file.lap("land_inputs_file:69")
	return Image.create_from_data(width, height, false, Image.FORMAT_L8, _country)

func has_rock() -> bool:
	LapSpy_land_inputs_file.lap("land_inputs_file:72")
	return not _rock.is_empty()

## The land's own rock at a cell; clear past the land's box.
func rock_at(cell: Vector3i) -> Color:
	LapSpy_land_inputs_file.lap("land_inputs_file:76")
	var column: int = cell.x - west
	LapSpy_land_inputs_file.lap("land_inputs_file:77")
	var row: int = north - cell.y
	LapSpy_land_inputs_file.lap("land_inputs_file:78")
	if _rock.is_empty() or column < 0 or row < 0 or column >= width or row >= height:
		LapSpy_land_inputs_file.lap("land_inputs_file:79")
		return Color.TRANSPARENT
	LapSpy_land_inputs_file.lap("land_inputs_file:80")
	var at: int = (row * width + column) * 4
	LapSpy_land_inputs_file.lap("land_inputs_file:81")
	return Color8(_rock[at], _rock[at + 1], _rock[at + 2])

func region_rock() -> Image:
	LapSpy_land_inputs_file.lap("land_inputs_file:84")
	return null if _rock.is_empty() else Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, _rock)

func owned() -> Image:
	LapSpy_land_inputs_file.lap("land_inputs_file:87")
	return Image.create_from_data(width, height, false, Image.FORMAT_R8, _owned)
