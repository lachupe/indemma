class_name FeatureLayer
extends RefCounted


const PATH: String = "res://data/world/features.json.gz"
const ENV: String = "INDEMMA_FEATURES"

var rooms: Dictionary = {}
var path: String = ""
var loaded: bool = false

static func source_path() -> String:
	var other: String = OS.get_environment(ENV)
	return other if not other.is_empty() else PATH

const HELD: StringName = &"feature_layer"

static func of(overlay: MapOverlay) -> FeatureLayer:
	if not overlay.has_meta(HELD):
		overlay.set_meta(HELD, read())
	return overlay.get_meta(HELD) as FeatureLayer

static func read(from: String = "") -> FeatureLayer:
	var layer := FeatureLayer.new()
	layer.path = from if not from.is_empty() else source_path()
	if not FileAccess.file_exists(layer.path):
		return layer
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(layer.path)
	if layer.path.ends_with(".gz"):
		bytes = bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	var parsed: Variant = JSON.parse_string(bytes.get_string_from_utf8())
	if parsed is Dictionary and (parsed as Dictionary).get("rooms") is Dictionary:
		layer.rooms = (parsed as Dictionary)["rooms"]
		layer.loaded = true
	return layer

func entries_of(key: String) -> Array:
	var record: Variant = rooms.get(key)
	if not record is Dictionary:
		return []
	var features: Variant = (record as Dictionary).get("features", [])
	return features if features is Array else []
