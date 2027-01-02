extends RefCounted

# The light the player's figure carries, the one place that decides it (FIX.844; the user, 2026-12-03: "So nit render
# the lantern on a figure in real game, may be unless char is holding a lantern for real. Other light sources are magic
# staff, red ruby (on belt for example)").
#
# In the real game it comes from MUME's equipment listing (MMapper.Char.Equipment): the thing "used as light" (MUME's
# light slot), or a light source held or worn on the belt (ItemClassifier.light_of(): its kind, or MUME's words on it).
# It is drawn as what it is, by the item catalogue's kind: a lantern, a torch, a staff, a gem (its colour from its name:
# a red ruby burns red), and it glows only while it gives light (the user: "And chars light may be on the belt, but
# covered, snuff, out of oil etc"). Nothing carried, nothing drawn. The room's light is not this: the prompt's symbol
# alone (MapLighting.lantern_need()). Before MUME has listed the equipment (offline, the demo, the trial)
# the trial's lantern stands in (FEAT.373, GraphicsSettings.trial_lantern()). Its look goes to
# EntityView.set_carried_light(); BodyProps builds it.

## The trial's lantern in the hand (FEAT.373), until an equipment listing says what the character really carries.
const TRIAL: Dictionary = {"kind": "light", "params": {"style": "lantern"}}
## Where a light is worn that is a carried light: MUME's light slot, the hand, the belt.
const SLOTS: PackedStringArray = ["light", "held", "belt"]
## A gem's glow by the words of its name, first match; GEM_GLOW where none matches.
const GEM_COLOURS: Array = [
	[["ruby", "red", "garnet", "blood"], Color(1.0, 0.22, 0.18)],
	[["sapphire", "blue"], Color(0.3, 0.5, 1.0)],
	[["emerald", "green", "jade"], Color(0.3, 1.0, 0.45)],
	[["amethyst", "purple", "violet"], Color(0.75, 0.4, 1.0)],
	[["topaz", "amber", "gold", "yellow"], Color(1.0, 0.8, 0.3)],
]
const GEM_GLOW: Color = Color(0.92, 0.95, 1.0)
const STAFF_GLOW: Color = Color(0.7, 0.85, 1.0)

## The look of the light the character carries, from the equipment listing `items` (each with "name", "slot" and "flags",
## as MMapper sends them): {"kind": BodyProps kind, "params": {..., "lit": whether it gives light}}, or {} for none. A light
## source and whether it gives light are ItemClassifier.light_of()'s (MUME's words: "it is lit", a ruby's "soft glowing
## aura", "covered"); the thing in MUME's light slot is used as light unless its words say covered. A lit one first, in
## the order light slot, hand, belt; else the first carried unlit (snuffed, covered, out of oil), drawn dark where it is.
static func of(items: Array, classifier: ItemClassifier) -> Dictionary:
	if classifier == null:
		return {}
	var unlit: Dictionary = {}
	for slot: String in SLOTS:
		for entry: Variant in items:
			if not entry is Dictionary:
				continue
			var item: Dictionary = entry
			if str(item.get("slot", "")) != slot:
				continue
			var state: Dictionary = classifier.light_of(item)
			if slot != "light" and not TypedRead.flag(state, "source"):
				continue        # a key or a dagger held, a pouch on the belt: no light
			var lit: bool = TypedRead.flag(state, "lit") or slot == "light" and not TypedRead.flag(state, "covered")
			var name: String = str(item.get("name", ""))
			var shown: Dictionary = look(name, classifier.classify(name), "belt" if slot == "belt" else "hand", lit)
			if lit:
				return shown
			if unlit.is_empty():
				unlit = shown
	return unlit

## The look of the light `name` (its classification `info`) worn at `at` ("hand" or "belt"), giving light or not (`lit`).
static func look(name: String, info: Dictionary, at: String, lit: bool = true) -> Dictionary:
	var kind: String = str(info.get("kind", ""))
	match kind:
		"lantern", "torch":
			return {"kind": "light", "params": {"style": kind, "at": at, "lit": lit}}
		"staff":
			return {"kind": "staff", "params": {"glow": STAFF_GLOW, "lit": lit}}
	return {"kind": "light", "params": {"style": "gem", "at": at, "tint": gem_colour(name), "lit": lit}}

## A gem's glow from the words of its name (GEM_COLOURS).
static func gem_colour(name: String) -> Color:
	var lower: String = name.to_lower()
	for row: Array in GEM_COLOURS:
		var words: Array = row[0]
		for word: Variant in words:
			if lower.contains(str(word)):
				var colour: Color = row[1]
				return colour
	return GEM_GLOW

static func torch_in_hand(entry: Dictionary) -> bool:
	var params: Dictionary = TypedRead.dict(entry, "params")
	return str(entry.get("kind", "")) == "light" and str(params.get("style", "torch")) == "torch" and str(params.get("at", "hand")) != "belt"

const TORCH_LIGHT := Color(1.0, 0.64, 0.30)
const LANTERN_LIGHT := Color(1.0, 0.76, 0.44)
const STAFF_LIGHT := Color(0.76, 0.88, 1.0)
const GEM_LIGHT_BASE := Color(1.0, 0.90, 0.80)

static func apply_to(lighting: MapLighting, entry: Dictionary) -> void:
	var lantern: bool = entry.get("kind") == "light" and TypedRead.dict(entry, "params").get("style") == "lantern"
	lighting.set_carried_light_color(light_color(entry), lantern)

static func light_color(entry: Dictionary) -> Color:
	if entry.is_empty():
		return Color(-1.0, -1.0, -1.0)
	var params: Dictionary = TypedRead.dict(entry, "params")
	if not TypedRead.flag(params, "lit", true):
		return Color(-1.0, -1.0, -1.0)
	var kind: String = str(entry.get("kind", ""))
	if kind == "staff":
		var glow: Variant = params.get("glow", STAFF_LIGHT)
		if glow is Color:
			var staff_tint: Color = glow
			return staff_tint
		return STAFF_LIGHT
	var style: String = str(params.get("style", "lantern"))
	if style == "torch":
		return TORCH_LIGHT
	if style == "gem":
		var raw: Variant = params.get("tint", GEM_GLOW)
		var tint: Color = raw if raw is Color else GEM_GLOW
		return GEM_LIGHT_BASE.lerp(tint, 0.68)
	return LANTERN_LIGHT
