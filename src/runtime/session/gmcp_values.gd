class_name GmcpValues
extends RefCounted

# The game's data as the commands read it (FEAT.369; the user, 2026-11-28: "The read only values should all be under
# the $gmcp. Dont take "free" names"; ADR 0162): `$gmcp.<Package>.<field>` is a scalar of a package MUME's GMCP or
# MMapper carried, as the client holds it now. `$gmcp.Char.Vitals.hp`, `$gmcp.Room.Info.name`,
# `$gmcp.MMapper.Map.Position.area`; a list by its index (`$gmcp.Group.Set.0.name`). A field with a dash is written
# in braces: `${gmcp.Char.StatusVars.next-level-xp}`.
#
# One holder per package: a package a reader merges (Char.Vitals and Char.StatusVars, which MUME sends as what
# changed) is read from that reader (`holders`, CharVitals' dictionaries); any other is its last payload as it came.
# Only scalars are values: a field that holds a dictionary or a list, or one nobody sent, is null (the engine reads
# it as empty with a notice). Forgotten with the session's readers (SessionReaders.forget()).
#
# tests/command_engine_smoke.gd

const ROOT: String = "gmcp"

## Package -> its last payload, as the link received it.
var last: Dictionary[String, Variant] = {}
## Package -> Callable() -> Variant: where a merging reader holds it.
var holders: Dictionary[String, Callable] = {}
## The link's decoder (listen()): only the names it knows are kept.
var _decoder: ProtocolDecoder = null

func listen(link: MumeLink) -> void:
	_decoder = link.decoder
	PackageRouter.of(link).on_every(receive)

## Kept for known packages only (ADR 0223): the link's decoder lets no other through, and a stand-in that does leaves
## nothing here.
func receive(package: String, payload: Variant) -> void:
	if _decoder == null or _decoder.knows(package):
		last[package] = payload

func forget() -> void:
	last.clear()

## Whether `name` is under the root: "gmcp" or "gmcp.…".
static func is_ours(name: String) -> bool:
	return name == ROOT or name.begins_with(ROOT + ".")

## The value `name` ("gmcp.Char.Vitals.hp") stands for, as text; null where no package holds a scalar there. The
## package is the longest known name the path begins with, so packages with dots in their names are found whole.
func value(name: String) -> Variant:
	if not name.begins_with(ROOT + "."):
		return null
	var parts: PackedStringArray = name.substr(ROOT.length() + 1).split(".")
	for cut: int in range(parts.size(), 0, -1):
		var package: String = ".".join(parts.slice(0, cut))
		if holders.has(package) or last.has(package):
			return scalar(walk(held(package), parts.slice(cut)))
	return null

func held(package: String) -> Variant:
	return holders[package].call() if holders.has(package) else last.get(package)

## `held` followed down `path`: a dictionary by key, a list by index; null where the path leaves it.
static func walk(held: Variant, path: PackedStringArray) -> Variant:
	var at: Variant = held
	for step: String in path:
		if at is Dictionary and (at as Dictionary).has(step):
			at = (at as Dictionary)[step]
		elif at is Array and step.is_valid_int() and int(step) >= 0 and int(step) < (at as Array).size():
			at = (at as Array)[int(step)]
		else:
			return null
	return at

static func flat(root: String, payload: Variant) -> Dictionary:
	var out: Dictionary = {}
	_flatten(root, payload, out)
	return out

static func _flatten(name: String, held_there: Variant, out: Dictionary) -> void:
	if held_there is Dictionary:
		var fields: Dictionary = held_there
		for key: Variant in fields:
			_flatten("%s.%s" % [name, key], fields[key], out)
	elif held_there is Array:
		var entries: Array = held_there
		for at: int in range(entries.size()):
			_flatten("%s.%d" % [name, at], entries[at], out)
	else:
		var found: Variant = scalar(held_there)
		if found != null:
			out[name] = found

## A scalar as a command reads it: a whole number without its ".0", true and false as words; null for none.
static func scalar(found: Variant) -> Variant:
	match typeof(found):
		TYPE_STRING, TYPE_STRING_NAME:
			return str(found)
		TYPE_INT:
			return str(found)
		TYPE_FLOAT:
			var number: float = found
			return str(int(number)) if number == roundf(number) and absf(number) < 1e15 else str(number)
		TYPE_BOOL:
			return "true" if bool(found) else "false"
	return null
