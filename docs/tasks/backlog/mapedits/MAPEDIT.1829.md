---
id: "MAPEDIT.1829"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {}
---

# MAPEDIT.1829 — Fornost from outside: hill, tower and town rebalanced into one picture

## Request

Request: <the user's words or a faithful short description>
Rooms / stable keys: <IDs and names; relevant adjacent rooms>
Expected result: <what should change in geometry/presentation>

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- <The requested change and how to see it, including nearby geometry that must remain correct.>

## Validation

Capture rooms: <room numbers for manual entries>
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

## Request 2026-12-30

The user: "Fornost looks like childs toy. And the trees and huge tower to the west do not make it any better. I am not sure how to fix it." On the proposal of 20 to 25 larger town houses that no longer match the real ones one to one, the ruins at about half, the tower kept at about 5, no trees between town and castle, stone surface: "In theory we just need to rebalance the hill, the tower and the city size. May be shift the hill a bit to the west, to make it count. Well, try th etrial". Follows MAPEDIT.1726. A trial first, no bake: brief and notes in storage/topics/fornost-balance-1230, branch feat/fornost-balance-1230. The user looks at the pictures before anything goes to a planned bake.

## Feedback 2026-12-31

The user, on the round 4 trial pictures: "The city could take more space to the east. Possibly also scale the city room, Looks for the ratio of houses, gate towers and the old tower and the hill. Then scale the hill, scale the city room. Place them both. Looks much better already, keep going". Read as: the city plot (the miniature and its ground) grows, mainly east; no room changes its cell. Next trial round runs; the exact shape is not approved yet. A bake version builds on feat/733-open-valley-1230 (laid ground, the ownership of a laid miniature cell).

## Go-ahead 2026-12-31

Asked, with the round 6 pictures and their sizes, "Are these sizes right, so I can start preparing this Fornost for a planned bake?", the user answered "Go on". Sizes as in storage/topics/fornost-balance-1230/round6 and NOTES.md. The bake version is prepared on feat/fornost-balance-1230, on top of feat/733-open-valley-1230.
