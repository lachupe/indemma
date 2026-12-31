class_name FeatureLayer
extends RefCounted
const LapSpy_feature_layer = preload("res://tools/lap_spy.gd")

const FILE: String = BakeFolder.FEATURES
const ENV: String = "INDEMMA_FEATURES"

var rooms: Dictionary = {}
var path: String = ""
var loaded: bool = false

static func source_path(catalogue: MapCatalogue) -> String:
	LapSpy_feature_layer.lap("feature_layer:12")
	var other: String = OS.get_environment(ENV)
	LapSpy_feature_layer.lap("feature_layer:13")
	return other if not other.is_empty() else MapBake.in_map(catalogue, FILE)

const HELD: StringName = &"feature_layer"

static func of(catalogue: MapCatalogue) -> FeatureLayer:
	LapSpy_feature_layer.lap("feature_layer:18")
	if not catalogue.has_meta(HELD):
		LapSpy_feature_layer.lap("feature_layer:19")
		catalogue.set_meta(HELD, read(source_path(catalogue)))
	LapSpy_feature_layer.lap("feature_layer:20")
	return catalogue.get_meta(HELD) as FeatureLayer

static func read(from: String) -> FeatureLayer:
	LapSpy_feature_layer.lap("feature_layer:23")
	var layer := FeatureLayer.new()
	LapSpy_feature_layer.lap("feature_layer:24")
	layer.path = from
	LapSpy_feature_layer.lap("feature_layer:25")
	if not FileAccess.file_exists(layer.path):
		LapSpy_feature_layer.lap("feature_layer:26")
		return layer
	LapSpy_feature_layer.lap("feature_layer:27")
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(layer.path)
	LapSpy_feature_layer.lap("feature_layer:28")
	if layer.path.ends_with(".gz"):
		LapSpy_feature_layer.lap("feature_layer:29")
		bytes = bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	LapSpy_feature_layer.lap("feature_layer:30")
	var parsed: Variant = JSON.parse_string(bytes.get_string_from_utf8())
	LapSpy_feature_layer.lap("feature_layer:31")
	if parsed is Dictionary and (parsed as Dictionary).get("rooms") is Dictionary:
		LapSpy_feature_layer.lap("feature_layer:32")
		layer.rooms = (parsed as Dictionary)["rooms"]
		LapSpy_feature_layer.lap("feature_layer:33")
		layer.loaded = true
	LapSpy_feature_layer.lap("feature_layer:34")
	return layer

func entries_of(key: String) -> Array:
	LapSpy_feature_layer.lap("feature_layer:37")
	var record: Variant = rooms.get(key)
	LapSpy_feature_layer.lap("feature_layer:38")
	if not record is Dictionary:
		LapSpy_feature_layer.lap("feature_layer:39")
		return []
	LapSpy_feature_layer.lap("feature_layer:40")
	var features: Variant = (record as Dictionary).get("features", [])
	LapSpy_feature_layer.lap("feature_layer:41")
	return features if features is Array else []
