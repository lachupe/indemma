---
id: "MAPEDIT.58"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.58"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.58 — Layout batch F: 16346 into 16255's cell, the Small Hut 7730 a miniature, Hidden Valley 8348 and the Hut door, Zaugurz's mouth at 8604, Farm Courtyard 110450

## Request

Request: the user, 2026-10-17 (layout batch L15, L16, L17): 16346 into the south half of 16255's cell (round 4 item 5); MAPEDIT.32 Small Hut 7730 a miniature (the user, 2026-10-15: "I'd still squeeze this room in and make it a miniature. It just takes too much space on the map for what it is."); MAPEDIT.45 round 5 leftovers: item 1 Hidden Valley 8348 "its own instance, with the door to the south", item 2 the Hut's door west of End of the Path 8344, item 13 Zaugurz's mouth at High Ledge 8604 ("There has to be some icon. Cave, big cave etc"); Farm Courtyard 110450 (SPEC.md decisions 2: a squeeze, miniature or instance next to its western room)
Rooms / stable keys: 16255 mume:8444678, 16346 mume:10551016, cave 16256 fp:81a31e0fbde6; 7730 mume:10073935, 7623 mume:609340, 7731; 8348 mume:14973122, 8301 mume:543206; the Hut enclosed:mume:11187317 (8344); 8604 mume:7646661, 17927 mume:9617562, cave:mume:4037107; 110450 mume:12147919, 110445 Orchard mume:11096905, 110451 mume:7736317
Expected result: 16255 north half and 16346 south half of cell (383,-155), the cave portal on 16346's east side; the Small Hut a hut-sized miniature (10 x 8 units) in the north edge of 7623; Hidden Valley an instance (door north of 8301); the Hut a portal (was hidden); the Zaugurz Outpost anchored on 8604's east side (footprint the cell east); 110445 and 110450 halves of cell (67,-84)

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: the layout batch (MAPEDIT.53-58), worktree height-step4, one found refresh, one bake, one gate (step4.md)
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: data/overlays/spaces.json (positions of 16255, 16346, 110445, 110450; new spaces house:hand:small-hut-7730 and path:hand:hidden-valley; enclosed:mume:11187317 display portal; cave:mume:4037107 anchor and footprint; out: the bruinen-shift line of 7730 and the editor line of 8348); tools/place_by_hand.py check no longer probes rooms named by overlay key; spec tools/place_by_hand/layout_batch.json
Undo: drop the lines tagged (tools/place_by_hand.py, layout-batch) for these rooms and spaces; the two removed lines are in git history; the old Zaugurz and Hut entries are in git history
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
Status / next action / blockers: written on height/step4 (layout batch); the bake and the user's eye pending

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

## Handoff (map-edit batch, 2026-10-23)

Updated: 2026-10-23 (CEST), branch mapedit/batch-1023 (worktree mume3d-mapedit-1023; batch MAPEDIT.32, 49, 50, 51, 53, 58, 60, 65, 78)
What changed: Nothing new written: on main (tools/place_by_hand/layout_batch.json): 16255 and 16346 halves of (383,-155) with 16256's cave Portal beside 16346; Hidden Valley 8348 an instance north of 8301 (space:hidden-valley-2); the Hut an instance west of 8344 (space:inside-the-hut); the Zaugurz Outpost east of 8604 (space:the-zaugurz-outpost); 110445 and 110450 halves of (67,-84). The Small Hut 7730: see MAPEDIT.32 (done once there; the user undid the miniature, it is a whole cell north of 7623).
Checks: check: 16346-16256, 8301-8348, 8344-17788, 8604-17927 "do not meet": ways through instance Portals, as wanted; 110445/110450 meet; 7730 up to 7731 a climb side by side.
Proof (desktop, base origin/main 21552769d, layers identical to the branch): space_dump --all --against 10 differences, all MAPEDIT.78's (space:inside-the-gate and space:watchtower gone with their Portals; 7574, 7576, 7578, 115998, 116009, 115999 moved); room_fingerprint --around (44 rooms of the nine places) 9 of 3455 differ, all MAPEDIT.78's (the six rooms and 7570, 7572, 7573 beside them).
Found refresh: not needed
Visual acceptance: not inspected; the user should look at the five places above.
Next action: the user's look in the game.

**2026-10-24 audit:** includes MAPEDIT.32 (Small Hut 7730); close together.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
