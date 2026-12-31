---
id: "MAPEDIT.1808"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedit and map fixes"
verification: {"visual": "From the western approach the masonry courses and mouldings meet above the arch, with the stairs and courtyard clear."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "tests/test_side_kits.py"
deep_check: "pictures of 8036, 8037 and 8050 on the baked main"
landed: "972d1fba14e7 2026-12-30"
review: {"reviewer": "afe52700777f56509", "model": "opus", "day": "2026-12-30", "sha": "8f415ab952de", "verdict": "land", "check": ["test_hillside.py"], "source": "<storage>/topics/mapfix-1230/review-1808.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes", "Mapedit and small map fixes", "mume-7c"]
stage: "handed-over"
branch: "mapedit/lorien-whole-1231@e4ae573414b2919e164ff1e40162a0e14f0d1617"
worktree: "mume3d-me-rvfront"
stage_note: "ready for coordinator; one joined bake branch"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "Mapedit and map fixes", "machine": "archalpha", "worktree": "mume3d-me-rvfront", "branch": "mapedit/lorien-whole-1231@e4ae573414b2919e164ff1e40162a0e14f0d1617", "started": "2026-12-31T03:34:46Z"}
---

# MAPEDIT.1808 — Rivendell, match the front stone panels over the entrance arch

## Request

The user wrote on 30 December 2026

> The frontal stone panels do not quite match
>
> Send work to the high worker on arch

From 8036 looking east at the entrance in 8037, the large left panel hangs below the smaller courses over the painted arch. Inspect the returns on both sides and the gallery above (8050). Confirm the mesh owner before editing.

## Acceptance

- Match the scale and finish of the stone courses and give the frieze a clean termination where the depth changes.
- Preserve the painted arch, supports, parapet, stair landings and clear view into the courtyard. Keep all exits and elevations.
- Check the cause and bake impact before a fix. Keep this work out of any running package.

## Validation

Capture rooms: 8036, 8037, 8050
Compare room 8036 at eye height facing east, pitch 0.11, clear weather at 12.5, against the reported view. Check oblique views from both sides for overlap, exposed ends and flicker. Verify 8037 and 8050 stair clearances and an unaffected assembly that shares the material.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Fact and owner: <the hand row this edit writes and the tool that owns it, e.g. room.hand_position: tools/place_by_hand.py>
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

## Verification 2026-12-30: failed

The landing 1f7e3df2f877 names it in a `Fixes:` trailer, but its rooms (8036) printed the same before and after the package (tools/room_changes.py show MAPEDIT.1808): an unchanged room cannot pass, so it is open again.

## Mend 2026-12-30

Branch mapedit/1808-front-panels-1230 @ 11c883e813b4ebce6f623b62a0d9f8cfe8644fc5. 8058's west wall above gallery 8050 was still stepped (bays set back 1 unit, north bay hanging 4.79) after 972d1fba14; cause: on_slope() in side_frames.py read the slope two storeys down. Wakes the side pieces step (bake.needs: data/world, 7 s, side_frames.py). Outputs that change: 10 Rivendell side keys (8058, 8050/105212, 8053/18147, 103727, 105227); all other frames equal in the in-memory lay of the two hillside towns. Not seen in a picture yet.

## Review answered

Pushed 8f415ab952 on mapedit/1808-front-panels-1230. The level ground beside a house now stops where a lane of its storey begins: lane 105227 has 32 pieces again, the floating bay is gone, 8058 stays level. Rule 5.16 and two tests added. Needs a bake (bake.needs: side_frames.py). No picture seen.

## Independent review 2026-12-30 · 8f415ab952de · afe52700777f56509

- reviewer: afe52700777f56509
- model: opus
- day: 2026-12-30
- sha: 8f415ab952de
- verdict: land
- check: test_hillside.py
- source: <storage>/topics/mapfix-1230/review-1808.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
