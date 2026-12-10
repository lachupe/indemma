class_name LinkTransport
extends RefCounted

var kind: String = ""
var link: MumeLink = null

func open(_url: String) -> void:
	pass

func close() -> void:
	pass

func release() -> void:
	close()

func is_open() -> bool:
	return false

func send(_package: String, _payload: Variant) -> void:
	pass

func use_map(_map: MapCatalogue) -> void:
	pass

func poll() -> void:
	pass

func target(_url: String) -> String:
	return ""

func peer_name() -> String:
	return "MMapper"

func probes_port() -> bool:
	return false

func unavailable() -> String:
	return ""
