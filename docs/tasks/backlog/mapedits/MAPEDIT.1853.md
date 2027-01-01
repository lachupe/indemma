---
id: "MAPEDIT.1853"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "High Worker"
verification: {"visual": "From the west arcade the half cogwheel in its sluice, the broken forge, the bellows and two broken anvils are seen; all ways and the stair stay clear"}
topic_plan: "self"
fast_check: "model bounds and contact checks, hand row checks"
deep_check: "pictures from the west, the top of the stair and the north approach after the bake"
implementers: ["4b239d31-938c-5f4c-97ec-74f75b0fed03", "High Worker"]
stage: "in-progress"
branch: "mapedit/1853-shattered-forge-0101"
worktree: "mume3d-1853-forge"
assignment: {"session": "4b239d31-938c-5f4c-97ec-74f75b0fed03", "name": "High Worker", "machine": "archalpha", "worktree": "mume3d-1853-forge", "branch": "mapedit/1853-shattered-forge-0101", "started": "2027-01-01T08:22:42Z"}
---

# MAPEDIT.1853 — Shattered Forge 119144: broken cogwheel in its sluice, ruined forge, intact bellows, broken anvils

## Request

Request: the user: “Start with BM and the most substantial dwarven places outside BM. Review their work against the design books.” The House kit architect gave this room to High Worker from design book D52. Its words name half of a massive broken cogwheel in a long, narrow sluice, a shattered forge along the east wall, surprisingly intact bellows and broken anvils; today only rubble is placed for the forge.
Rooms / stable keys: 119144 Shattered Forge (mume:569466); beside it 119145 north, 119146 west, 119143 up
Expected result: one ruined group of sluice, lower half cogwheel, collapsed forge, bellows and two anvil fragments in the north-east and east of the room

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- From the west arcade the half cogwheel stands teeth down in its sluice, which runs under the north rubble; the collapsed forge, the intact bellows and two broken anvils are seen along the east wall.
- All three ways and the stair keep their width, with at least 2 m clear round the group; nothing stands within 1 m of the stair opening.
- Nothing floats. No live fire, whole wheel, working anvil or second rubble pile. Roof, arcade, side piers and room size are unchanged.

## Validation

Capture rooms: 119144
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

## Note 2027-01-01

Capture rooms: 119144

## Note 2027-01-01

Architect, 1 Jan 2027: D52 model review passes at f2858ab236. Rows after the shared bake lands: hand heap north to [3, 6.85]; suppress generated rubble in 119144 only alongside intact smithy/anvil; the closed strip behind the north rubble stays (buried sluice); keep the 4 m lane; check actual north bounds (0.12 spare); no single prop shift may split wheel/bed or nozzle/collar. Still needed: import files, stand-ins, in-game views after landing.
