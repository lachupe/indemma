---
id: "MAPEDIT.1538"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Each of the three Moria ways shows an open doorway from both sides, with no wall or floor edge standing in it"}
topic_plan: "self"
fast_check: "tests/test_specs_apply.py"
deep_check: "capture of 37927, 37926, 37905, 37906, 37201, 37255 after a bake"
implementers: ["0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe", "Open mapedit tickets"]
landed: "dee9649239c9 2026-12-27"
landed_work: "35d577867b4f"
review: {"reviewer": "independent review agent, second pass", "model": "opus", "day": "2026-12-27", "sha": "95b023287f", "verdict": "land", "check": ["face_opening_smoke"], "remaining": "picture: 37927 north, 37926 south, 37920-37922, 37905 north arch", "source": "<storage>/topics/mapedits-1226/review-1538-1557-second.md", "topic": {}, "recorded_by": "0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe", "landed": "dee9649239c9 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1538 — Three Moria ways whose passage is blocked by the corridor lying between their doorways: 37926/37927, 37905/37906, 37201/37255

## Request

Request: <the user's words or a faithful short description>
Rooms / stable keys: <IDs and names; relevant adjacent rooms>
Expected result: <what should change in geometry/presentation>

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- Each of the three ways shows an open doorway from both sides, with no wall or floor edge of another room in it.
- The Chamber of Mazarbul keeps its normal size (MAPEDIT.1468) and stands beside the Avenue of Balin.

## Validation

Capture rooms: 37927, 37926, 37906, 37905, 37201, 37255
Use the reported camera for its room when available. Specify the relevant side and a view of the entire room.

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

## Cause and proposal

Split from FIX.1669 (37927 north, upper half of the doorway blocked). The two doorways stand apart and a corridor without an exit to either lies between; its floor is 0.3 to 3.4 above a doorway's floor, so its wall stands in the opening. 37927/37926: corridor 37921, placed half deep by FIX.834 in data/overlays/layout_hand.json. All six doorway sides in Moria. Proposal (Bugfixing, not the user): change heights or place by hand so 3.4 is clear, or put the rooms next door. A general passage drawer (299 ways with doorways apart) would not cure these three. Read from data, not from a new picture. Notes: storage/topics/bugfixing-1224b/1669-findings.md.

## Second apply 2026-12-27

The first spec (529bada8b8) applied clean. The one with the longer stairway 37905 (638b496344) was refused: separated 37904 37905 west. Cause: tools/hand_exits_meet.py knows only sizes of the hand layer and took 37904 for a full cell. The spec now states 37904's present place and size; offline check: nothing separated. Applying again.

## Applied 2026-12-27

The whole spec applied clean on the rented machine (run mapedit-1538-1557-1226-1227-021614-3755265): exits that do not meet 15 before, 13 after, none new. Mazarbul keeps the normal size of MAPEDIT.1468. In review. Whether the openings are clear is shown only by pictures after a bake.

## Review 2026-12-27

Fix first (<storage>/topics/mapedits-1226/review-1538-1557.md, on dee9649239): the raised corridor's own side would stand in 37927 north / 37926 south. Cure: both rooms reach up to the corridor (1 x 1.5), as 37905 does. The two other ways compute open. Suspected, for the picture: the road edge may cut the top 0.3 m of 37905's door; stairs 37198/37193 at both ends, not lined up.

## Applied and merged 2026-12-27

The final layout (66d3b085a6) applied with exit 0 and is on mapedit/1538-1557-1226 @ 95b023287f, merged with main after nb2. None of the hand layer's separated exits is one of these rooms. 37927 and 37926 left lost_places_known.json (fresh hand places); hand_edits_hold_smoke still to prove it. Second review and landing gate running.

## Independent review 2026-12-27 · 95b023287f · independent review agent, second pass

- reviewer: independent review agent, second pass
- model: opus
- day: 2026-12-27
- sha: 95b023287f
- verdict: land
- check: face_opening_smoke
- remaining: picture: 37927 north, 37926 south, 37920-37922, 37905 north arch
- source: <storage>/topics/mapedits-1226/review-1538-1557-second.md
- recorded_by: 0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe

## hand_edits_hold_smoke 2026-12-27

Red @ 35d577867b before the bake: it reads the baked base_moved rows, which still hold the old 'was' of 37904, 37905, 37926, 37927. The branch's 'was' equals the present base for all four, so the next bake writes none. Must be run after the package's bake.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
