#!/usr/bin/env python3
"""The readings' accepted skies, indoors and aloft as a generated overlay layer (TODO Y.8; docs/proofreading/review.md
group A, the user's decisions of 2026-10-03: "accept A1-A11", shipped as "a plain overlay layer", not through
found.json).

Writes data/overlays/readings_skies.json: for every room of an accepted class of the proofreading (step 6,
tools/proofreading_rules.py's classes.json), the room's own `sky`, `environment` or `up_a_tree` as its reading says:

  A2  cave water: lakes, streams, flooded caves (I3, I4, I5, I10, S10)     sky underground, environment interior
  A3  INDOORS-typed pens, roofless towers, a high bridge, a deck (I6, I7)  sky open, environment outdoor
  A4  hobbit holes, burrows, dugouts, dwarven halls (S5, S6, S12)          sky underground
  A5  the Blue Mountains' dwarven rooms (S14)                              sky underground
  A6  hollow trees and treehouses (I9, S13)                                sky roofed, environment interior
      and the rooms of a hand's space whose every room is a trunk hollow (room.trunk), whatever their terrain (in_trunks())
  A7  rooms on branches and in tree houses (T1, T2)                        up_a_tree
  A8  Mirkwood's spider-web tunnels (S9, T3)                               sky open (the canopy a lighting hint), up_a_tree; look_sky
      roofed where the game says no sun comes and readings_places.json states no sky (closed_over(), FIX.1366)

and, beyond the classes, `up_a_tree` for every other room with a current reading (ARCH.26, "the reading is the one
source"): the reading's verdict, true or false, whatever its basis. The client reads it as what is said of the room
(RoomFacts.said_up_a_tree()); only a room nobody has said anything of (no current reading, SKIP, or readings.json's
own word) falls to the one rule left, the climb from the forest floor (RoomFacts.climbed_into_tree()). A true entry
carries its `note` (basis and quote); a false one, the reading's verdict for the great run of rooms on the ground,
carries none: the layer's `_comment` says where it comes from.

The `sky` and `environment` fields were held until the space review: the space rules read a stated sky and
environment (SpaceRules.STATED_FIELDS), and writing them for these rooms changes the spaces of data/overlays/found.json.
The user decided it on 2026-10-04 ("DO what apply per description says. Apply "common sense" and zone knowledge as
well. We do the visuals, they may be different. game applies hard flags."): they are written, except for the rooms in
SKY_HELD, whose class would write them against their own words or their place (docs/readings-proposals/
y8-space-review.md, "Applied 2026-10-04"). After regenerating, run `found run`, accept what the change explains and
`bake-input`. --hold-skies writes only `up_a_tree` (A7, A8), as before the decision. Y.3's rule change already makes
cave water and dwarven halls indoors (A2's indoor half).

The rooms of LOOK_ONLY_KEYS (SKY_STOPPED_KEYS: a stated sky took them out of a hand or Pandora frame) get their sky as
`look_sky` instead (the user, 2026-10-10, TODO B.6 P3b: "Look-only sky"): the drawing reads it (SkyRule.on().look_sky()),
the space rules do not, and their `environment` is not written. The sun flag wins over it as over `sky`.

A1 (the 597 CITY rooms with no sun flag, roofed) is Map Editing's: its P2 writes them in data/overlays/readings.json
(the split agreed on 2026-10-03, TODO Y.8). A9 (a storey up), A10 (wading) and A11 (a part roof) have no overlay field
the client reads yet; they are counted, not written.

Left out, and counted in the report:
  - every room data/overlays/readings.json already sets a sky, an environment or up_a_tree for (Map Editing's P2, or a
    hand): theirs wins; where it says otherwise than the reading, the room is listed for Map Editing;
  - a room MMapper flags SUNDEATH given anything but the open sky or the outdoors: the flag is a fact (the user,
    2026-10-02), and a room's own entry would outrank it (SkyRule.sky_said());
  - a room whose stored reading is not current (its text changed) or not rr-6;
  - a class member whose reading no longer says what the class says (read again since the proofreading);
  - a room in SKIP, by hand, with its reason.

Each entry's `note` is its provenance: the group, the class, the reading's basis and quote. The layer loads in
MapOverlay.DEFAULTS under readings.json, spaces.json and every hand layer, so a hand wins. A stated sky is read by the
space rules too: run `found run` after regenerating (docs/current/map-knowledge.md, "The found layer").

  python3 tools/readings_skies.py [--map=$MUME_MAP] [--out=data/overlays/readings_skies.json]
      [--classes=<store>/readings-runs/proofreading/final/classes.json] [--report=<file.json>] [--dry-run]
      [--hold-skies] [--accept-drops]

A run that would take a sky, an environment or up_a_tree from a room the file at --out holds writes nothing and names
the rooms. A class key today's map does not know (a retired form, FIX.915) is followed by the MMapper id joined.jsonl,
beside classes.json, holds for it.
"""
import argparse
import collections
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs import room_reading as rr  # noqa: E402
from bake.inputs import overlay_layer  # noqa: E402
from bake.inputs import sky as room_sky  # noqa: E402
from bake.room_rules import trunks  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

LAYER = os.path.join(rr.ROOT, 'data', 'overlays', 'readings_skies.json')
READINGS_LAYER = os.path.join(rr.ROOT, 'data', 'overlays', 'readings.json')
HAND_LAYER = os.path.join(rr.ROOT, 'data', 'overlays', 'layout_hand.json')
SIDES = {'n': 'north', 'e': 'east', 's': 'south', 'w': 'west', 'u': 'up', 'd': 'down'}
PLACES_LAYER = os.path.join(rr.ROOT, 'data', 'overlays', 'readings_places.json')
CLASSES = os.path.join(store_paths.readings_runs(), 'proofreading', 'final', 'classes.json')

# The accepted groups (review.md A2-A8): the classes each takes and what it writes. `check` is the reading's verdict
# that must still say so for the room to be written.
GROUPS = {
    'A2': {'classes': ['I3', 'I4', 'I5', 'I10', 'S10'], 'write': {'sky': 'underground', 'environment': 'interior'},
           'check': ('sky', ['under_rock'])},
    'A3': {'classes': ['I6', 'I7'], 'write': {'sky': 'open', 'environment': 'outdoor'},
           'check': ('indoors', [False])},
    'A4': {'classes': ['S5', 'S6', 'S12'], 'write': {'sky': 'underground'}, 'check': ('sky', ['under_rock'])},
    'A5': {'classes': ['S14'], 'write': {'sky': 'underground'}, 'check': ('sky', ['under_rock'])},
    'A6': {'classes': ['I9', 'S13'], 'write': {'sky': 'roofed', 'environment': 'interior'},
           'check': ('sky', ['roofed'])},
    'A7': {'classes': ['T1', 'T2'], 'write': {'up_a_tree': True}, 'check': ('up_a_tree', [True])},
    'A8': {'classes': ['S9', 'T3'], 'write': {'sky': 'open', 'up_a_tree': True}, 'check': ('sky', ['canopy', 'open'])},
}
SAID = ('sky', 'look_sky', 'environment', 'up_a_tree')
# Accepted, but nothing in the overlay the client reads takes them yet.
NOT_WRITTEN = {'A9': ['Y7'], 'A10': ['P1', 'P2', 'P4'], 'A11': ['S15']}
# Single rooms whose reading the review's class misreads, left out by hand with the reason.
SKIP = {
    'mume:16306880': 'Fallen Tree Trunk (Fangorn): a log lying on the ground; its boughs lead up to the forest roof, the '
                     'room itself is not up a tree (terrain_smoke pins it on the ground)',
}
# Rooms whose sky and environment the class would write against their own words or their place (the user,
# 2026-10-04: "DO what apply per description says. Apply "common sense" and zone knowledge as well"): their `sky` and
# `environment` are not written (the rules' sky stays), anything else (up_a_tree) still is. The decisions by place are
# in docs/readings-proposals/y8-space-review.md, "Applied 2026-10-04".
_ROOF = 'a roof stands over it in its words (an open side is not an open sky): the rules\' roof stays'
_WEB = ('a section of the Old Forest Road\'s spider-web tunnels in the canopy, read as a hollow tree: kept with the '
        'rest of the network (open under the Mirkwood canopy\'s gloom, aloft where A7 says), not a building')
SKY_HELD = {
    # A3 (open, outdoors) where the words put a roof over the room.
    'mume:11743224': 'Wagon House (Road to Tharbad): a lean-to off the barn; ' + _ROOF,
    'mume:5621048': 'Wooden Shelter (Grey Havens): a log shelter with one wall open; ' + _ROOF,
    'mume:5835860': 'Lean-to behind a Farmhouse (Road to Fornost): the farmhouse roof continued; ' + _ROOF,
    'mume:9566763': 'Open Storage Tent (Road to Fornost): a leather tent; ' + _ROOF,
    'mume:12787507': 'Airy Garrison (Road to Fornost): open-air barracks under a tent; ' + _ROOF,
    'mume:4483342': 'A Simple Building at the Garden\'s Edge (Fornost): a three-walled stable building; ' + _ROOF,
    'mume:8400374': 'Makeshift Armoury (Eregion): "has a roof and four walls"; ' + _ROOF,
    'mume:4779355': 'Dilapidated Storage Shed (Road to Tharbad): walls and ceiling of boards, the west wall open; ' + _ROOF,
    'mume:1598381': 'Stables (Ancient Broken Road): "a wooden roof to shield the animals"; ' + _ROOF,
    'mume:1445277': 'Covered Bridge over Loseithel (Ancient Broken Road): hides strung above the bridge; ' + _ROOF,
    'mume:5225498': 'Covered Bridge over Loseithel (Ancient Broken Road): a canopy of pelts overhead; ' + _ROOF,
    'mume:10140509': 'Guard Tower (Southern Mirkwood): "a thick leather canopy covers the guardtower"; ' + _ROOF,
    'mume:505520': 'Ground Floor of a Guard Tower (Southern Mirkwood): under the upper floor, hides between the poles; '
                   + _ROOF,
    'mume:14912194': 'North Tower (Rohan): a watchtower top under "the tower\'s slanted roof"; ' + _ROOF,
    'mume:3000869': 'Shielded Balcony (Bree): "walls and a roof stretching overhead"; ' + _ROOF,
    'mume:8138978': 'White Platform with a Pavilion (Rivendell): "Above is a roof made of darker wood"; ' + _ROOF,
    'mume:4790553': 'An Overgrown Archway (Rivendell): a "roofed archway"; ' + _ROOF,
    # A3 where a hand layout of the user's builds on the rules' space the open sky would dissolve.
    'mm:116183': 'Dreary Glade (Fornost): its words make it an open glade, but FIX.64\'s hand entry (the user, '
                       '2026-10-04, data/overlays/spaces.json house:mume:14610018#2) draws the Circular Temple as one '
                       'house with the glade and the tower\'s base; the open sky would dissolve that space: the hand '
                       'wins, reported to Map Editing',
    **{key: name + ' (Rivendell): open by its words, but its open sky dissolves the Northern Entrance\'s keep '
       '(keep:mume:11263752), the frame FIX.52\'s hand layout of the north of the Last Homely Home places its rooms '
       'in (data/overlays/spaces.json, the user, 2026-10-03): the hand wins, reported to Map Editing'
       for key, name in [('mume:1211593', 'A High, White Bridge'), ('mume:16771260', 'The Northern Last Homely Home'),
                         ('mume:14834', 'Northern Entrance of the Last Homely Home'),
                         ('mume:11476303', 'The Tower of the North'), ('mume:9878712', 'The High Garden'),
                         ('mume:12741270', 'In the Pavilion Gardens'), ('mume:15881740', 'Winding Building'),
                         ('mume:4075758', 'Ivy-draped Balcony'),
                         ('mume:11839563', 'Path towards the Northern Part of Elrond\'s Home')]},
    # A2 where the user's hand instance holds the room.
    **{key: name + ' (Tharbad): under rock by its words, but its stated sky takes it out of the River Bottom '
       '(compact:mume:2890247), the instance the user chose by hand for the underwater caves under the Greyflood '
       '(TODO 1.18, 2026-09-29), into a cave of its own: the hand wins, reported to Map Editing'
       for key, name in [('mm:116556', 'A Flooded Shaft'), ('mume:1586603', 'Deep in an Underwater Cave'),
                         ('mume:892888', 'A Dark Underwater Cave')]},
    # Rooms a hand layout places in a frame their stated sky would pull them out of (the hand's position no longer
    # applies: "room_not_in_frame"): the hand wins, reported to Map Editing.
    **{key: name + ': open by its words (a ship\'s deck), but FIX.74\'s hand ship instance (' + ship + ', the user, '
       '2026-10-04) holds it; its open sky splits Below Decks into a found house of its own, out of the ship\'s frame: '
       'the hand wins (the ship model draws the deck)'
       for key, name, ship in [('mume:6007578', 'Upon the White Ship (the Grey Havens)', 'ship:hand:white-ship-havens'),
                               ('mume:12373955', 'The Foredeck (the Grey Havens)', 'ship:hand:white-ship-havens'),
                               ('mume:1331448', 'The Aftdeck (the Grey Havens)', 'ship:hand:white-ship-havens'),
                               ('mm:1814', 'Upon the White Ship (Valinor)', 'ship:hand:white-ship-valinor'),
                               ('mm:1842', 'The Foredeck (Valinor)', 'ship:hand:white-ship-valinor'),
                               ('mm:1843', 'The Aftdeck (Valinor)', 'ship:hand:white-ship-valinor')]},
    'mm:38945': 'A Hidden Alcove (Moria): under rock by its words (it is already), but its stated sky makes a '
                       'found cave of it and four chambers Pandora\'s coordinates place in patch:mume:1399634 '
                       '(data/overlays/pandora.json): the hand wins',
    'mm:119462': 'Sapo\'s Smial (Bree): under the hill by its words, but its stated sky makes a cave of it inside '
                       'the hand-placed Bree frame (patch:mume:15286448, spaces.json): the hand wins',
    'mume:7986050': 'Arvegil\'s Stone Hall (Fornost): of solid rock by its words, but its stated sky makes a cave of '
                       'it outside the hand-placed Fornost instance (patch:mume:1685212, TODO 1.18): the hand wins',
    **{key: name + ' (Fornost): under the ruins by its words, but its stated sky makes found caves (In the Damp '
       'Cellar, the Black Dagger Guild, the Empty Basement, the Storage Room) inside the user\'s hand Fornost instance '
       '(patch:mume:1685212, TODO 1.18 and 2.1b), which folds its underground rooms into its frame by hand: the hand '
       'wins, reported to Map Editing'
       for key, name in [('mume:12728835', 'Entrance to the Black Dagger Guild'), ('mume:7993250', 'The Hidden Room'),
                         ('mume:13144447', 'The Empty Basement'), ('mume:1675344', 'The Guards\' Quarters'),
                         ('mume:624863', 'In a Prison Cell'), ('mume:11736986', 'The Dungeons'),
                         ('mume:3005783', 'In the Damp Cellar'), ('mume:1957452', 'In the Damp Cellar'),
                         ('mume:14085757', 'By the Stinking Pool'), ('mume:15346018', 'In the Stinking Pool'),
                         ('mm:4017', 'In the Quick Stream of Water'), ('mm:17731', 'Storage Room'),
                         ('mm:17732', 'Hidden Passage')]},
    **{key: name + ' (Angmar, Carn Dum): open by its words, but its open sky moves the Towering Keep\'s rooms of the '
       'user\'s hand stack (stack:mume:14857956, FIX.52) into a found keep: the hand wins, reported to Map Editing'
       for key, name in [('mume:9541723', 'Ornate Balcony'), ('mume:9055211', 'Fountain Court')]},
    # Held until 2026-10-08 as a found-tool limit (L-4 moved rooms of patch:mume:288842's frame as world rooms and a load
    # refused the stored moves). The limit is gone with FIX.88: stated, `found run` passes its checks and the refresh
    # takes the seven entries. But the patch is the user's hand instance (spaces.json, TODO 1.18: "the Underwater Tunnel
    # under the Isen, with the Crumbling Chamber and the Battlefield Tomb folded in"), and stated the rules enter it
    # from the battlefield (mume:12925058 down into the Battlefield Tomb), not from the Isen (mume:288842 down into the
    # Underwater Channel): all 16 rooms of the instance are seated elsewhere, six of them rooms no reading names. The
    # hand wins until the user says which way in the instance has (tried and measured 2026-10-08, TODO Y.8).
    **{key: name + ' (Rohan): under rock by its words, but stated it moves the way into the user\'s hand instance of '
       'the flooded catacombs (patch:mume:288842, TODO 1.18) from the Isen to the battlefield and seats its 16 rooms '
       'elsewhere: the hand wins, a question for the user (the found tool takes it since FIX.88)'
       for key, name in [('mume:10584932', 'End of the Underwater Tunnel'), ('mume:10745525', 'Under the Altar'),
                         ('mume:13140247', 'Battlefield Tomb'), ('mume:13795741', 'At a Rock Wall'),
                         ('mume:14552960', 'Underwater Tunnel'), ('mume:2771518', 'Flooded Catacombs'),
                         ('mume:6271798', 'Bend in the Catacomb'), ('mume:6752978', 'A Dark Catacomb'),
                         ('mume:7049958', 'Underwater Tunnel'), ('mume:7801535', 'A Twisting Tunnel')]},
    # Held until 2026-10-08 as a found-tool limit (a stored fit a load did not reproduce). Gone with FIX.88: stated,
    # `found run` passes its checks. But they split a cave of ten rooms (cave:mume:2714657, The Ledge of Theddin's
    # Deep) out of the user's Weathertop instance (patch:mume:16715582), whose rules' patch then takes another anchor,
    # kind (cave to house) and parent (keep:mume:14532427): 82 rooms stand elsewhere or in another frame. The same question
    # as the Great Hall's twenty rooms below: the hand wins (tried and measured 2026-10-08, TODO Y.8).
    'mume:12699848': 'The Bottom of Theddin\'s Deep (Weathertop): under rock by its words, but stated it splits a cave '
                     'of ten rooms out of the user\'s Weathertop instance (patch:mume:16715582) and re-anchors what is '
                     'left: the hand wins, a question for the user (the found tool takes it since FIX.88)',
    'mume:15369509': 'Research Chamber (Weathertop): under the hill by its words, but stated it splits a cave of ten '
                     'rooms out of the user\'s Weathertop instance (patch:mume:16715582) and re-anchors what is left: '
                     'the hand wins, a question for the user (the found tool takes it since FIX.88)',
    **{key: name + ' (Weathertop): under the hill by its words, but its stated sky makes caves (the Narrow Passage, '
       'the Secret Back Room) inside the user\'s Weathertop instance, which is one instance with its pieces turned '
       'down by hand (big_places_smoke): the hand wins, reported to Map Editing'
       for key, name in [('mume:5438634', 'Secret Back Room'), ('mume:12772890', 'The White Vault'),
                         ('mume:12919162', 'Rubbish Heap'), ('mume:13446205', 'The Vaulted Hallway'),
                         ('mume:14160765', 'The Great Hall of Celepharn'), ('mume:16468046', 'The Great Hall of Celepharn'),
                         ('mume:3157644', 'The Vaulted Hallway'), ('mume:4189157', 'The Vaulted Hallway'),
                         ('mume:4727809', 'The Rubble-filled Cellar'), ('mume:5094712', 'The Great Hall of Celepharn'),
                         ('mume:5567152', 'Inside the Cairn'), ('mume:575840', 'The Hold'),
                         ('mume:711796', 'The Great Hall of Celepharn'), ('mume:7422774', 'Entrance to the Great Hall'),
                         ('mume:7478318', 'The Great Hall of Celepharn'), ('mume:823249', 'The Vaulted Hallway'),
                         ('mume:8242961', 'The Dome of Constellations'), ('mume:9176388', 'End of the Great Hall'),
                         ('mume:9196156', 'The Great Hall of Celepharn'), ('mume:9600064', 'The Long Hallway')]},
    **{key: 'Abandoned Hobbit Hole (the Shire, Bridgefields): a hole under the hill by its words, but stated it joins '
       'the tunnels\' cave (cave:mume:2817864) and changes how the hand-checked ways in at 2773 (a hut) and 2783 (a cave '
       'mouth) stand (local_spaces_smoke): held, reported to Map Editing'
       for key in ['mume:15013023', 'mume:13133838', 'mume:3405010']},
    # A6 (roofed, inside) where the room is no hollow tree or house.
    'mume:10843050': 'Webs among the Trees; ' + _WEB,
    'mume:14520615': 'Creaking Boughs; ' + _WEB,
    'mume:4134274': 'Dark, Webbed Landing; ' + _WEB,
    'mume:3071579': 'Dark, Webbed Passage; ' + _WEB,
    'mume:935505': 'Webbed Gangway; ' + _WEB,
    'mume:9615114': 'Webbed Junction; ' + _WEB,
    'mume:10422232': 'Vine-covered Arbour (Lorien): a vine latticework under mallorn crowns, shade rather than a roof; '
                     'its FOREST sky stays open',
    'mume:2527569': 'Barad-dur (Valinor): the reading\'s sky is a guess with no quote; nothing to apply',
}
# Released 2026-10-10 (TODO B.6 P3, the user's answers 2 and 5): Y.8's 60 rooms inside the user's hand layouts ("Yes,
# readings win") and the 12 held as a found-tool limit (the Rohan catacombs, Theddin's Deep): their skies are written.
# Each keeps the reason it was held as its origin note in both generated layers; to turn one back, take its key off
# this list (it is held again) and drop its accept rows of batch P3-held.
SKY_RELEASED_KEYS = (
    'mm:116183',  # Dreary Glade (Fornost)
    'mume:1211593', 'mume:16771260', 'mume:14834', 'mume:11476303', 'mume:9878712', 'mume:12741270',
    'mume:15881740', 'mume:4075758', 'mume:11839563',  # Rivendell north
    'mm:116556', 'mume:1586603', 'mume:892888',  # the Greyflood's underwater caves
    'mume:6007578', 'mume:12373955', 'mume:1331448', 'mm:1814', 'mm:1842', 'mm:1843',  # the White Ships
    'mm:38945', 'mm:119462', 'mume:7986050',  # Moria's alcove, Sapo's Smial, Arvegil's Stone Hall
    'mume:12728835', 'mume:7993250', 'mume:13144447', 'mume:1675344', 'mume:624863', 'mume:11736986', 'mume:3005783',
    'mume:1957452', 'mume:14085757', 'mume:15346018', 'mm:4017', 'mm:17731', 'mm:17732',  # Fornost
    'mume:9541723', 'mume:9055211',  # Carn Dum
    'mume:5438634', 'mume:12772890', 'mume:12919162', 'mume:13446205', 'mume:14160765', 'mume:16468046', 'mume:3157644',
    'mume:4189157', 'mume:4727809', 'mume:5094712', 'mume:5567152', 'mume:575840', 'mume:711796', 'mume:7422774',
    'mume:7478318', 'mume:823249', 'mume:8242961', 'mume:9176388', 'mume:9196156', 'mume:9600064',  # Weathertop
    # The Bridgefields' holes (mume:15013023, mume:13133838, mume:3405010) were released and STOPPED the same day:
    # underground, the hobbit-holes' front at 2773 is drawn as a cave mouth, not a hobbit-hole (local_spaces_smoke,
    # side_doors_drawn). They stay held until the user says which look wins (TODO B.6 P3).
    # The 12 held as a found-tool limit (answer 5).
    'mume:10584932', 'mume:10745525', 'mume:13140247', 'mume:13795741', 'mume:14552960', 'mume:2771518', 'mume:6271798',
    'mume:6752978', 'mume:7049958', 'mume:7801535',  # the Rohan catacombs
    'mume:12699848', 'mume:15369509',  # Theddin's Deep
)
# Released, then STOPPED on the found run (2026-10-10): their stated sky takes the room out of the user's hand or
# Pandora frame, or out of its place reading's space (place_by_hand check, place_readings_land.sh). The user's "readings
# win" is for the look, not for which space a room belongs to. Held for `sky`; since 2026-10-10 (the user: "Look-only
# sky", TODO B.6 P3b) each is written as a `look_sky` instead (LOOK_ONLY_KEYS): the look reads it, the space rules do not,
# so no room leaves its frame. Its `environment` is not written (the space rules read that too).
SKY_STOPPED_KEYS = (
    'mm:4017',
    'mume:1211593',
    'mm:1842',
    'mm:1843',
    'mume:16771260',
    'mm:17732',
    'mm:119462',
    'mume:14834',
    'mm:1814',
    'mm:17731',
    'mume:11476303',
    'mume:9878712',
    'mume:12741270',
    'mume:5438634',
    'mume:7986050',
    'mm:116556',
    'mm:38945',
    'mume:15881740',
    'mume:4075758',
    'mume:10584932',
    'mume:10745525',
    'mume:11736986',
    'mume:11839563',
    'mume:12373955',
    'mume:12699848',
    'mume:12728835',
    'mume:13140247',
    'mume:13144447',
    'mume:1331448',
    'mume:13795741',
    'mume:14085757',
    'mume:14552960',
    'mume:15346018',
    'mume:15369509',
    'mume:1586603',
    'mume:1675344',
    'mume:1957452',
    'mume:2771518',
    'mume:3005783',
    'mume:5567152',
    'mume:6007578',
    'mume:624863',
    'mume:6271798',
    'mume:6752978',
    'mume:7049958',
    'mume:7801535',
    'mume:7993250',
    'mume:892888',
)
SKY_RELEASED = {key: SKY_HELD.pop(key) for key in SKY_RELEASED_KEYS if key not in SKY_STOPPED_KEYS}
# The rooms whose reading's sky is written as `look_sky` (the look alone), not `sky` (TODO B.6 P3b, the user, 2026-10-10:
# "Look-only sky"). To undo one, take its key off this tuple.
LOOK_ONLY_KEYS = SKY_STOPPED_KEYS
HOLLOW_TERRAIN = ('TUNNEL', 'CAVERN')
LID_NOTE = ('look only (`look_sky`, FIX.1366): a tunnel up a tree over a floor no sun reaches is drawn closed; its sky stays as '
            'stated, which places it')
LID_WAITS = {
    'mume:2175070': 'Mirkwood web tunnel 107061, in no frame of the cave shell: its lid waits for a picture',
    'mume:9288483': 'Mirkwood web tunnel 107062, in no frame of the cave shell: its lid waits for a picture',
}


def closed_over(room, write):
    return write.get('sky') == 'open' and write.get('up_a_tree') is True and room.get('terrain') in HOLLOW_TERRAIN \
        and room['flags'].get('sundeath') == 'NO_SUNDEATH'


def look_note(key):
    """The origin note of a LOOK_ONLY_KEYS room: why its sky is the look's alone, and what it was held for."""
    return ('look only (`look_sky`, TODO B.6 P3b, the user, 2026-10-10: "Look-only sky"): its stated sky took it out of '
            'a hand or Pandora frame or its reading\'s space (SKY_STOPPED_KEYS); held before for: ' + SKY_HELD.get(key, ''))


def released_note(key):
    """The origin note of a room SKY_RELEASED: what the hand layout held and why, so the release can be turned back."""
    return ('held until 2026-10-10 (SKY_HELD), released by the user\'s word (TODO B.6 P3: readings win); was: '
            + SKY_RELEASED[key])


# Fields of readings.json that decide what this layer would say.
DECIDED = ('sky', 'environment', 'up_a_tree')


def verdict(reading, name):
    v = (reading.get('verdicts') or {}).get(name)
    return v if isinstance(v, list) and v else None


def plan(mm, keys, index, readings, classes, decided, with_skies=False, looked=frozenset()):
    """(rooms, report): the layer's rooms by overlay key and what was left out."""
    by_id = {c['id']: c for c in classes if c.get('id')}
    report = collections.OrderedDict()
    count = collections.Counter()
    conflicts = []
    rooms = {}
    for group in sorted(GROUPS, key=lambda g: int(g[1:])):
        spec = GROUPS[group]
        for cid in spec['classes']:
            for key in (by_id.get(cid) or {}).get('keys') or []:
                i = index.get(key)
                r = readings.get(key)
                if i is None or r is None:
                    count['not on the map or not read'] += 1
                    continue
                if (r.get('reader') or {}).get('prompt') != 'rr-6' or r.get('text_hash') != rr.text_hash(mm, i):
                    count['reading not current'] += 1
                    continue
                if key in SKIP:
                    count['left out by hand (SKIP)'] += 1
                    continue
                field, wanted = spec['check']
                v = verdict(r, field)
                if not v or v[0] not in wanted:
                    count['the reading no longer says so'] += 1
                    continue
                write = dict(spec['write'])
                look = with_skies and key in LOOK_ONLY_KEYS and 'sky' in write
                if look:
                    write = {f: value for f, value in write.items() if f not in ('sky', 'environment')}
                    write['look_sky'] = spec['write']['sky']
                elif with_skies and key in SKY_HELD and ('sky' in write or 'environment' in write):
                    write = {f: value for f, value in write.items() if f not in ('sky', 'environment')}
                    if not write:
                        count['sky held by place (SKY_HELD), ' + group] += 1
                        continue
                if not with_skies:
                    write = {f: value for f, value in write.items() if f not in ('sky', 'environment')}
                    if not write:
                        count['held: its sky waits for the space review, ' + group] += 1
                        continue
                if mm[i]['flags'].get('sundeath') == 'SUNDEATH' and (write.get('sky', 'open') != 'open'
                                                          or write.get('look_sky', 'open') != 'open'
                                                          or write.get('environment', 'outdoor') != 'outdoor'):
                    count['SUNDEATH: the flag wins'] += 1
                    continue
                if (key in SKY_RELEASED or look) and mm[i]['flags'].get('sundeath') == 'NO_SUNDEATH' \
                        and 'open' in (write.get('sky'), write.get('look_sky')):
                    count['NO_SUNDEATH: the flag wins'] += 1
                    continue
                said = decided.get(key)
                if said:
                    count['readings.json decides it'] += 1
                    differs = {f: (said[f], write[f]) for f in write if f in said and said[f] != write[f]}
                    if differs:
                        conflicts.append({'key': key, 'name': mm[i]['name'], 'group': group, 'class': cid,
                                          'readings.json vs reading': differs})
                    continue
                lid = closed_over(mm[i], write) and key not in looked
                if lid and key in LID_WAITS:
                    count['look_sky waits for a picture (LID_WAITS), ' + group] += 1
                    lid = False
                if lid:
                    write['look_sky'] = 'roofed'
                    count['look_sky written (a closed hollow up a tree), ' + group] += 1
                entry = rooms.setdefault(key, {})
                for f, value in write.items():
                    entry[f] = value
                quote = v[2] if len(v) > 2 else ''
                note = 'reading (tools/readings_skies.py, Y.8): %s %s, %s %s "%s"' % (group, cid, field, v[1], quote)
                if key in SKY_RELEASED and ('sky' in write or 'environment' in write):
                    note += '; ' + released_note(key)
                if look:
                    note += '; ' + look_note(key)
                if lid:
                    note += '; ' + LID_NOTE
                entry['note'] = (entry['note'] + '; ' + note) if 'note' in entry else note
                count['written, ' + group] += 1
                if look:
                    count['look_sky written (LOOK_ONLY_KEYS), ' + group] += 1
    for group, cids in NOT_WRITTEN.items():
        count['accepted, no field yet, ' + group] = sum(len((by_id.get(c) or {}).get('keys') or []) for c in cids)
    report['counts'] = dict(sorted(count.items()))
    report['rooms written'] = len(rooms)
    report['readings.json says otherwise (for Map Editing)'] = conflicts
    return rooms, report


def trees(mm, index, readings, decided, rooms, report):
    """Adds `up_a_tree` for every room with a current reading that the classes above left without one (ARCH.26): the
    reading's verdict as it is, with a note where it is true. Left out: a room whose reading is not current, a room in
    SKIP, a room readings.json says up_a_tree for (it wins anyway, and a disagreement is listed for Map Editing)."""
    count = collections.Counter()
    conflicts = []
    for key in sorted(readings):
        i = index.get(key)
        r = readings[key]
        v = verdict(r, 'up_a_tree')
        if i is None or not v or not isinstance(v[0], bool):
            continue
        if (r.get('reader') or {}).get('prompt') != 'rr-6' or r.get('text_hash') != rr.text_hash(mm, i):
            count['up_a_tree: reading not current'] += 1
            continue
        if key in SKIP:
            count['up_a_tree: left out by hand (SKIP)'] += 1
            continue
        said = (decided.get(key) or {}).get('up_a_tree')
        if said is not None:
            count['up_a_tree: readings.json decides it'] += 1
            if said != v[0]:
                conflicts.append({'key': key, 'name': mm[i]['name'], 'readings.json vs reading': {'up_a_tree': [said, v[0]]}})
            continue
        entry = rooms.get(key, {})
        if 'up_a_tree' in entry:
            count['up_a_tree: written by its class'] += 1
            continue
        entry = rooms.setdefault(key, {})
        entry['up_a_tree'] = v[0]
        if v[0]:
            quote = v[2] if len(v) > 2 else ''
            note = 'reading (tools/readings_skies.py, ARCH.26): up_a_tree %s "%s"' % (v[1], quote)
            entry['note'] = (entry['note'] + '; ' + note) if 'note' in entry else note
        count['up_a_tree: written, %s %s' % (str(v[0]).lower(), v[1])] += 1
    report['counts'] = dict(sorted({**report.get('counts', {}), **count}.items()))
    report['rooms written'] = len(rooms)
    report['readings.json says otherwise (for Map Editing)'] = report.get('readings.json says otherwise (for Map Editing)', []) + conflicts
    return rooms, report


def own_spaces(path):
    if not os.path.exists(path):
        return []
    return [entry.get('rooms') or [] for entry in store_paths.read_json(path).get('spaces', {}).values() if isinstance(entry, dict)]


def trunk_hollows(mm):
    exits = {i: {SIDES[d]: list(to) for d, to in room.get('exs', {}).items() if d in SIDES} for i, room in mm.items()}
    return trunks.trunks_of({i: (room.get('name', ''), room.get('desc', ''), exits[i], tuple(room.get('at', (0, 0))[:2])) for i, room in mm.items()})


def in_trunks(mm, index, spaces, decided, rooms, report):
    """Adds the closed sky of class A6 for the rooms of a hand's own space whose every room is a trunk hollow (trunks_of()), where their
    terrain leaves them in the open and nothing states a sky."""
    count = collections.Counter()
    hollow = trunk_hollows(mm)
    for keys in spaces:
        if not keys or any(index.get(key) not in hollow for key in keys):
            continue
        for key in keys:
            room, entry = mm[index[key]], rooms.get(key, {})
            if room_sky.terrain_sky(room.get('terrain')) != 'open' or room['flags'].get('sundeath') == 'SUNDEATH' \
                    or set(entry) & {'sky', 'look_sky', 'environment'} or set(decided.get(key, {})) & {'sky', 'environment'}:
                continue
            note = 'reading (tools/readings_skies.py, MAPEDIT.891): A6, a space of trunk hollows only (room.trunk) has the wood over it'
            rooms[key] = dict(entry, **GROUPS['A6']['write'], note='; '.join(filter(None, (entry.get('note', ''), note))))
            count['sky written (a space of trunk hollows only)'] += 1
    report['counts'] = dict(sorted({**report.get('counts', {}), **count}.items()))
    report['rooms written'] = len(rooms)
    return rooms, report


def decided_by(path):
    """Overlay key -> {field: value} of what readings.json states for the fields this layer would write."""
    if not os.path.exists(path):
        return {}
    rooms = json.load(open(path, encoding='utf-8')).get('rooms', {})
    out = {}
    for key, entry in (rooms.items() if isinstance(rooms, dict) else ()):
        if isinstance(entry, dict):
            said = {f: entry[f] for f in DECIDED if f in entry}
            if said:
                out[key] = said
    return out


def looked_by(path):
    if not os.path.exists(path):
        return frozenset()
    with open(path, encoding='utf-8') as handle:
        rooms = json.load(handle).get('rooms', {})
    return frozenset(key for key, entry in rooms.items() if isinstance(entry, dict) and ('sky' in entry or 'look_sky' in entry))


def todays_classes(classes, joined, mm, keys, index):
    if all(key in index for c in classes for key in c.get('keys') or []):
        return classes
    now = {}
    with open(store_paths.require(joined), encoding='utf-8') as handle:
        for line in handle:
            row = json.loads(line)
            i = row['id']
            if row['key'] not in index and i in mm and mm[i]['name'] == row['name']:
                now[row['key']] = keys[i]
    return [dict(c, keys=[now.get(key, key) for key in c.get('keys') or []]) for c in classes]


def dropped(path, rooms):
    if not os.path.exists(path):
        return {}
    out = {}
    for key, entry in store_paths.read_json(path)['rooms'].items():
        lost = [f for f in SAID if f in entry and f not in rooms.get(key, {})]
        if lost:
            out[key] = lost
    return out


def naming(lost, mm, index):
    lines = ['%d rooms of the layer would lose what it says of them:' % len(lost)]
    for key, fields in sorted(lost.items()):
        name = mm[index[key]].get('name', '') if key in index else '(not on this map)'
        lines.append('  %s %s: %s' % (key, name, ', '.join(fields)))
    return '\n'.join(lines)


def layer(rooms, report):
    return overlay_layer.layer(
        comment=[
            'GENERATED by tools/readings_skies.py (TODO Y.8, docs/proofreading/review.md group A) from the room readings '
            'of the proofreading\'s accepted classes A2-A8. A SHIPPED layer (MapOverlay.DEFAULTS) under readings.json, '
            'spaces.json and every hand layer, so a hand wins. Never edit by hand: run the tool again; put a correction '
            'in readings.json. A1 is Map Editing\'s (readings.json). Each room\'s `note` is its provenance; beyond the '
            'classes, every other room with a current reading gets its verdict as `up_a_tree` (ARCH.26: the reading is the '
            'one source), a true one with its note, a false one (the reading\'s verdict for a room on the ground) without.',
            'Rooms written: %d. Skies and environments as the user decided on 2026-10-04 (applied per the words, with '
            'common sense by place; SKY_HELD lists the rooms held back and why).' % report['rooms written'],
        ],
        rooms=rooms,
    )


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--readings', default=rr.READINGS)
    ap.add_argument('--classes', default=CLASSES)
    ap.add_argument('--out', default=LAYER)
    ap.add_argument('--report', default='', help='also write the report to this JSON file')
    ap.add_argument('--dry-run', action='store_true', help='print the report only')
    ap.add_argument('--accept-drops', action='store_true', help='write even though rooms of the layer at --out lose a '
                    'sky, an environment or up_a_tree (refused otherwise)')
    ap.add_argument('--with-skies', action='store_true', help='kept for old commands: sky and environment are written by '
                    'default since the user\'s decision of 2026-10-04')
    ap.add_argument('--hold-skies', action='store_true', help='write only up_a_tree, as before the space review')
    a = ap.parse_args()
    mm = rr.load(a.map)
    keys, index = rr.by_key(mm)
    readings = rr.stored_readings([a.readings])
    classes = json.load(open(store_paths.require(a.classes), encoding='utf-8'))
    classes = todays_classes(classes, os.path.join(os.path.dirname(a.classes), 'joined.jsonl'), mm, keys, index)
    decided = decided_by(READINGS_LAYER)
    rooms, report = plan(mm, keys, index, readings, classes, decided, not a.hold_skies, looked_by(PLACES_LAYER))
    rooms, report = in_trunks(mm, index, own_spaces(HAND_LAYER), decided, rooms, report)
    rooms, report = trees(mm, index, readings, decided, rooms, report)
    print(json.dumps(report, ensure_ascii=False, indent=1))
    lost = {} if a.accept_drops else dropped(a.out, rooms)
    if lost and not a.dry_run:
        sys.exit('nothing written. ' + naming(lost, mm, index) + '\n--accept-drops writes it all the same.')
    if lost:
        print('a run would be refused. ' + naming(lost, mm, index))
    if a.report:
        with open(a.report, 'w', encoding='utf-8') as f:
            json.dump(report, f, ensure_ascii=False, indent=1)
    if a.dry_run:
        return
    overlay_layer.write_layer(a.out, layer(rooms, report))
    print('wrote', a.out, '(%d rooms)' % len(rooms))


if __name__ == '__main__':
    main()
