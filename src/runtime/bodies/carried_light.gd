extends RefCounted

# The light the player's figure carries, the one place that decides it (FIX.844; the user, 2026-12-03: "So nit render
# the lantern on a figure in real game, may be unless char is holding a lantern for real. Other light sources are magic
# staff, red ruby (on belt for example)").
#
# In the real game it comes from MUME's equipment listing (MMapper.Char.Equipment): the thing "used as light" (MUME's
# light slot), or a light (ItemClassifier category "light") held or worn on the belt. It is drawn as what it is, by the
# item catalogue's kind: a lantern, a torch, a staff with a glowing head, a gem (its colour from its name: a red ruby
# burns red). Nothing used as light, nothing drawn. Before MUME has listed the equipment (offline, the demo, the trial)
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

## The look of the light the character carries, from the equipment listing `items` (each with "name" and "slot", as
## MMapper sends them): {"kind": BodyProps kind, "params": {...}}, or {} for none. Light slot first, then a light
## held, then one on the belt.
static func of(items: Array, classifier: ItemClassifier) -> Dictionary:
	for slot: String in SLOTS:
		for entry: Variant in items:
			if not entry is Dictionary:
				continue
			var item: Dictionary = entry
			if str(item.get("slot", "")) != slot:
				continue
			var name: String = str(item.get("name", ""))
			var info: Dictionary = classifier.classify(name) if classifier != null else {}
			if slot != "light" and str(info.get("category", "")) != "light":
				continue        # a key or a dagger held, a pouch on the belt: no light
			return look(name, info, "belt" if slot == "belt" else "hand")
	return {}

## The look of the light `name` (its classification `info`) worn at `at` ("hand" or "belt").
static func look(name: String, info: Dictionary, at: String) -> Dictionary:
	var kind: String = str(info.get("kind", ""))
	match kind:
		"lantern", "torch":
			return {"kind": "light", "params": {"style": kind, "at": at}}
		"staff":
			return {"kind": "staff", "params": {"glow": STAFF_GLOW}}
	return {"kind": "light", "params": {"style": "gem", "at": at, "tint": gem_colour(name)}}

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
