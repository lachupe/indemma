class_name EdgeWay
extends RefCounted

var key: String = ""
var a: String = ""
var b: String = ""
var dir_a: String = ""
var dir_b: String = ""
var exit_a: bool = false
var exit_b: bool = false
var closure_a: Dictionary = {}
var closure_b: Dictionary = {}
var runs_a: Dictionary = {}
var runs_b: Dictionary = {}
var passage: String = "none"
var way_kind: String = ""
var door: Dictionary = {}
var doorway_prop: Dictionary = {}
var portal: Dictionary = {}
var arch: Dictionary = {}
var home: Dictionary = {}
var way: Dictionary = {}
var discovery: Dictionary = {}
var one_way: bool = false
var one_way_kind: String = ""
var high_face: String = ""
var cue: String = ""
var class_pair: String = ""
var evidence: Dictionary = {}
var kind: String = ""
var kind_by: String = ""
var through: bool = false
var beside: String = ""
var far: String = ""
var bent: bool = false
var loop: bool = false
var unmapped: bool = false
var also: PackedStringArray = []
var kit_facts: Dictionary = {}
var annotated: bool = false

const CLOSED: String = "closed"
const OPEN: String = "open"
const OPENING: String = "opening"
const DRAWN: String = "drawn"
const VERTICAL: String = "vertical"
const VOID: String = "void"
const KINDS: Array[String] = [CLOSED, OPEN, OPENING, DRAWN, VERTICAL, VOID]
const DEFAULTS: String = "edge"
const READ: Array[StringName] = [&"key", &"a", &"b", &"dir_a", &"dir_b", &"exit_a", &"exit_b", &"closure_a", &"closure_b", &"runs_a", &"runs_b",
	&"passage", &"way_kind", &"door", &"doorway_prop", &"portal", &"arch", &"home", &"way", &"discovery", &"one_way", &"one_way_kind", &"high_face",
	&"cue", &"class_pair", &"kind", &"kind_by", &"through", &"beside", &"far", &"bent"]
const KIT_FIELDS: PackedStringArray = ["outdoors_a", "eased", "kit_a", "kit_b", "outside_kit", "outside_bare", "side_kit", "doorway",
	"climb_doorway"]

func to_dict() -> Dictionary:
	return {"key": key, "a": a, "b": b, "dir_a": dir_a, "dir_b": dir_b, "exit_a": exit_a, "exit_b": exit_b,
		"closure_a": closure_a, "closure_b": closure_b, "runs_a": runs_a, "runs_b": runs_b, "passage": passage, "way_kind": way_kind, "door": door,
		"doorway_prop": doorway_prop, "portal": portal, "arch": arch, "home": home, "way": way, "discovery": discovery, "one_way": one_way,
		"one_way_kind": one_way_kind, "high_face": high_face, "cue": cue, "class_pair": class_pair,
		"kind": kind, "kind_by": kind_by, "through": through}.merged({"beside": beside} if not beside.is_empty() else {}) \
		.merged({"far": far, "bent": bent} if not far.is_empty() else {})

static func from_dict(data: Dictionary, base: Dictionary = {}) -> EdgeWay:
	var edge := EdgeWay.new()
	for field: StringName in READ:
		var held: Variant = data.get(field, base.get(field))
		if held != null:
			edge.set(field, held)
	for field: String in KIT_FIELDS:
		if data.has(field):
			edge.kit_facts[field] = data[field]
	edge.annotated = true
	return edge

func far_of(id: String) -> String:
	if id == a and exit_a:
		return far if b.is_empty() else b
	if id == b and exit_b:
		return a
	return ""

func face_of(id: String) -> String:
	if id == a:
		return "a"
	if id == b:
		return "b"
	return ""

func closure_of(id: String) -> Dictionary:
	return closure_a if id == a else (closure_b if id == b else {})

func runs_of(id: String, direction: String) -> Dictionary:
	return runs_a if id == a and direction == dir_a else (runs_b if id == b and direction == dir_b else {})

static func closed(closure: Dictionary) -> bool:
	return not closure.is_empty() and str(closure.get("kind", "none")) != "none"
