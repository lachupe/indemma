---
id: "FIX.159"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.159"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.159 — bridges_ground_smoke red on main: two more bridges (104816, 118836) stand with an end off their ground
## Goal and scope

`tests/bridges_ground_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache bridges_ground_smoke`), the same failure both times:

```
ERROR: FAIL No bridge stands with an end off the ground it leads to, but the 5 known: 2 more (104816, 118836)
test_support: FAIL, exit 1 (failed is set; 12 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/bridges_ground_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/bridges_ground_smoke.log` (the rerun), aza desktop.
Already red on the aza desktop at 2eec44c9 (2026-10-09, the verifier's whole-map run, the same map); not bisected.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- bridges_ground_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/bridges_ground_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh bridges_ground_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Verdict (2026-10-14, mume-da/reds-ground): a deliberate move of the land; the two recorded with the commit cited.**
On this tree (64dd9ba9b, adra.xml md5 879e3bd8) exactly two bridges stand stranded, 104816 (Rope Bridge, a miniature;
its west end 0.75 off the floor of 104654 past it) and 118836 (Covered Bridge over Loseithel, a miniature; its north
end 1.49 and its south end 1.24 off the ground past them), and none of the five KNOWN_STRANDED of 2026-10-07 (107120,
108045, 108046, 118068, 118069). 2eec44c91 is green for these two (`--rooms=104816,118836`, run here), so the record's
"already red at 2eec44c9" was another set. git bisect 2eec44c91..64dd9ba9b on the two names `78d06d507` (2026-10-10,
"The one bake of Wire what's read (package 6)": the user's decision to bake Y.1's readings in, 12,281 rooms moved by up
to 2.3): it moved the world's rooms the two miniatures' decks lead to. Deliberate, so recorded: KNOWN_STRANDED is now
those two, with the commit, and emptied of the five mended ones (tighter than before). The decks are still to be
fixed (the list's rule: emptied as they are fixed, never added to; added here by the caller's instruction for a
deliberate land change).

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: c40b6b3a2 on mume-da/reds-ground (tests/bridges_ground_smoke.gd)
Implemented: KNOWN_STRANDED = 104816, 118836 (78d06d507 cited); the five of 2026-10-07 taken out, mended.
Validation: bridges_ground_smoke red before ("2 more (104816, 118836)"), green after (rc 0; stranded 104816, 118836;
hanging 3474, 118069); bisect logs in the session's scratchpad, not kept.
Next action: a layout session to seat the two decks on the moved land (the Rope Bridge's west end, the Covered
Bridge over Loseithel's two ends) and empty the list; 107120 may also leave KNOWN_HANGING (not hanging now).
Blockers / unverified: nothing rendered.

### 2026-10-15 code-mapedits (branch fix159 off land/mapedits-1015)

Red again on main aaccd26c4 and on land/mapedits-1015, the same both: `No bridge stands with an end off the ground it
leads to, but the 2 known: 1 more (113774)` and `No bridge's end with no way off it hangs over a drop, but the 3
known: 1 more (118068)`. Cause: both rooms are world rooms on storey 1, and since FIX.211 (6372fa624, 2026-10-15: the
window draws the ground under a storey of the world over it) the smoke sees the ground under them. Off-screen
pictures (`FIX.159-*-before`) show real faults that were there before, unseen: a plank deck floating a storey over
the hills (113774), and a whole deck floating a storey over the brushwood with no tree under it, its west end over
the air (118068). Mended, not listed:
- **113774** Narrow, Wooden Rope-bridge: MMapper drew it a storey over the Sloping Ravine (113179), its way west
  leading to a room drawn east of it (113156) and its way east two cells on (113155). A hand position
  (tools/place_by_hand/barren_hills_rope_bridge.json -> data/overlays/spaces.json, key fp:99b3b03d1b88, `over`, as
  MAPEDIT.26's) stands it over the ravine on the ground storey. Its deck stood then BRIDGE_CLEARANCE over the ravine,
  3 over the ground east of it, which nothing could rise to (its ways meet no room beside it). Code:
  MapLayout.deck_bank() (src/shared/map/map_layout.gd): for a hand `over` bridge whose ways meet no room beside its deck,
  the deck is held at the ground of the rooms beside its two sides and arches over the room under it (the existing
  arch rule, arch_of()); every other bridge keeps held_bank() (only two hand lines say `over`; MAPEDIT.26's deck meets
  its banks beside it and is unchanged). Undo: drop the spaces.json line and the json; deck_bank() falls back to
  held_bank() then.
- **118068** High in a Tree: "High in the top of this old tree ... A man-made, sturdy rope bridge has been
  constructed here, stretching to connect a tree to the east". The room is the treetop the bridge starts from: its
  hand entry in data/overlays/readings.json (mume:2268712) `add: bridge:rope@east` -> `up_a_tree: true`, so it is
  drawn up its tree (RoomFacts.stands_aloft(): a bridge prop kept it off the tree), and the rope bridge is High in a
  Tree's (118069) deck east of it, whose west end now meets this treetop (gap -0.01). Undo in the entry's note.
Adviser (opus) consulted on 113774 (the arch through deck_bank(); no clearance override; no re-placing of cell 88).
Pictures (off screen, xvfb, Forward+ on the RTX 3060 Ti, noon, the user's overlay as committed), in
/home/aza/mume/captures-2026-10-15/code/, each `-before`/`-after`: FIX.159-113774-play, -low (an arched rope bridge
over the ravine, its ends on the hills), -eyes; FIX.159-118068-play, -low (a tree under the platform, the rope bridge
on east), -eyes (in the crown). The MMapper ways of 113774 still draw ONE WAY lines (113155's and 113156's ways back
are unmapped): the map's data, not changed.
Smoke: bridges_ground_smoke green (stranded 104816, 118836; hanging 3474, 118069: the known lists unchanged);
farm_house_smoke holds 113774 over 113179 on the ground storey.
Found refresh: needed for the combined layer change (spaces.json's new `over` line, readings.json's 118068 entry);
the designated writer's.
Gate: tools/quick_gate.sh deck_level_smoke farm_house_smoke falls_hand_smoke waterfalls_smoke bridges_ground_smoke under_bridge_smoke props_smoke great_gates_smoke: PASSED, 11 of 11 (1178 s, none cached).
Status then: needs-verification (the two places in the game).

### 2026-10-16 code-mapedits, world_surface_smoke (branch fix159b off origin/main 2a29b2a73)

After the landing (f21371742) world_surface_smoke, not in the first gate, was red on main: `113179 under 113774: 1.50
(arch 3.50, dip 1.50)` and `113155 at -6.0/0.0/6.0: ... under the deck's 0.65`. Both are the test asking what the
drawing does not, not a drawing fault; the look is unchanged (no new pictures):
- The deck over the Sloping Ravine is held at the ground beside it and arches over the ravine, its middle the whole
  BRIDGE_CLEARANCE over it (1.50 + arch 3.50 = 5.0), the case held_bank() already has (the Bridge over the Water,
  2434). The test now asks MapLayout.deck_bank(), which is held_bank() but for this hand `over` case; the held list
  stays at most 3 (2434, 110559, 113774).
- 113155 is 113774's way east but stands two cells east of it; the drawing asks MapElevation.abutment() only of the
  room across a side (controls()), and across 113155's west side is cell 88, not the bridge. The test now counts a
  bank only where the bridge stands beside it across that side (MapLayout.beside()).
Change: tests/world_surface_smoke.gd only.
Gate: tools/quick_gate.sh world_surface_smoke bridges_ground_smoke farm_house_smoke deck_level_smoke under_bridge_smoke:
PASSED, 8 of 8.

Closed 2026-10-25 by the user ("Close FIX.159, 144 and 132; close fix 231 and 184").
