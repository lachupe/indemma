---
id: "MAPEDIT.83"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.83"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.83 — 8210 Bottom of a Waterfall: no mine entrance on the one-way way out; the fall a little higher

## Request

Request (the user, 2026-10-21, verbatim): "8210 Remove the instance "entrance", its a one way out. This may be a general rule btw. And make the waterfall slightly higher"
Rooms / stable keys: 8210 Bottom of a Waterfall (mume:7920746, SHALLOW); 8162 Icy Blackness (fp:fbd8a94148f3, in the mine), whose exit west to 8210 is a way out only (8210 has no exit east: "no hope of returning to the east"); 8224 A Small Depression (mume:8433269) down into 8132 A Crumbling Shaft (mume:13186082), the mine's real way in; 8211 Source of the River (mume:15610109), the fall's top, up/east of 8210. The space is cave:mume:11747211 (Sloping Corridor, the old dwarven mine, 32 rooms).
Expected result: (1) no cave mouth (Portal_cave of the mine) at 8210's east side; the mine shows only as its shaft under 8224. (2) The waterfall 8211 -> 8210 a little higher (its sheet followed the 4.2 drop, about 2.9 tall).

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: MAPEDIT.83 alone; branch mapedit/8210-waterfall-oneway, worktree /home/db/mume/mume3d-8210.
Map identity: ../adra.xml (MMapper ids above).
Authoring frame / displayed frame: world.
Edit / owned layer entries:
- Cause of (1): the hand anchor in data/overlays/spaces.json (8224 down -> 8132, 2026-10-05) was overridden by data/overlays/pandora.json, which loads after it (MapOverlay.DEFAULTS) and wrote the area's placement anchor 8210 east -> 8162 as the space's anchor. The running app had anchor 8210 / side east / display portal, and a Portal_cave model stood at 8210 (headless probe, tools/place_probe.gd --rooms=8210).
- data/world/pandora_areas.json, area sloping-corridor-11747211: `place.entered` = {"room": "mume:8433269", "exit": "d", "to": "mume:13186082"}, with the reason in `edges.all`. `place.anchor` stays (the rooms keep their places).
- tools/pandora_place.py: `place.entered` may also be a way said outright ({room, exit, to}), as `place.anchor` may.
- data/overlays/pandora.json regenerated for that area only (`--area=sloping-corridor-11747211`): one line, the space's anchor 7920746 east -> mume:8433269 down -> mume:13186082.
- (2) data/overlays/heights_hand.json HS.37: 8211 above 8210 by at least 6.0 (was 4.2), author the user, request MAPEDIT.83. The sheet height follows the drawn drop (src/runtime/world/waterfalls.gd), so this takes effect at the next world bake.
- tests/local_spaces_smoke.gd: the mine is entered down from 8224 into 8132 over the full shipped stack; the three rules' one-way anchors give way to a way in, Trail End's hand anchor stays.
Undo: revert the branch's commit (pandora_areas.json `entered`, pandora.json line, HS.37, the tool's dict branch, the smoke check).
Undo restores: pandora.json anchor {"room": "mume:7920746", "side": "east", "to": "fp:fbd8a94148f3"}; no HS.37.
Dependencies / unresolved choices: the general rule (below) waits for the user's answer; found.json's `bake.spaces["cave:mume:11747211"]` still records anchor 8210 / display portal (made under the old stack) until the designated writer's found refresh.

General rule count (asked, not applied): over the full shipped stack, 1306 spaces; main ways in across a side that do not lead in:
- true one-way way out (the anchor room has no exit that side; the inside room exits to it): 21857 Down a Waterfall -> 21936 (cave:mume:3385032), 116022 Naked Hillside -> 115837 (patch:mume:12717767), 16750 Bend in the Anduin -> 97966 (patch:mume:12467357), all rules'; and 123122 Trail End -> 8627 (cave:hand:trail-end-tunnel, hand).
- the anchor side's exit goes to another room, the inside room exits to the anchor (non-reciprocal): 7268 Dense Grove (enclosed:mume:8034761), 7492 High Moors (patch:mume:10085070, Rivendell), 98070 A Forest of Old Birches (patch:mume:14898877), 14098 Ruins near the Emergence of an Underground Stream (patch:mume:1003782), 113250 Presidential Palace of Peru (patch:113250), rules'; 8181 Narrow Canyon (patch:mume:12274872) and 8896 A Ridge in the Fields (patch:mume:6773474>113418, MAPEDIT.82's place), hand.
- not one-way: 4 anchors on an UNMAPPED exit (20817, 20712, 112397, 14455) and 1 hand anchor with no exit either way (116642 Stony Hill near Fornost -> 3986).
Ways up/down already draw nothing for a way out only (LocalSpaceRoot.way_leads_in()); side doors other than the anchor already need an exit into the space (SpaceEntries.list_entrances()).
Decision (the user, 2026-10-21): "Apply the rule to the 3 rule-made true one-way ways out (21857, 116022, 16750); leave the hand anchors and the non-reciprocal ones as they are."
Applied in tools/found_gd/layout/space_entries.gd resolve_entry(): a rules' anchor (no hand or Pandora `anchor`) across a side its room has no exit on at all is a way out only; the space is entered by its first way that does lead in (way_in_of(): across a side first, then up/down, lowest outside room id; ways in with no way back count). Result: cave:mume:3385032 21857 north -> 21856 down > 21935; patch:mume:12717767 116022 north -> 116618 south > 116244; patch:mume:12467357 16750 north -> 97582 east > 97961. Unchanged: the hand anchors 123122 and 116642, the non-reciprocal anchors (an exit on that side leading elsewhere), the mine. A survey after the change finds no rules' anchor across a side without an exit (2 hand ones remain).

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: (1) met headless: the mine's anchor is 8224 / down / 8132 over the full shipped stack (layout probe). (2) the statement is written; the fall is higher only after the next world bake.
Focused checks / batch quick gate: pandora_place.py --selftest passed, --area=sloping-corridor-11747211 --check 0; tools/quick_gate.sh local_spaces_smoke pandora_areas_smoke entrances_smoke: see the handoff.
Found refresh: pending (found.json `bake` still records the mine at 8210; designated writer).
Visual acceptance: not inspected.
Branch / SHA / dirty paths: mapedit/8210-waterfall-oneway; SHA in the handoff.
Status / next action / blockers: needs the coordinator's landing, a world rebake for HS.37, a found refresh; the general rule is applied to the 3 rules' anchors (found.json's stored placements for those 3 no longer hold their `was` and are searched live until the found refresh).

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

**2026-10-24 audit:** built ebf649603, 63393cbc3, a6b892801, HS.37; in release 1e89c97a6.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.
