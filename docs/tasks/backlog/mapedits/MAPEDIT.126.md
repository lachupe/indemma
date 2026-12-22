---
id: "MAPEDIT.126"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.126"
owner: "unassigned"
closed: "2026-11-15"
---

# MAPEDIT.126 — Caradhras the Redhorn: one red mountain north of the Redhorn Pass, not a red region; its peak on the map

## Request

Request: the user, 2026-10-26, on the trial's picture page (15268 after): "I guess Redhorn is actually just one mountain, which is
indeed red. Are we overusing red here? For example Moria mountain is already not red. Followup on this - DO we even have Redhorn?
Caradhras or something. Where is the mountain on our map? I assume it got to be the one we have the trail around, so on the north
side of the redhorn pass. I assume we got to fix the terrain and height map or may be our trail destroyed the mountain?"
Rooms / stable keys: the Redhorn Pass area (181 rooms); Caradhras' flanks 15235-15238, 15241, 15277, 16480, 119153, 119159-119160;
its halls 15297-15333, 119804; the pass about y -150..-152.
Expected result: Caradhras one high red massif north and north-east of the pass; red rock only where the words say so.

Findings (coordinator, 2026-10-26):
- Colour today: `data/overlays/regions.json` "the Redhorn Pass" gives the whole area the rock `6a5651` (dull red-brown, FEAT.91
  package 14); Moria and the Misty Mountains keep their own. The words: red in 7 of 181 rooms, but the western foothills name it
  (14983 "the reddish hue of the rocks", 15024 "predominantly the colour of r..."), and the halls are "hewn into the red rock of
  Caradhras" (15297, 15298, 15302).
- No room is Caradhras' summit and no landmark or hand height draws it. The words place it north and north-east of the pass: the
  trail "winding up along the steep side of Caradhras" (15235 at 375,-143), "the very backbone of Caradhras" (16480 at 385,-146),
  "the slope of the Caradhras" (119153 at 382,-140), "Northwards you can see the peak" (15277 at 384,-149), "culminating with the
  Redhorn at the summit" to the east (15241 at 373,-147); its halls inside at 375-379,-145..-148. So the mountain stands over
  roughly x 374-386, y -138..-148, around the trail rooms and the halls.
- To do: (1) Caradhras as one high massif over that footprint (the tallest around, snow above), its halls inside, the trails on
  its flanks: a height statement or landmark and a bake; check whether the pass's trails and ledges cut it down. (2) Red only on
  the massif and the foothills whose words name red rock; the rest of the pass the Misty Mountains' grey: a rock colour by
  footprint or rooms, not the whole area.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: <before → after; reason/evidence>
Undo: <script/diff/journal and this ticket's touched entries>
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: <IDs or none>

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: <expected result met, outstanding issue or not checked>
Focused checks / batch quick gate: <shared report link; relevant verdicts>
Found refresh: <not needed, pending or completed; designated writer/shared evidence>
Visual acceptance: <not inspected, requested off-screen or user accepted; named view>
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: <per-ticket result>

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
