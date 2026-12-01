class_name SocialFeed
extends Node

# Who in the room just used a social, and which: "Bob smiles at you." is Bob, smile, at you.
#
# MMapper.Room.Social {actor, social, form, text, target?} (ARCH.8 slice 5) is the only way in: MUME's text is MMapper's to
# read, and this is where it arrives. The client reads no <social> markup and no transcript for socials. Who the actor is in
# the room, and whether they are there at all, is SocialDirector's.

## One social. `event` has `actor` and `target` as MUME wrote them ("you" for the player, "" for
## no target), `social` (socials.json's name), `category`, `form` where a line was matched (alone,
## other, you, self), and `source`: "mmapper".
signal social_seen(event: Dictionary)

const PACKAGE: String = Protocol.MMAPPER_ROOM_SOCIAL

var matcher: SocialMatcher = SocialMatcher.shared()
## Counts, for a developer to look at: socials reported, and packages naming a social the table does not know.
var reported: Dictionary[String, int] = {}
var unknown: Dictionary[String, int] = {}

func listen(link: MumeLink) -> void:
	PackageRouter.of(link).on(PACKAGE, receive)

## MMapper.Room.Social.
func receive(package: String, payload: Variant) -> void:
	if package != PACKAGE or not payload is Dictionary:
		return
	var fields: Dictionary = payload
	var social: String = str(fields.get("social", "")).to_lower()
	var actor: String = str(fields.get("actor", ""))
	if social.is_empty() or actor.is_empty():
		return
	if not matcher.socials.has(social):
		unknown[social] = int(unknown.get(social, 0)) + 1
	var target: Variant = fields.get("target")
	report({"actor": actor, "social": social, "target": str(target) if target != null else "",
		"category": matcher.category_of(social), "form": str(fields.get("form", "")), "source": "mmapper"})

func report(event: Dictionary) -> void:
	var source: String = str(event.get("source", ""))
	reported[source] = int(reported.get(source, 0)) + 1
	social_seen.emit(event)
