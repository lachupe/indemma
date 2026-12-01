class_name TreeSpecies
extends RefCounted
## The kit-trees trial's round-2 choice of tree (FEAT.321, data/props/tree_trial.json's `species` and `regions`): which of the
## kit's trees a room's words name, a region's mix of them, and a region's colour over the room's palette. NatureKit's trial
## (trial_trees(), trial_deep()) and DressingLook ask; everything here is {} / "" while the trial is off.

## Which of the trial's trees a room's words name (FEAT.321 round 2: "a room naming a tree gets that tree first"): the
## model of the trial's `species` row (a pattern of tree words, matched whole-word on the room's name and description as
## NatureKit.read_mood() reads them, and the model it draws) whose words come first in the text, "" where none is named or the
## trial is off. A species the kit has no model of names its nearest (the rows' fallbacks: spruce -> fir, ash -> beech, ...).
static func room_species(catalogue: MapCatalogue, room_id: String) -> String:
	var rows: Variant = NatureKit.tree_trial().get("species", [])
	if not rows is Array or (rows as Array).is_empty():
		return ""
	var room: Dictionary = catalogue.rooms.get(room_id, {})
	return read_species(str(room.get("name", "")), MapCatalogue.first_field(room, "description"), rows)

## The model of the first of `rows` ([pattern, model] each) whose words come first in a room's name and description.
static func read_species(name: String, description: String, rows: Array) -> String:
	var text: String = RoomWords.normalize(name + ". " + description.replace("\n", " "))
	var best: String = ""
	var at: int = -1
	for row: Variant in rows:
		if not row is Array or (row as Array).size() < 2:
			continue
		var hit: RegExMatch = WordLists.compiled("\\b(?:%s)\\b" % str(row[0])).search(text)
		if hit != null and (at < 0 or hit.get_start() < at):
			at = hit.get_start()
			best = str(row[1])
	return best

## What the trial's `regions` row of a region says for `key` (a look's trees, `deep`), `otherwise` where it says none:
## each region's mix of the kit's trees from its rooms' readings (FEAT.321, the batch notes' counts). Only the `default`
## wood asks: the hand woods keep their own lists.
static func region_value(wood: Dictionary, region: String, key: String, otherwise: Variant) -> Variant:
	if not NatureKit.is_default_wood(wood) or region.is_empty():
		return otherwise
	var row: Variant = (NatureKit.tree_trial().get("regions", {}) as Dictionary).get(region, {})
	return (row as Dictionary).get(key, otherwise) if row is Dictionary else otherwise

## How a kit tree is coloured over the room's palette (`tint`, `saturation`, `lift`) in a room of a wood of the trial: the
## wood's own word, else its region's (the trial's `regions`: Mirkwood's dark blue-green), else the trial's.
static func tone(wood: Dictionary, region: String, key: String, otherwise: Variant) -> Variant:
	if wood.has(key):
		return wood[key]
	var row: Variant = (NatureKit.tree_trial().get("regions", {}) as Dictionary).get(region, {})
	if row is Dictionary and (row as Dictionary).has(key):
		return row[key]
	return NatureKit.tree_trial().get(key, otherwise)

## The trees a wood's room of look `variant` mixes: its region's line (region_value()) where the default wood names one, else
## the wood's line for the look; a conifer wood (2) takes the broadleaf line where no conifer one is named.
static func look_trees(wood: Dictionary, region: String, variant: int) -> Variant:
	var lines: Dictionary = NatureKit.trial_value(wood, "trees", {})
	var look: String = "0" if variant == 2 and not lines.has("2") else str(variant)
	return region_value(wood, region, look, lines.get(look, []))

## The kit's trees `looks` (NatureKit.trial_looks()) has for a classic tree's look (NatureKit.classic_look()): a conifer takes
## the broadleaf's where the trial names no conifer; [] for none.
static func look_of(looks: Dictionary, piece: String) -> Array:
	var look: String = NatureKit.classic_look(piece)
	if look == "2" and not looks.has("2"):
		look = "0"
	return looks.get(look, [])
