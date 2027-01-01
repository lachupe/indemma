class_name RecordSky
extends SkyRule.OnLayout
## The sky the found layer records (found_tool.gd skies(), masonries()): the whole sky rule as every drawn room has it (SkyRule.OnLayout: the
## map's sunlight, the open tops, the ships' decks and the rooms a hand opened), with the rooms beside one on MMapper's grid, because the
## layout is not laid when the record is made. The rules that find the spaces read a sky of their own (SpaceRules.GridSky).

func beside(room: Variant, side: int) -> Array:
	return catalogue.room_table.rooms_at(catalogue.room_table.coordinate(str(room)) + Grid.OFFSETS[side])

func beside_moved() -> bool:
	return false
