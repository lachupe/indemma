"""A marsh's sides (FIX.547; the user, 2026-11-16: "rocks in the marshes"): reeds and pools close and edge a marsh, not rock.

The marshes are world["marsh"] (bake/coarse_bodies.load_world(): bake/water/marsh.py marsh_rooms(), the one marsh rule). bake/side_pieces/side_compose.py asks
here, with the faces of an edge (side_compose.faces_of()):
  adjust()     a closed side's candidate kinds: rock and stone walls give way unless a marsh room's own words say rock (`rock_words`,
               side_compose.ROCK_WORDS) or the drop asks for them; reeds and pools join
  fallbacks()  a marsh side's fallbacks are reeds and pools, never boulders
  skips()      a run's stretch of rock that a marsh side's own kinds gave up is not laid there
  enclosure()  an opening's rock or stone wall family from a neighbour or the words of a room beside is the water's
  kind()       a marsh's water enclosure is its reeds, never the shore's row of stones (which ringed every marsh room)
"""
from __future__ import annotations

MARSH_KINDS = {"reed_bed": 3.0, "marsh_pool": 2.0}
GIVE_WAY = ("boulder_field", "crag", "scree", "cliff_face", "rockfall", "ledge", "crevice", "drystone_wall", "broken_wall", "ruined_wall")
FALLBACKS = ("reed_bed", "marsh_pool", "bramble", "field_fence")
WALL_FAMILIES = ("rock", "wall", "ruin")


def marsh(world, faces):
    """The ids of `faces` ([(room id, room, side)]) that are a marsh's."""
    rooms = world.get("marsh") or ()
    return [rid for rid, _, _ in faces if rid in rooms and rid in world["rooms"]]


def says_rock(world, marshy, rock_words):
    return bool(rock_words.search(" ".join((world["rooms"][r].get("name") or "") + " " + (world["rooms"][r].get("text") or "")
                                           for r in marshy).lower()))


def adjust(world, faces, weights, why, rock_words):
    """`weights` ({kind: weight}) of a closed side with `faces`, for a marsh's: GIVE_WAY's kinds go unless the drop asks for them or a marsh
    room's words say rock (and the kind came from words or the closure); MARSH_KINDS join. Returns `weights` as a plain dict."""
    marshy = marsh(world, faces)
    if not marshy:
        return dict(weights)
    said = says_rock(world, marshy, rock_words)
    out = {k: v for k, v in weights.items() if k not in GIVE_WAY or why.get(k) == "drop" or (said and why.get(k) in ("words", "closure"))}
    for kind, weight in MARSH_KINDS.items():
        out[kind] = out.get(kind, 0.0) + weight
        why.setdefault(kind, "marsh")
    return out


def fallbacks(world, faces, hilly, hill_fallbacks, plain):
    """The fallbacks of a closed side: a marsh's FALLBACKS, hill land's `hill_fallbacks`, else `plain`."""
    return FALLBACKS if marsh(world, faces) else hill_fallbacks if hilly else plain


def skips(kind, weights, world, faces):
    """Whether a run's stretch of `kind` is left off a marsh side whose own kinds (`weights`) gave it up."""
    return kind in GIVE_WAY and kind not in weights and bool(marsh(world, faces))


def enclosure(world, faces, family, by, rock_words):
    """(family, by) of an opening with `faces`: a marsh's rock or stone wall family is its water's unless a marsh room's words say rock."""
    marshy = marsh(world, faces)
    if marshy and family in WALL_FAMILIES and not says_rock(world, marshy, rock_words):
        return "water", "marsh"
    return family, by


def kind(world, faces, family, family_kind):
    """The enclosure kind of `family` (`family_kind`: side_compose.FAMILY_KIND): a marsh's water is its reeds."""
    return "reed_bed" if family == "water" and marsh(world, faces) else family_kind[family]
