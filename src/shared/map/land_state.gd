class_name LandState
extends RefCounted

# What a layout keeps of the land its rooms stand on, as one state object (ARCH.16): the sampler the land is read from, the
# rivers under bridges and the decks, the raised rooms and the ways on their sides, and the rivers the paths run on. MapLayout
# holds one (`land`); LayoutLand (set_land(), find_decks(), apply_elevation() ...) writes it, GroundHeight, RoomFacts, RoomLayout,
# the editor's ops and MapLayout's questions (has_land(), floor_of(), elevation_of() ...) read it.

## The rivers under bridges (place_under_bridges()): each water room MMapper drew away from the
## bridge it runs under, with [its bridge, the water on one side, the water on the other].
var under: Dictionary[String, Array] = {}
## The land's sampler (set_land()): the object GroundHeight reads the land from, and the classes (land_kind()).
var sampler: Callable = Callable()
var cells: LandCellFacts = null
var banks: WorldRows = null
## The bridges that are their river's own cell (find_decks(), set_decks()): each deck's pairs of banks across it.
var decks: Dictionary[String, Array] = {}
## Every room drawn as a bridge, a prop that spans it (set_bridges(), LayoutLand.bridges_among()), whatever lies
## under it.
var bridges: Dictionary[String, bool] = {}
## Raised rooms (MapElevation, see "Raised rooms" in MapLayout): each room's height off its level, in room
## units, where it is not 0; why each room the solve touched has its height; the ways up and down
## standing on a side of their room.
var elevation: Dictionary[String, float] = {}
var elevation_records: Dictionary[String, Dictionary] = {}
var border_ways: Dictionary[String, Dictionary] = {}
## The rooms with a way on a side drawn as a ledge or left as a slope (docs/current/ground-and-ways.md, "Ways up and down"), from `border_ways` (LayoutLand.apply_elevation()):
## asking a room that has none (RoomFacts.climb_side(), once per side of every room of the ground) costs one lookup.
var ledge_rooms: Dictionary[String, bool] = {}
## The rivers the paths run on (package P6), registered with `paths`, never lazily: LandRead.facing_in() reads them on
## worker threads. An UNDER record's bridge with no river room under it -> [a, b] (MapLayout.waters_under()), and a
## W-river record's free cells -> its first water room (MapLayout.river_cell()). Read only while paths_drawn.
var under_paths: Dictionary[String, Array] = {}
var river_cells: Dictionary[Vector3i, String] = {}
## The words of the banks and the ways, compiled from the settings on first use (MapLayout.waters_under()).
var bank_words: RegEx = null
var way_words: RegEx = null
