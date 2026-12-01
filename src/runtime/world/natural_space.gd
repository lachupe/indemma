class_name NaturalSpace
extends RefCounted

# Whether a space is a natural place -- a chimney, a cleft, a ledge, a hollow, a cave -- and so is drawn as rock from
# outside, never as a house under a roof (review 23, the user, 2026-10-17, of the Tower Hills chimney, MAPEDIT.65: "A
# natural chimney is rock: the look-by-kind rule (worker B's portal looks) must cover miniatures too"). The portals have
# their looks by kind (PortalIcon); this is the same rule for a miniature, which LocalSpaceRoot
# asks for in place of a lid (add_lid_for()), the vacated masses (build_masses()) and the house walls.
#
# By the rooms' names and lands, not by the space's id: a hand's `house:hand:...` or a rule's `house:mume:...` is a
# name for a space that held one room or two, not a building. Natural where
#   - every room is of rock by land (ROCK_LANDS) and none of a building by name (BUILT_WORDS), and
#   - the space's name or a room's says the place is of rock and earth (NATURAL_WORDS), or every room is under rock by its
#     land (CAVERN, TUNNEL).

const DWELLING_KINDS: Array[String] = ["house", "hut", "cave"]
const MOST_ROOMS: int = 4
const BUILT_LANDS: Array[String] = ["CITY", "INDOORS"]
## The lands a natural place's rooms stand in: rock under the ground or the hill's own face. A forest room, a field or water
## beside it makes it a place with ground of its own, not a lump of rock.
const ROCK_LANDS: Array[String] = ["CAVERN", "TUNNEL", "HILLS", "MOUNTAINS"]
const UNDER_ROCK_LANDS: Array[String] = ["CAVERN", "TUNNEL"]

## Whether the space `record` (MapLayout.space()) of `members` (room ids) is a natural place, drawn as rock.
static func of(catalogue: MapCatalogue, record: Dictionary, members: Array) -> bool:
	# Only a space that would otherwise be drawn as a dwelling: a house, a hut or a cave of the rules or of a hand. A path, a barrow
	# or a tower has its own looks (EntranceModels, RockMass), and a house of more than a few rooms is a house.
	if members.is_empty() or members.size() > MOST_ROOMS or not str(record.get("kind", "")) in DWELLING_KINDS:
		return false
	var natural_words: RegEx = WordLists.rx("natural_space.NATURAL_WORDS")
	var built_words: RegEx = WordLists.rx("natural_space.BUILT_WORDS")
	var said: bool = natural_words.search(str(record.get("name", "")).to_lower()) != null
	var rock: bool = true
	for member: Variant in members:
		var id: String = str(member)
		if not catalogue.rooms.has(id):
			continue
		var name: String = str(catalogue.rooms[id].get("name", "")).to_lower()
		var land: String = catalogue.field(id, "terrain", "")
		if land in BUILT_LANDS or not land in ROCK_LANDS or built_words.search(name) != null:
			return false
		said = said or natural_words.search(name) != null
		rock = rock and land in UNDER_ROCK_LANDS
	return said or rock
