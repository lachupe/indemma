"""Town houses at the town's scale: no small cottages in cities (FEAT.116, ADR 0128; step 8 of the houses rollout, FEAT.271).

The user, 2026-10-26, of Bree: "Get rid of this and most or all cottages in the cities. They just do not fit. They are small, break the scale. If
we need houses, or more house models, we need extra models, sized and rendered for us."

One rule, read by every builder that stands a house model by a town's room:
  - tools/props_bake.py (the frontage: a house, hut, barn or stable a room's words see beside it),
  - bake/side_pieces/side_houses.py (a settlement's own side on the open land: a row of houses),
  - tools/house_waves.py (a building drawn where it stands, by a town's street).

A CITY is a settlement of at least CITY_MIN street rooms: the CITY rooms joined by their exits (city_of()). A room of a city is one of those rooms,
or a room of the city's own area with a way into one of them (a garden, a yard, a park off a street: Spice Shop 117656 in Bree). A village (fewer
street rooms: the Dunlending village at 14419, the six-room elven village at 110560) is not a city; its cottages stay (the user's word on
villages is still open, FEAT.116).

In a city a house is its people's TOWN HOUSE at the town's scale (town_house(): the model at its own size in metres, a storey about the kit's
4 m, never shrunk to a toy), whatever the words call it (a cottage, a cabin, a shed): never a cottage piece. A people with no town house model yet
has none: nothing stands, and the gap is a row of docs/model-requests.md (MODEL_GAPS), never a cottage (ADR 0128: "never fill a city with
cottage pieces to cover a gap"; ADR 0126: no Mannish house in an elven place).
Decided by the worker (Fable unavailable), 2026-11-26: the threshold, the people of each city and the stand-ins below.
"""
from __future__ import annotations

import collections

CITY_TERRAIN = "CITY"
CITY_MIN = 30           # street rooms joined by exits: Bree 74, Fornost 132, Tharbad 100, Ost-in-Edhil 37 are cities; Dunland's village 22 is not
# The people whose houses stand in a city, by its MMapper area (the area most of its street rooms have).
CITY_PEOPLE = {"Bree": "bree", "Fornost": "arnor", "Tharbad": "arnor", "the Grey Havens": "elven", "Rivendell": "elven", "Ost-in-Edhil": "elven",
               "Valinor": "elven", "Lorien": "elven", "the Blue Mountains": "dwarven"}
DEFAULT_PEOPLE = "mannish"
# A people's town house: an installed piece (data/props/imported_pieces.json key) and its file under assets/ without the extension. Bree's tall
# stone-and-timber row house (building:town-house-bree-row, made for Bree's streets: FEAT.116 + FEAT.200) is the only one so far.
# None today: Bree's row house (urgent_town_house_bree_row) has its door on its narrow gable, so against a room's wall it stood as a doorless dark
# shed a third of a cell wide, or ran half the room deep (FEAT.116's verifier, 2026-11-26). Decided by Fable, 2026-11-27: nothing stands at a
# city frontage until a broad-fronted town house made for it is installed (building:town-house-bree-frontage); the reading keeps the frontage.
# A row: {"piece": imported_pieces.json key, "file": under assets/ without the extension, "height": units to its ridge}.
TOWN_HOUSES = {}
# The model a city of each other people waits for (a row of docs/model-requests.md each; no credits spent).
MODEL_GAPS = {"bree": "building:town-house-bree-frontage", "arnor": "building:town-house-arnor-stone", "elven": "building:town-house-elven", "dwarven": "building:town-house-dwarven",
              "mannish": "building:town-house-mannish"}
# The pieces that are cottages (small houses of a village or the country): never stood in a city. Model files' base names, TownKit's
# piece names and the frontage looks of data/props/rules.json that draw them.
COTTAGES = frozenset({
    "Tudor_Cottage", "Cosy_Hut", "Cozy_Cottage", "Moss_Cottage", "Medieval_Cottage", "Small_Cabin", "Small_Shed", "Ruined_Cabin",
    "Ruined_Stone_Cottage", "Elven_Cottage", "Village_Timber", "Village_House_Timber_Mannish", "Timbered_House", "Farmhouse", "Hut_Round",
    "cottage", "cottage_long", "meshy_cozy_cottage", "meshy_timbered_house", "hovel", "cubby", "woodshed", "outhouse",
})


def _exits(room):
    """The ids a room's exits lead to, whichever map shape it comes in (room_reading/pandora_match `exs`, mapxml `exits`)."""
    if "exs" in room:
        return [t for targets in room["exs"].values() for t in targets]
    return [t for _d, targets, _f in room.get("exits") or () for t in targets]


def cities(rooms):
    """{room id: (area, people)} of every room of a city (module doc), for a map of rooms {id: {"terrain", "area", exits}}. Pure. Exits are read
    both ways (a one-way exit still joins two rooms of a town)."""
    if not rooms:
        return {}
    kind = type(next(iter(rooms)))
    near = collections.defaultdict(set)
    for i, r in rooms.items():
        for t in _exits(r):
            t = t if isinstance(t, kind) else kind(t)
            if t in rooms and t != i:
                near[i].add(t)
                near[t].add(i)
    street = {i for i, r in rooms.items() if r.get("terrain") == CITY_TERRAIN}
    seen, out = set(), {}
    for start in sorted(street, key=str):
        if start in seen:
            continue
        group, stack = [], [start]
        seen.add(start)
        while stack:
            u = stack.pop()
            group.append(u)
            for t in near[u]:
                if t in street and t not in seen:
                    seen.add(t)
                    stack.append(t)
        if len(group) < CITY_MIN:
            continue
        area = collections.Counter(str(rooms[u].get("area") or "") for u in group).most_common(1)[0][0]
        held = (area, CITY_PEOPLE.get(area, DEFAULT_PEOPLE))
        out.update({u: held for u in group})
        for u in group:                     # the city's own rooms off its streets: a garden, a yard, a park of its area
            for t in near[u]:
                if t not in street and str(rooms[t].get("area") or "") == area:
                    out.setdefault(t, held)
    return out


def town_house(people):
    """The town house of a city's `people` ({"piece", "file", "height"}), None where none exists yet (MODEL_GAPS names the request)."""
    return TOWN_HOUSES.get(people)


def is_cottage(name):
    """Whether a model file, a TownKit piece or a frontage look's piece is a cottage (COTTAGES): never in a city."""
    base = str(name).replace("\\", "/").rsplit("/", 1)[-1]
    base = base.removesuffix(".glb").removeprefix("kit:")
    return base in COTTAGES
