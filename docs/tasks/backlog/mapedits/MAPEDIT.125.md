---
id: "MAPEDIT.125"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.125"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.125 — Grey Havens entrance: the instance 1n of it too big, looks like the city icon

## Request

The user, 2026-10-26 (relayed by the coordinator; numbered 125, since 124 is the parallel storeys session's):
"Grey havens entrance has an instance right 1n of it. This instance got too big. It should be lower, and smaller, like squeezed in the room near grey havens. Right now it looks like the city icon itself."

Map identity: adra-2026-09-20-9c10a6c6.xml. The Grey Havens' entrance: its town icon at (61,-76), entered from
Harlond East Gate 1122 west. One north of it: The Gulf of Lhun (104383, cell 61,-75) and the watery cave's way in
(space:a-watery-cave, entered from 104383 south).

## Result and handoff (2026-10-26, branch claude/instance-size-aa4152, with MAPEDIT.123)

What it was: FIX.70 (harlond, 2026-10-04) squeezed the gulf room into the north half of its cell and stated the cave's
front footprint as the whole south half (at 61,-75.25, size 1 x 0.5), so the mouth was a rock heap a cell wide,
as wide as the town icon beside it, standing on its cells' land. A hand entry, not a rule.

Edit / owned layer entries (`data/overlays/layout_hand.json`, spec `tools/place_by_hand/harlond.json`):
- space:a-watery-cave, portal "fp:308505134b3f south": at [61.0, -75.375], size [0.375, 0.25]: a mouth 6 across by
  4 deep inside 104383 against its south side, facing into the room, on the room's ground (lower), drawn smaller
  than the least mouth (PortalIcon: under 6.4 units across the whole mouth scales down). Still a cave mouth in rock.
- The Gulf of Lhun (104383, fp:308505134b3f): its FIX.70 position (61,-74.75) and size (1 x 0.5) dropped, so it has
  its whole cell back.
Undo: portal back to at [61.0, -75.25], size [1.0, 0.5], and put back 104383's position {"at": [61, -74.75, 0.0]} and
size {"cells": [1.0, 0.5]} (FIX.70's lines; the harlond spec's room entry in git history).
Focused checks / batch quick gate: `tests/hand_edits_hold_smoke.gd` (a hand front footprint stands where and as big
as stated); `tools/quick_gate.sh --map=... hand_edits_hold_smoke` PASSED on arch.
Found / bake: the old footprint stood on its cells' land; a bake refreshes found.json's bake.spaces line and the
room's ground. Not needed to see the smaller mouth.
Visual acceptance: off-screen captures on arch, `~/mume/storage/tmp/instance-size/{before,after}/gh-near.png,
gh-wide.png`; the user's look pending (the mouth now stands against the town icon's north edge).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
