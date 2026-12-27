---
id: "MAPEDIT.552"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedit orphans"
request_id: "1fd4fb564cf379afa84069ae424040ca"
requested_at: "2026-11-09T23:07:38Z"
verification: {"visual": "12855 south shows the palisade gate with a wooden leaf and a single palisade"}
topic_plan: "self"
fast_check: "tests of its branch"
deep_check: "bake verification of the landing package"
implementers: ["5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit orphans", "Mapedits"]
stage: "in-progress"
branch: "claude/mapedit-orphans-1227-abd506"
worktree: "mapedit-orphans-1227-abd506"
assignment: {"session": "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "name": "Mapedit orphans", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mapedit-orphans-1227-abd506", "branch": "claude/mapedit-orphans-1227-abd506", "started": "2026-12-26T23:29:21Z"}
---

# MAPEDIT.552 — the is no exit to the north

## Request and captured context

```json
{
  "context": {
    "current_room": "13228",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13228"
  },
  "created_at": "2026-11-09T23:07:38Z",
  "description": "the is no exit to the north",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1fd4fb564cf379afa84069ae424040ca",
  "rooms": [
    {
      "authored": {
        "centre": [
          339.0,
          -185.0
        ],
        "frame": "space:dunlending-hut",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:dunlending-hut",
        "position": [
          339.0,
          -185.0,
          0.0
        ]
      },
      "key": "mume:15742969",
      "map_id": "13228",
      "mmapper_cell": [
        339,
        -185,
        0
      ],
      "name": "Entrance to a Village"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-10 (batch hand-20261110-dunland-b3, branch mapedit/dunland-village-b3): the map flags the palisade door between Entrance to a Village 13228 (north) and In Front of a Palisade 12998 (south) HIDDEN on both faces, so with Discovery on the side stood as a whole wall. 12998's words name "a crudely made palisade gate" in plain sight, so both faces got a hand `side_kinds` entry {kind fence, height high, gate, seen} in data/overlays/readings.json (MapPresentation.seen_gate(), as Buckland's North-Gate, MAPEDIT.24). Probe with Discovery on and no secrets found: before, both sides closed (no opening, no door); after, 13228 north is a fence with its door (the gate) and 12998 south opens onto the village's portal. The way stays secret to the client (DiscoveryPolicy unchanged). Undo: delete the mume:15742969 and mume:12370036 entries from readings.json. Visual acceptance: pending.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1951.json):

> There is an exit, but the palisade is doubled

## Outcome 2026-11-15 (me1115c, branch mapedit/me1115c)

The exit is the village instance's own gate in its outer palisade (readings_instances, camp, way 12998:south|13228:north); my two hand `fence`+gate faces (readings.json) drew a second, inner palisade across 13228's north edge. Both hand entries removed so the instance's gate stands alone. Undo: put the two entries back (git history, 2026-11-10 lines for mume:15742969 and mume:12370036). Visual: preview capture of 13228, user's look pending.

## Scope widened 2026-11-16: one systematic solution for every hidden palisade gate

The user, 2026-11-16, at A Small Encampment 12855 (the Dunland camp's south way to 12862, drawn as a grey stone door with a
light rim in the gap of the palisade): "If this is a fence, shall we just use fence gate here? We have proper gate for palisade,
right?", and on this ticket: it "requires a systematic solution for all places like this", not one hand fix per place.

The same fault in two places so far:
- 12998|13228 (this ticket): the village's palisade door, HIDDEN on both faces.
- 12855:south|12862:north: the camp's way out, HIDDEN with a plank leaf, its closure a fence; the edge says `palisade: 0`.

Why: the map flags these ways HIDDEN, so the game draws a found secret door's leaf (found_leaf rock: a grey stone slab in a
pale frame). Nothing marks the way as the palisade's gate. bake/city_ring.py lays a palisade ring's gate as a bare gap between the
fence ends, with no gate model unless the frame's own lettered `rings` row names one (towns() `gates`). A town ring found from
the rooms (the camp) never gets one.

The systematic solution (not done yet):
1. Wherever a palisade ring (city_ring, any town) has a way out, it stands the culture's palisade gate there:
   Settlements.ring_gate_model(), i.e. Dunland_Palisade_Gate for a Dunlending place, Palisade_Gate_Tower otherwise, the bronze
   gate where the words name it.
2. That way is the palisade's gate (`palisade` >= 1 on the face), so the client hangs the gate's own wooden leaf in it and never
   draws the secret door's stone leaf or a whole wall there. Discovery still hides the way until it is found (DiscoveryPolicy
   unchanged).
3. No hand `side_kinds` entry per place: the 2026-11-10 hand faces here were what doubled the palisade.
4. A census over every palisade ring: each way out has a gate model; none draws a stone secret leaf.
Acceptance: 12855 S and 12998|13228 show the palisade gate with a wooden leaf, single palisade, Discovery on and off.

## Triage 2026-11-30

Verdict d (still open, never worked): The doubled inner palisade was removed 2026-11-15 (hand faces dropped), but the widened scope (2026-11-16: one systematic palisade gate for every hidden palisade way, with a census) is stated 'not done yet' in the record and no commit builds it (bb8efbe8e only widens the record). Owner: cities/settlements (palisade gates). Table: docs/tasks/triage-stale-1130.md.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1356 (Palisade ways out: every one stands as the culture's palisade gate with a wooden leaf), and this ticket waits for it.

## Acceptance
- 12855 south shows the palisade gate with a wooden leaf and a single palisade

Capture rooms: 12855

## Picture check 2026-12-27

Pictures of a4164a3b9c on the released bake (rented run 1227-011143). 12855 south: the gate has a wooden leaf, but a low fence still stands in front of the palisade, so it is still doubled. FIX.1356 is not finished there. 13228 north was not pictured.
