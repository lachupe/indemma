"""Is a neighbouring room a building the map already draws? (props_bake.hut_nearby)

A frontage (a house or hut standing beside a room) is for a building the words name that has no room of its own. A
room that is indoors, or named a building, structure, hall, tower ..., is that building drawn already: the Backyard of
"The Huge Wooden Building" next to its INDOORS rooms needs no second house at its side."""
import re

BUILDING_NAMED = re.compile(r'\b(?:buildings?|structures?|halls?|towers?|manors?|keeps?|mansions?|longhouses?|'
                            r'lodges?|inns?|chambers?|dwellings?)\b')
BY_THE = re.compile(r'\b(?:at|by|before|outside|near|behind|beside|to|along|path|trail|field|road|lane|track|'
                    r'yard|garden)\b')
KINDS = ('hut', 'house')


def drawn_building(room, kind='hut'):
    """Whether `room` is a building drawn in its own right: roofed (INDOORS) or named a building, not a place by one."""
    if kind not in KINDS:
        return False
    if room.get('terrain') == 'INDOORS':
        return True
    name = str(room.get('name') or '').lower()
    found = list(BUILDING_NAMED.finditer(name))
    return bool(found) and not BY_THE.search(name[:found[-1].start()])
