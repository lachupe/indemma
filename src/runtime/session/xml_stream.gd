class_name XmlStream
extends Node

# MUME's own markup, which MMapper relays as MMapper.Xml.Element instead of stripping it.
#
# MUME wraps its output in XML: <hit> and <miss> bracket each blow, <character>, <player>,
# <enemy> and <familiar> name the people in one, <object> marks what is lying in the room,
# and the speech tags say who spoke on which channel. MMapper's parser used to discard all
# of it -- everything between < and > went into a scratch buffer and never reached the text
# the user sees -- so this is markup that has only just become visible to a client.
#
# It matters because several of these facts have no GMCP package at all. Room contents exist
# nowhere else in structured form. Blows do, a second way: MMapper reads the same lines of the
# fight and relays each as MMapper.Combat.Event, with who struck whom and the body part, the
# severity and the effect that the markup leaves in the prose. That is what the fight is
# animated from (CombatDirector); the markup's blows are copied to the transcript's Combat tab
# and drive nothing else.
#
# Each message is one element that has closed, with any nested elements inside it, so a blow
# arrives together with its participants rather than as a sequence a consumer has to
# reassemble. It arrives just after the terminal output of the line that closed it.

## Every element, whatever its category.
signal element_received(element: Dictionary)
## hit, damage, miss, avoid_damage. The participants are in the element's children.
signal combat_event(element: Dictionary)
## character, player, enemy, familiar, object.
signal entity_seen(element: Dictionary)
## say, tell, narrate, shout, yell, song, pray, emote, social.
signal speech_heard(element: Dictionary)
## movement, move_in, move_out.
signal movement_seen(element: Dictionary)
signal magic_seen(element: Dictionary)
signal achievement_earned(element: Dictionary)

const CATEGORY_COMBAT: String = "combat"
const CATEGORY_ENTITY: String = "entity"
const CATEGORY_COMMUNICATION: String = "communication"
const CATEGORY_MOVEMENT: String = "movement"
const CATEGORY_MAGIC: String = "magic"
const CATEGORY_PROGRESS: String = "progress"

## The tags whose text names somebody or something, rather than describing what happened.
const ENTITY_TAGS: PackedStringArray = [Protocol.XML_TAG_CHARACTER, Protocol.XML_TAG_PLAYER, Protocol.XML_TAG_ENEMY,
	Protocol.XML_TAG_FAMILIAR, Protocol.XML_TAG_OBJECT]

## How many elements of each category have arrived. Nothing renders from this; it is here so
## that a developer can see what MUME actually sends, the categories nothing reads yet among it.
## What is read: speech, blows and achievements are copied to the transcript's tabs, objects fill
## the pile on the floor (GroundItems), and arrivals and departures say which way figures walk
## (RoomOccupants). Magic, the weather lines (counted by WeatherState) and an entity arriving on
## its own reach only stubs.
var seen: Dictionary[String, int] = {}

func listen(link: MumeLink) -> void:
	PackageRouter.of(link).on(Protocol.MMAPPER_XML_ELEMENT, receive)

func receive(_package: String, payload: Variant) -> void:
	if not payload is Dictionary:
		return
	var element: Dictionary = payload
	var category: String = str(element.get("category", "unknown"))
	seen[category] = int(seen.get(category, 0)) + 1
	element_received.emit(element)
	match category:
		CATEGORY_COMBAT:
			combat_event.emit(element)
		CATEGORY_ENTITY:
			entity_seen.emit(element)
		CATEGORY_COMMUNICATION:
			speech_heard.emit(element)
		CATEGORY_MOVEMENT:
			movement_seen.emit(element)
		CATEGORY_MAGIC:
			magic_seen.emit(element)
		CATEGORY_PROGRESS:
			achievement_earned.emit(element)
		_:
			# room, status and formatting deliberately have no signal of their own. The room
			# is already described by MMapper.Map.Position, MMapper's own match of GMCP
			# Room.Info and this very markup against its map, which is better evidence than
			# re-reading it here; the weather, a status tag, is picked out of element_received
			# by WeatherState; and the formatting tags say how to display text this client
			# renders in the transcript anyway.
			pass

# -- Reading an element ----------------------------------------------------------------

## The tag as MUME spelled it. A tag MMapper does not recognise keeps its name and is
## reported with category "unknown", because MUME's documentation says outright that more
## tags are coming.
static func tag(element: Dictionary) -> String:
	return str(element.get("tag", ""))

static func category(element: Dictionary) -> String:
	return str(element.get("category", "unknown"))

## What MUME would have shown, children included, with the colour codes that stood inside it: for the terminal's
## tabs (ConsolePanel.write_to()) and nothing else. Whatever shows or matches the words takes plain() or coloured().
static func text(element: Dictionary) -> String:
	return str(element.get("text", ""))

static func attribute(element: Dictionary, name: String, fallback: String = "") -> String:
	var attributes: Variant = element.get("attributes")
	if attributes is Dictionary:
		return str((attributes as Dictionary).get(name, fallback))
	return fallback

static func children(element: Dictionary) -> Array:
	var nested: Variant = element.get("children")
	return nested if nested is Array else []

## True when something inside this element was cut short, so its extent cannot be trusted.
static func is_truncated(element: Dictionary) -> bool:
	return bool(element.get("truncated", false))

## The first descendant with this tag, or an empty dictionary. Searched depth first, because
## the interesting one is usually the innermost.
static func find_tag(element: Dictionary, wanted: String) -> Dictionary:
	for child: Variant in children(element):
		if not child is Dictionary:
			continue
		if tag(child) == wanted:
			return child
		var deeper: Dictionary = find_tag(child, wanted)
		if not deeper.is_empty():
			return deeper
	return {}

## Everyone and everything named inside this element, in the order MUME wrote them. For a
## blow that is the attacker and the target; for a room description it is what is lying
## there; for an arrival or a departure it is who came or went, which is what RoomOccupants
## reads it for. The fight is not built on it but on MMapper.Combat.Event; whether these names
## could stand in for matching that event's is still to be checked against a live session.
static func participants(element: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for child: Variant in children(element):
		if not child is Dictionary:
			continue
		if tag(child) in ENTITY_TAGS:
			found.append(child)
		found.append_array(participants(child))
	return found
