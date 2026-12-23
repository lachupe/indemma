class_name LandInputsFile
extends RefCounted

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
	var made := LandInputsFile.new()
	var why: String = made.read_in(folder)
	if not why.is_empty():
		push_warning(why)
		return null
	return made

func read_in(folder: String) -> String:
	var why: String = read(folder.path_join(FILE))
	if why.is_empty():
		return ""
	return "%s %s: the world was baked for another client; bake it again" % [folder.path_join(FILE), why]

func read(path: String) -> String:
	var file := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_DEFLATE)
	if file == null:
		return "cannot be read"
	var value: Variant = file.get_var()
	if not value is Dictionary or (value as Dictionary).get("format") != FORMAT or (value as Dictionary).get("version") != VERSION:
		return "not version %d of %s" % [VERSION, FORMAT]
	var made: Dictionary = value
	var box: Rect2 = made["box"]
	west = roundi(box.position.x)
	north = roundi(box.position.y)
	width = roundi(box.size.x)
	height = roundi(box.size.y)
	palette = made["palette"]
	plate_cuts.assign(made["plate_cuts"])
	held_rooms.clear()
	var held: Dictionary = made["held_rooms"]
	for frame: Variant in held:
		var rooms: Dictionary[String, bool] = {}
		for id: Variant in held[frame] as Array:
			rooms[str(id)] = true
		held_rooms[str(frame)] = rooms
	_country = made["country"]
	_rock = made["rock"]
	_owned = made["owned"]
	if _country.size() != width * height or _owned.size() != width * height or not (_rock.is_empty() or _rock.size() == width * height * 4):
		return "its images are not %d x %d cells" % [width, height]
	return ""

func held_in(frame: StringName) -> Dictionary[String, bool]:
	if held_rooms.has(str(frame)):
		return held_rooms[str(frame)]
	var none: Dictionary[String, bool] = {}
	return none

func country() -> Image:
	return Image.create_from_data(width, height, false, Image.FORMAT_L8, _country)

func has_rock() -> bool:
	return not _rock.is_empty()

## The land's own rock at a cell; clear past the land's box.
func rock_at(cell: Vector3i) -> Color:
	var column: int = cell.x - west
	var row: int = north - cell.y
	if _rock.is_empty() or column < 0 or row < 0 or column >= width or row >= height:
		return Color.TRANSPARENT
	var at: int = (row * width + column) * 4
	return Color8(_rock[at], _rock[at + 1], _rock[at + 2])

func region_rock() -> Image:
	return null if _rock.is_empty() else Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, _rock)

func owned() -> Image:
	return Image.create_from_data(width, height, false, Image.FORMAT_R8, _owned)
