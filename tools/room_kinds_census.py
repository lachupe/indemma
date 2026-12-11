#!/usr/bin/env python3
"""Room-kinds name census: how many rooms of the map have a name that names each kind of special room.

Feeds the counts of docs/current/room-kinds.md (the user, 2026-11-28: "we need a sort of library of models and setups").
A count is a name match only, not what the bake draws; a kind's real recogniser is the one the catalogue names.

    tools/room_kinds_census.py [MAP.xml]      # default: the map tools/store_paths.py map names
"""
import collections
import os
import re
import sys
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import mapxml  # noqa: E402

KINDS = {
'wall_top':r"\b(rampart|ramparts|battlements?|parapets?|wall[- ]?walk)\b",
'wall(name has wall)':r"\bwalls?\b",
'watch/lookout':r"\b(watch ?tower|watch ?post|outlook|look-?out|overlook)\b",
'tower':r"\btowers?\b",
'gate/gatehouse/portcullis':r"\b(gates?|gatehouse|gateway|portcullis|barbican)\b",
'archway/arch':r"\b(arch|arches|archway)\b",
'bridge':r"\bbridges?\b|\bdrawbridge\b",
'pier/dock/quay/wharf/landing/jetty':r"\b(pier|piers|docks?|quay|wharf|jetty|landing|harbou?r)\b",
'ferry/ship/boat':r"\b(ferry|ships?|boats?|raft|barge|deck)\b",
'balcony/terrace/porch/roof':r"\b(balcony|terrace|porch|veranda|rooftops?|roofs?|patio|gazebo)\b",
'stair/steps/ladder':r"\b(stairs?|stairway|staircase|steps|ladder|spiral)\b",
'well/shaft/pit/hole':r"\b(well|wells|shaft|pit|pits|holes?|sinkhole)\b",
'cellar/basement':r"\b(cellar|basement|undercroft|storeroom)\b",
'crypt/tomb/barrow/grave':r"\b(crypts?|tombs?|barrows?|graves?|graveyard|cemetery|catacombs?|mausoleum|cairn|burial)\b",
'dungeon/cell/prison':r"\b(dungeons?|cells?|prison|jail|gaol|oubliette)\b",
'cave/cavern/grotto':r"\b(caves?|caverns?|grotto|lair|den)\b",
'tunnel/mine':r"\b(tunnels?|mines?|mineshaft|passage|corridor)\b",
'courtyard/yard':r"\b(courtyard|yard|quad|cloister|bailey)\b",
'garden/orchard/field':r"\b(gardens?|orchard|allotments?|vineyard|fields?|farm)\b",
'ruin':r"\b(ruins?|ruined|crumbling|decaying|collapsed|burnt|burned)\b",
'house/hut/cottage/cabin':r"\b(houses?|huts?|cottages?|cabins?|hovel|shack|lodge|home)\b",
'barn/stable/shed/pen':r"\b(barns?|stables?|sheds?|pens?|corral|sty|kennel)\b",
'mill/windmill/smithy/forge':r"\b(mill|windmill|watermill|smithy|forge|foundry|bakery|brewery|tannery)\b",
'inn/tavern/shop/store':r"\b(inn|tavern|pub|shops?|store|market|bakery)\b",
'temple/chapel/shrine/altar':r"\b(temples?|chapel|shrine|altar|church|sanctum)\b",
'throne/hall/library/chamber':r"\b(throne|library|armou?ry|barracks|treasury|council|audience)\b",
'camp/tent':r"\b(camp|encampment|tents?|bivouac)\b",
'palisade/fence/stockade':r"\b(palisade|stockade|fence|fences)\b",
'dike/ditch/moat/trench/barricade':r"\b(dike|dyke|ditch|moat|trench|barricade|rampart)\b",
'dam/weir/lock/aqueduct/sluice':r"\b(dam|weir|sluice|aqueduct|millrace|lock)\b",
'waterfall/falls/cascade':r"\b(waterfalls?|falls|cascades?|cataract|rapids)\b",
'ford/shallows':r"\b(ford|fords|shallows|crossing)\b",
'spring/pool/fountain/lake':r"\b(springs?|pool|pond|fountain|lake|tarn|cistern)\b",
'lava/fire':r"\b(lava|magma|furnace|fire pit|brazier)\b",
'chasm/gorge/ravine/canyon':r"\b(chasm|gorge|ravine|canyon|crevasse|abyss|cleft|crevice|fissure)\b",
'cliff/ledge':r"\b(cliffs?|ledge|precipice|crag|escarpment|scarp|overhang)\b",
'tree/flet/talan/treehouse':r"\b(flet|talan|tree-?house|treetop|branch(es)?|bough|canopy|mallorn|up (a|the) tree)\b",
'statue/monument/obelisk/circle':r"\b(statue|monument|obelisk|stone circle|standing stones?|henge|pillar|column|colonnade|memorial)\b",
'maze/labyrinth':r"\b(maze|labyrinth|warren)\b",
'web/nest/hive':r"\b(web|webs|nest|hive|aerie|eyrie)\b",
'lighthouse/beacon':r"\b(lighthouse|beacon|watchfire)\b",
'road-ends:crossroads/junction/milestone':r"\b(crossroads?|junction|milestone|signpost|waymark)\b",
'arena/pit-fight/lists':r"\b(arena|lists|amphitheat\w+|stadium)\b",
'stairs-up inside tower: "top of|atop|upper"':r"\b(top of|atop|upper (floor|level|storey)|attic|loft|rooftop)\b",
'cellar-like: "beneath|under"(start)':r"^(beneath|under|below|underneath)\b",
}


def main(argv):
    path = argv[1] if len(argv) > 1 else mapxml.default_map()
    rooms = [(r.id, r.name, r.terrain) for r in mapxml.rooms_of(path)]
    print("%d rooms in %s" % (len(rooms), Path(path).name))
    print("count | kind | top terrains | first examples")
    for kind, rx in KINDS.items():
        r = re.compile(rx, re.I)
        hit = [x for x in rooms if r.search(x[1])]
        terrains = collections.Counter(x[2] for x in hit).most_common(3)
        print("%5d | %s | %s | %s" % (len(hit), kind, terrains, ["%s %s" % (x[0], x[1]) for x in hit[:3]]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
