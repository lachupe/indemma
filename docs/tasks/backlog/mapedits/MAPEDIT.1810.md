---
id: "MAPEDIT.1810"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {}
topic_plan: "self"
fast_check: "probe of the frame's side pieces"
deep_check: "view of the three portals after a bake"
track: "Bugfixing"
---

# MAPEDIT.1810 — Grey Havens: rough stone beside the way on the ship and boat decks and at the Elven Village entrance

## Request

Request: "Please go on and fix the remaining crude stonework. Check both towns for the same issues." (the user, 2026-12-29/30, to the Grey Havens session)
Rooms / stable keys: 1708 east (White Ship), 1725 north (fishing boat), 1616 west with 1699 (Elven Village entrance)
Expected result: no crenellated or dry stone on the two decks and no rough walls beside the village entrance; the ship's rail and the white Havens wall there

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- Seen from the decks 1708 and 1725, no stone wall stands on board; what closes a side is the ship's own.
- From 1616 and from 1699 the Elven Village entrance has no small rough walls beside it.
- All three ways still draw their portal and can be walked both ways, and the piers 1707 and 1724 stay as MAPEDIT.1809 leaves them.

## Validation

Capture rooms: 1708, 1725, 1616, 1699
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

## Note 2026-12-30

Left out of MAPEDIT.1809 on purpose: 1708 east (White Ship) and 1725 north (fishing boat) draw dry stone or crenellated stone on deck, 1616 west to 1699 (Elven Village entrance) small rough walls. Their portal looks are "portal" and "window": almost no side of that kind ships without an entrance row, so opening them needs a check in the game first. The pier and quay sides (look "model") follow 1647 north, which ships that way.
