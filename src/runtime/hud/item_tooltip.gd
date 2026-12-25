extends PanelContainer

# The small card an item shows when the pointer rests on it in the inventory window -- the one
# kind of hover text the user asked for in play. It says the name exactly as MUME wrote it, how
# many when a listing grouped them, the condition, the flags MUME added ("it glows blue", "it
# emits a faint humming sound"), where it is worn or where it would go, and what kind of thing
# the window takes it for. Under that, where something is known (TODO 12.7): what players wrote
# down about the item (ItemStats: OB, DB and PB, damage, absorption, weight, flags, what the numbers
# are the numbers of, a few of the sentences written about it), with who wrote it named small and
# what another source has otherwise, and what examining it showed this client (ItemDatabase: the first line of the
# description, the words it answers to; a copy of a player's examine on MumeDB counts the same). An
# item with generated art or a MumeDB picture shows it at the card's head. A field nobody knows is left out, never
# shown blank. The window's other controls have no hover text.
#
# A set of lock picks shows what examining that very set said instead of ItemDatabase's entry for its name (FEAT.56,
# ItemExamine): the reply's lines, then which upgrades it names and the pick skill it adds; a grouped row a line per
# set examined. "Examining…" while its examine is out; a set in a container says it is examined only when carried or
# worn, since MUME cannot examine it where it lies.


const ItemCondition = preload("res://src/runtime/hud/item_condition.gd")

const WIDTH: float = 250.0
## How many of the sentences written about an item a card shows; the rest are counted.
const NOTES_SHOWN: int = 4
## A magic item's words: the palette's `accent`, the one warm "special" tone that is no state (FIX.453; decided by
## Fable, 2026-11-12, user asleep).
const MAGIC: StringName = &"accent"
## The most of an examined description's first line the card shows.
const DESCRIPTION_LIMIT: int = 140
## Picture height; preserve the source aspect ratio for square art and older portrait pictures.
const PICTURE_HEIGHT: float = 132.0
## The most lines of a set's own examine the card shows.
const OWN_LINES: int = 10

## The one item card wherever an item is hovered in the game (FIX.234, the user 2026-10-17: "This tooltip should be
## standard anywhere where you hover over the items in game"): the inventory's cells, the equipment doll, the details
## dialog's equipment and peek lines. Finds what is known of `item` by its name -- the classifier's kind and slot, the
## written stats (ItemStats.find(), by the examined keywords where `database` has them), the examined entry and the
## picture as the inventory finds it -- and builds the card. `stats` and `database` may be null (nothing written down,
## nothing examined); `info` empty takes the classifier's; `own` is build()'s.
static func for_item(item: Dictionary, classifier: ItemClassifier, stats: ItemStats = null, database: ItemDatabase = null,
		own: Dictionary = {}, info: Dictionary = {}) -> PanelContainer:
	var item_name: String = str(item.get("name", ""))
	var kind: Dictionary = info if not info.is_empty() else classifier.classify(item_name)
	var slot: String = str(kind.get("slot", ""))
	var slot_words: String = classifier.slot_words(slot) if not slot.is_empty() else ""
	var examined: Dictionary = {}
	if database != null:
		examined = database.entries.get(ItemDatabase.item_key(item_name), {})
	var keywords: PackedStringArray = []
	for keyword: Variant in examined.get("keywords", []):
		keywords.append(str(keyword))
	var known_stats: Dictionary = stats.find(item_name, keywords) if stats != null else {}
	var picture: Texture2D = classifier.item_texture(item_name, "", false)
	if picture == null:
		var older_path: String = ItemStats.picture_of(known_stats)
		if not older_path.is_empty() and ResourceLoader.exists(older_path):
			picture = load(older_path) as Texture2D
		if picture == null:
			picture = classifier.item_texture(item_name, str(kind.get("icon", "")))
	return build(item, kind, slot_words, known_stats, examined, picture, own)

## Builds the card for `item` (name, count, condition, flags, and label when worn); `info` is
## the classifier's answer for it, and `slot_words` the words for the slot it goes to, if any.
## `stats` is what ItemStats.find() has for it and `examined` its ItemDatabase entry; either may
## be empty, and then its block is not there. `own` is what examining this very row said (FEAT.56): {copies (ItemExamine.known()),
## count, asking, where ("" or "container"), bonus (Callable: upgrades -> per cent)}; empty for an item not examined on
## pointing.
static func build(item: Dictionary, info: Dictionary, slot_words: String, stats: Dictionary = {},
		examined: Dictionary = {}, item_picture: Texture2D = null, own: Dictionary = {},
		note: Dictionary = {}) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "ItemTooltip"
	card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 6.0, true))
	card.custom_minimum_size.x = WIDTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	card.add_child(column)
	add_picture(column, stats, item_picture)
	var count: int = int(item.get("count", 1))
	var title: String = str(item.get("name", ""))
	if count > 1:
		title += "  ×%d" % count
	var name_label := HudStyle.text(title, HudStyle.BODY_SIZE, &"title")
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size.x = WIDTH - 14.0
	column.add_child(name_label)
	var item_note: Dictionary = note if not note.is_empty() else ItemNotes.entry_for(str(item.get("name", "")))
	add_note(column, item_note)
	var condition: Variant = item.get("condition")
	if condition != null and not str(condition).is_empty():
		var said: String = str(condition)
		column.add_child(HudStyle.label(first_up(said), HudStyle.SMALL_SIZE,
			ItemCondition.tone(said)))
		var meaning: String = ItemCondition.meaning(said)
		if not meaning.is_empty():
			var meant := HudStyle.text(meaning, HudStyle.TINY_SIZE, &"text_dim")
			meant.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			meant.custom_minimum_size.x = WIDTH - 14.0
			column.add_child(meant)
	var flags: Variant = item.get("flags", [])
	if flags is PackedStringArray or flags is Array:
		for flag: Variant in flags:
			var line := HudStyle.text(first_up(str(flag)), HudStyle.SMALL_SIZE, MAGIC)
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.custom_minimum_size.x = WIDTH - 14.0
			column.add_child(line)
	var label: String = str(item.get("label", ""))
	var where: String = ""
	if not label.is_empty():
		where = first_up(label)
		if bool(item.get("twoHanded", false)):
			where += ", in both hands"
	elif not slot_words.is_empty():
		where = "Goes on " + slot_words
	if not where.is_empty():
		column.add_child(HudStyle.text(where, HudStyle.TINY_SIZE, &"text_dim"))
	var kind: String = str(info.get("label", ""))
	if not str(info.get("kind", "")).is_empty() and str(info.get("kind", "")) != kind.to_lower():
		kind += " · " + str(info.get("kind", ""))
	if not kind.is_empty():
		column.add_child(HudStyle.text(kind, HudStyle.TINY_SIZE, &"text_dim"))
	if bool(item.get("pending", false)):
		column.add_child(HudStyle.text("Waiting for MUME's answer", HudStyle.TINY_SIZE, &"text_dim"))
	elif bool(item.get("guessed", false)):
		column.add_child(HudStyle.text("Moved by MUME's reply; the next listing confirms it", HudStyle.TINY_SIZE, &"text_dim"))
	add_stats(column, stats, where + " " + kind)
	if own.is_empty():
		add_examined(column, examined, title)
	else:
		add_own_examine(column, own)
	return card

## What examining this very set said (FEAT.56): one set's lines and its upgrades, or a line per set of a grouped row.
static func add_own_examine(column: VBoxContainer, own: Dictionary) -> void:
	var copies: Dictionary = own.get("copies", {})
	var count: int = maxi(int(own.get("count", 1)), 1)
	var bonus: Callable = own.get("bonus", Callable())
	var block: Array[Label] = []
	if str(own.get("where", "")) == "container":
		block.append(wrapped("Examined only when carried or worn", HudStyle.TINY_SIZE, &"text_dim"))
	elif count == 1 and copies.has(0):
		var lines: PackedStringArray = (copies[0] as Dictionary).get("lines", PackedStringArray())
		var shown: int = 0
		for line: String in lines:
			if line.strip_edges().is_empty() or shown >= OWN_LINES:
				continue
			block.append(wrapped(line.strip_edges(), HudStyle.TINY_SIZE, &"text"))
			shown += 1
		if lines.is_empty():
			block.append(wrapped("MUME did not find it to examine", HudStyle.TINY_SIZE, &"text_dim"))
		else:
			var upgrades := upgrade_words(copies[0] as Dictionary, bonus)
			upgrades.name = "LockpickUpgrades"
			block.append(upgrades)
	else:
		for copy: int in range(count):
			if copies.has(copy):
				var line := upgrade_words(copies[copy] as Dictionary, bonus, "Set %d: " % (copy + 1))
				line.name = "LockpickUpgrades%d" % (copy + 1)
				block.append(line)
		if copies.size() < count and not bool(own.get("asking", false)):
			block.append(wrapped("%d of %d sets examined; point again for the next" % [copies.size(), count],
				HudStyle.TINY_SIZE, &"text_dim"))
	if bool(own.get("asking", false)):
		block.append(wrapped("Examining…", HudStyle.TINY_SIZE, &"text_dim"))
	if block.is_empty():
		return
	column.add_child(rule())
	for label: Label in block:
		column.add_child(label)

## "Upgraded by Angdil, Saruman · pick +31%", or "No known upgrade · pick +25%".
static func upgrade_words(copy: Dictionary, bonus: Callable, lead: String = "") -> Label:
	var lines: PackedStringArray = copy.get("lines", PackedStringArray())
	if lines.is_empty():
		return wrapped(lead + "not found to examine", HudStyle.TINY_SIZE, &"text_dim")
	var by: PackedStringArray = []
	for upgrade: Dictionary in copy.get("upgrades", []):
		by.append(str(upgrade.get("by", "")))
	var text: String = lead + ("Upgraded by " + ", ".join(by) if not by.is_empty() else "No known upgrade")
	if bonus.is_valid():
		text += " · pick +%d%%" % int(bonus.call(by.size()))
	return wrapped(text, HudStyle.SMALL_SIZE, HudStyle.ink(null, MAGIC) if not by.is_empty() else &"text")

static func add_note(column: VBoxContainer, note: Dictionary) -> void:
	var text: String = TypedRead.text(note, "note")
	if text.is_empty():
		return
	var label := wrapped(text, HudStyle.SMALL_SIZE, &"accent")
	label.name = "ItemNote"
	column.add_child(label)

static func add_picture(column: VBoxContainer, stats: Dictionary, texture: Texture2D = null) -> void:
	if texture == null:
		var path: String = ItemStats.picture_of(stats)
		if not path.is_empty():
			texture = load(path) as Texture2D
	if texture == null:
		return
	var picture := TextureRect.new()
	picture.name = "ItemPicture"
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(WIDTH - 14.0, PICTURE_HEIGHT)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(picture)

## The stats block: what players wrote down, one line per group of fields the entry has, at most NOTES_SHOWN
## of the sentences about it, then who wrote it and the numbers another source has otherwise.
## The slot or kind is left out where `said` (the card's own lines) names it already.
static func add_stats(column: VBoxContainer, stats: Dictionary, said: String) -> void:
	if stats.is_empty():
		return
	var block: Array[Label] = []
	var notes: int = 0
	for line: Dictionary in ItemStats.lines(stats):
		var text: String = str(line["text"])
		match str(line["kind"]):
			ItemStats.FLAGS:
				block.append(wrapped(text, HudStyle.TINY_SIZE, HudStyle.ink(null, MAGIC)))
			ItemStats.PLACE:
				if not said.to_lower().contains(text.to_lower()):
					block.append(wrapped(text, HudStyle.TINY_SIZE, &"text_dim"))
			ItemStats.BASIS:
				block.append(wrapped(text, HudStyle.TINY_SIZE, &"text_dim"))
			ItemStats.NOTE:
				if notes < NOTES_SHOWN:
					block.append(wrapped(text, HudStyle.TINY_SIZE, &"text"))
				notes += 1
			_:
				block.append(wrapped(text, HudStyle.SMALL_SIZE, &"text"))
	if block.is_empty():
		return
	if notes > NOTES_SHOWN:
		block.append(wrapped("and %d more written of it" % (notes - NOTES_SHOWN), HudStyle.TINY_SIZE, &"text_dim"))
	column.add_child(rule())
	for label: Label in block:
		column.add_child(label)
	var source: String = ItemStats.source_words(stats)
	var variants: Variant = stats.get("variants", [])
	if variants is Array and not (variants as Array).is_empty():
		source += "%sone of %d written down under this name" % ["" if source.is_empty() else " · ", (variants as Array).size() + 1]
	if not source.is_empty():
		var by := wrapped(source, HudStyle.TINY_SIZE, &"text_dim")
		by.name = "StatsSource"
		column.add_child(by)
	var other: String = ItemStats.other_words(stats)
	if not other.is_empty():
		var beside := wrapped(other, HudStyle.TINY_SIZE, &"text_dim")
		beside.name = "StatsOther"
		column.add_child(beside)

## What examining the item showed this client: the description's first line and the words it answers to, each
## only where the card (`title`) does not say it already.
static func add_examined(column: VBoxContainer, examined: Dictionary, title: String) -> void:
	var lines: Array[Label] = []
	var first: String = first_line(str(examined.get("description", "")))
	if not first.is_empty() and not title.to_lower().contains(first.to_lower().trim_suffix(".")):
		lines.append(wrapped(first, HudStyle.TINY_SIZE, &"text"))
	var words: PackedStringArray = []
	var keywords: Variant = examined.get("keywords", [])
	if keywords is Array or keywords is PackedStringArray:
		for keyword: Variant in keywords:
			if not str(keyword).is_empty():
				words.append(str(keyword))
	if not words.is_empty():
		lines.append(wrapped("Answers to " + ", ".join(words), HudStyle.TINY_SIZE, &"text_dim"))
	if lines.is_empty():
		return
	column.add_child(rule())
	for label: Label in lines:
		column.add_child(label)

## The first line of a description that says something, cut at a word where it is long.
static func first_line(description: String) -> String:
	for line: String in description.split("\n", false):
		var text: String = line.strip_edges()
		if text.is_empty():
			continue
		if text.length() <= DESCRIPTION_LIMIT:
			return text
		var cut: int = text.rfind(" ", DESCRIPTION_LIMIT)
		return text.left(cut if cut > DESCRIPTION_LIMIT / 2 else DESCRIPTION_LIMIT) + "…"
	return ""

static func wrapped(text: String, size: int, colour: Variant) -> Label:
	var label := HudStyle.label(text, size, colour)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = WIDTH - 14.0
	return label

## A faint line between the card's blocks.
static func rule() -> Control:
	var line := ColorRect.new()
	line.color = Color(HudStyle.ink(null, &"outline"), 0.5)
	HudStyle.on_theme(line, func() -> void: line.color = Color(HudStyle.ink(line, &"outline"), 0.5))
	line.custom_minimum_size = Vector2(0.0, 1.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line

## "it glows blue" as "It glows blue": MUME's words, with only the first letter raised.
static func first_up(text: String) -> String:
	return text if text.is_empty() else text.left(1).to_upper() + text.substr(1)
