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

func send(_package: String, _payload: Variant) -> bool:
	return false

func use_map(_map: MapCatalogue) -> void:
	pass

func poll() -> void:
	pass

func keep_wire(_on: bool) -> void:
	pass

func no_wire() -> String:
	return "only MMapper's built-in core hears MUME's own bytes: this game is connected to a separate MMapper"

func target(_url: String) -> String:
	return ""

func peer_name() -> String:
	return "MMapper"

func probes_port() -> bool:
	return false

func unavailable() -> String:
	return ""
