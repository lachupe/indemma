---
id: "FEAT.760"
kind: "feature"
status: "parked"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Each named bridge shows its side ways joined"}
topic_plan: "self"
fast_check: "bridge_deck_crowd_smoke, bridge_arch_smoke"
deep_check: "landing gate"
track: "House kit track"
---

# FEAT.760 — Bridges with a side way look like 5110's: Moria, and three on the land

## Goal and scope

The user, 2026-12-24, on the pictures of 5110's new side ramp (FIX.1325): "This new ramp is perfect. Land. We need the same in some
other places, i think. Moria? Is this the moria one? Also, send a picture to house kit session, as example"; and: "If it is easy -
place the ramp already in the places mentioned. If not, let house kit do it properly later".

The ramp of FIX.1325 is carved from the arched stone model (br1219_stone_arch). The bridges below use other decks, so it does not
come to them by itself. For House kit. Seen in pictures at FIX.1325's tip (`/home/aza/mume/storage/rented/results/fix-1325-ramp-of-the-bridge-1224-1224-115827-892938/pics`):

| Room | Now |
|---|---|
| 37417 Mines of Khulakal | parapets run across the mouths of the north and south arms |
| 37565 Mahal's Wells | the causeway is buried in a cave shell; only a corner of the deck shows |
| 34325 Durin's Way | flat crossing, open on all four sides; plain |
| 37442 Khoin's Traverse | flat, open to the north door; plain |
| 37894, 37896 Durin's Chimney | flat, open to the side; plain; no proud stone arches as in the words |
| 104258, 104262 Roin's Scar | flat platform with an arm; the words tell of a road that turns a corner |
| 21792 near Lorien | the west arm is a grey slab beside the old stone bridge, not joined to it |
| 257 before the Grey Havens | raft of round logs, the west arm of logs laid crosswise with a gap |

## Acceptance

- 37417 and 37565: the ways of the room are open and the walkway shows.
- 21792 and 257: the arm belongs to the bridge, in its material, joined without a gap.
- Moria's stone bridges with side ways have the joined stone look of 5110 where their words tell of bridges.
- The user sees pictures of each.

## Validation

Capture rooms: 37417, 37565, 34325, 37442, 37894, 37896, 104258, 104262, 21792, 257

## Decisions and evidence

Example pictures: `storage/topics/bugfixing-1223/for-house-kit/`. How it is made: `deck_job.gd`, `mesh_carve.gd`, `bridge_half.gd`.
All bridges with a dry side way: `python3 storage/topics/bugfixing-1223/bridges.py`.

## Note 2026-12-24

The user, 2026-12-24: all Moria tickets belong to the House kit session.

## Parked 2026-12-24

Parked. Stage 4, one package with FEAT.671. Seen: 37417 has parapets across both side arms; at 37565 rock covers the causeway. MAPEDIT.1236 (causeway 118667, user said land) and FIX.1631 (paving under indoor bridges) come first. 21792 and 257 are not Moria: separate them. Head ticket: FEAT.451 (hand-over for a fresh agent; plan and readings in the knowledge repo, readings/moria-hall-or-cavern-2026-12-24/plan/).
