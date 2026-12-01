class_name PropFates
extends RefCounted

## Room meta: item id -> why the item (or a copy of it) stands nowhere. Read by tools/props_placed_dump.gd.
const META: StringName = &"prop_fates"

## `items` without those `gone` names, each of them recorded in `fates` with `why`.
static func lose(items: Array[Dictionary], fates: Dictionary, why: String, gone: Callable) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	for item: Dictionary in items:
		if bool(gone.call(item)):
			fates[str(item["id"])] = why
		else:
			kept.append(item)
	return kept

