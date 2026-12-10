class_name LandInputsFile
extends RefCounted

const FILE: String = "land_inputs.bin"
const FORMAT: String = "land_inputs"
const VERSION: int = 1
const HELD: StringName = &"land_inputs"
const ROCK: String = "rock_color"
const WRITER: String = "bake/land_inputs.py"

var west: int = 0
var north: int = 0
var width: int = 0
var height: int = 0
var palette: Dictionary = {}
var plate_cuts: Array[Rect2] = []
var _country := PackedByteArray()
var _rock := PackedByteArray()
var _owned := PackedByteArray()

static func of(catalogue: MapCatalogue) -> LandInputsFile:
	if catalogue == null:
		return LandInputsFile.new()
	return of_folder(catalogue, BakeFolder.of_map(catalogue))

static func of_folder(catalogue: MapCatalogue, folder: String) -> LandInputsFile:
	var held: Variant = catalogue.derived_get(HELD, 0)
	if held is LandInputsFile:
		return held
	var made: LandInputsFile = open(folder)
	return catalogue.derived_keep(HELD, 0, made if made != null else LandInputsFile.new()) as LandInputsFile

static func rock_of(catalogue: MapCatalogue) -> Color:
	return of(catalogue).palette.get(ROCK, Color.BLACK) as Color

static func loaded_of(catalogue: MapCatalogue) -> LandInputsFile:
	var held: LandInputsFile = of(catalogue)
	return held if held.loaded() else null

static func open(folder: String) -> LandInputsFile:
	var made := LandInputsFile.new()
	var why: String = made.read(folder.path_join(FILE)) if not folder.is_empty() else "the map has no bake folder"
	if not why.is_empty():
		push_error("LandInputsFile: %s: %s (%s)" % [folder.path_join(FILE), why, WRITER])
		return null
	return made

func loaded() -> bool:
	return width > 0 and height > 0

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
	_country = made["country"]
	_rock = made["rock"]
	_owned = made["owned"]
	if _country.size() != width * height or _owned.size() != width * height or not (_rock.is_empty() or _rock.size() == width * height * 4):
		return "its images are not %d x %d cells" % [width, height]
	return ""

func country() -> Image:
	return Image.create_from_data(width, height, false, Image.FORMAT_L8, _country)

func has_rock() -> bool:
	return not _rock.is_empty()

func region_rock() -> Image:
	return null if _rock.is_empty() else Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, _rock)

func owned() -> Image:
	return Image.create_from_data(width, height, false, Image.FORMAT_R8, _owned)
