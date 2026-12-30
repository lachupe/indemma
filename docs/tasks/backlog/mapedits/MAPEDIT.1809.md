---
id: "MAPEDIT.1809"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Bugfixing"
verification: {"visual": "Not looked at yet: street views after the bake"}
topic_plan: "self"
fast_check: "tests/test_town_returns.py"
deep_check: "street views after the bake"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "handed-over"
branch: "mapedit/1810-decks-and-village-1230@a964e8441a"
worktree: "mume3d-bf-2300"
stage_note: "built on fix/havens-rest-walls-1230 @ fb5cb5e606, lands with MAPEDIT.1810"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2300", "branch": "mapedit/1810-decks-and-village-1230@a964e8441a", "started": "2026-12-30T23:24:56Z"}
---

# MAPEDIT.1809 — Grey Havens: crude town stone and a timber fence between the white walls

## Request

Request: "Please go on and fix the remaining crude stonework. Check both towns for the same issues." (the user, 2026-12-29/30, to the Grey Havens session)
Rooms / stable keys: 16 closed remainders of street sides in space:the-grey-havens (keys `rest:...`) and the pier ends 1707 west and 1724 south where the ships lie
Expected result: no crenellated town stone, dry stone or timber fence between the white walls of Harlond and Forlond

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- 14 of the 16 remainders wear the plain white Havens wall; two of them (1758 east by 104478, 1644 north by 1650 south) are a 1.6 m parapet.
- Two remainders stay open to the water, as the edge table states: Pelargir Quay 1650 north, and between Fish Quay 1660 and Herb Quay 1662.
- Nothing stands across the pier ends 1707 west and 1724 south, and both ships can still be boarded.
- Every other side of the town keeps the pieces it had, and no other town changes.
- Not in this ticket: MAPEDIT.1810 (ship decks 1708 east and 1725 north, the Elven Village entrance 1616 west with 1699).

## Validation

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

## Verification

Capture rooms: 1642, 1669, 1685, 1758, 1707

## Note 2026-12-31

Already built: fix/havens-rest-walls-1230 @ fb5cb5e606, merged in mapedit/1810-decks-and-village-1230 @ a964e8441a; lands with that branch. Not rebuilt. Table: <storage>/topics/bugfixing-1230/w6-havens.md
