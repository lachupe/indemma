class_name ConfigIncludes
extends RefCounted

# The include files of the rules (FEAT.394, ADR 0159; the user, 2026-11-28: "a config can import or include another").
# Any rules file may hold `#include NAME`; the include file NAME is one mixed file of #alias, #bind, #var, #button,
# #action, #gag and #include lines, read as a layer of its own ("include:NAME") laid just under the layer that names it,
# its own includes under it in turn, so that a later file wins:
#
#     default < preset < [Core's includes] < Core < [Character's includes] < Character
#
# NAME is looked for in the player's rules folder first (include/NAME.txt: their own, or one that stands in for a
# shipped one) and then among the shipped ones (data/profiles/include/NAME.txt: the user's own `aza`, the packs `gear`
# and `doors`). A file is laid once, where it is first named; a name that comes round again in its own chain is a cycle,
# and a name no file has is missing: each says so in a notice and is skipped, never stops the rest. An include file is
# read only: what is typed (#alias ...) goes to the Core or the Character profile, which then wins over it.

const SHIPPED: String = "res://data/profiles/include"
## The player's include files, under the rules folder.
const FOLDER: String = "include"
## How deep includes may nest.
const MAX_DEPTH: int = 8

## The rules folder of the player's include files; "" looks among the shipped ones only (a shipped file includes only
## shipped files).
var root: String = ""
## What the last expand() could not lay, a line each.
var notices: PackedStringArray = []

func _init(rules_root: String = "") -> void:
	root = rules_root

## Whether `name` can name an include file: small letters, digits, - and _.
static func valid(name: String) -> bool:
	return not name.is_empty() and InputProfile.slug(name) == name and not (name[0] >= "0" and name[0] <= "9")

## The file of include NAME, the player's before the shipped; "" where there is none.
func path_of(name: String) -> String:
	if not valid(name):
		return ""
	if not root.is_empty():
		var own: String = root.path_join(FOLDER).path_join(name + ".txt")
		if FileAccess.file_exists(own):
			return own
	var shipped: String = SHIPPED.path_join(name + ".txt")
	return shipped if FileAccess.file_exists(shipped) else ""

## Every layer of `layers` with what it includes laid under it, lowest first. Notices in `notices`.
func expand(layers: Array[InputProfile]) -> Array[InputProfile]:
	notices = []
	var seen: Dictionary[String, bool] = {}
	var out: Array[InputProfile] = []
	for layer: InputProfile in layers:
		out.append_array(included_by(layer, seen))
		out.append(layer)
	return out

## The include files `layer` names, each with its own includes under it, lowest first; those in `seen` (laid already)
## are skipped and the ones laid now join it. Notices are added to `notices`.
func included_by(layer: InputProfile, seen: Dictionary[String, bool]) -> Array[InputProfile]:
	var out: Array[InputProfile] = []
	_walk(layer, [], seen, out, layer.name)
	return out

func _walk(layer: InputProfile, chain: Array[String], seen: Dictionary[String, bool], out: Array[InputProfile], owner: String) -> void:
	for name: String in layer.includes:
		if name in chain:
			notices.append("%s: #include %s is a cycle (%s > %s), skipped" % [layer.name, name, " > ".join(chain), name])
			continue
		if seen.has(name):
			continue
		if chain.size() >= MAX_DEPTH:
			notices.append("%s: #include %s is more than %d includes deep, skipped" % [layer.name, name, MAX_DEPTH])
			continue
		var path: String = path_of(name)
		if path.is_empty():
			notices.append("%s: #include %s: no include file of that name (%s, %s), skipped" % [layer.name, name,
				root.path_join(FOLDER).path_join(name + ".txt") if not root.is_empty() else "-", SHIPPED.path_join(name + ".txt")])
			continue
		seen[name] = true
		var made := InputProfile.new()
		made.name = "include:" + name
		made.under = owner
		made.path = path
		notices.append_array(made.read_text(FileAccess.get_file_as_string(path), path.get_file()))
		var deeper: Array[String] = chain.duplicate()
		deeper.append(name)
		_walk(made, deeper, seen, out, owner)
		out.append(made)
