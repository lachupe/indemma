---
id: "MAPEDIT.840"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The elven boathouse stands smaller, in the middle of the eastern side of 21446"}
topic_plan: "self"
fast_check: "tests of its branch"
deep_check: "bake verification of the landing package"
landed: "9b32ae4627dc 2026-12-24"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit workers session", "Mapedits"]
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["test_building_fronts.py"], "remaining": "the user's look", "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "9b32ae4627dc 2026-12-24", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
asked_user: "2026-12-24 9b32ae4627dc 6c58333de65bfa77 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.840 — 21446 east: the miniature has no walls, make it an instance; its place is right

## Request

Request: the user, 2026-11-15: "21446 is broken as a miniature, at least it has no walls. May be make it an instance. Its placed properly"
Rooms / stable keys: 21446 (a water room) and the place east of it (tools/entrance_report.py: door 21446:east, nothing to stand in).
Expected result: The place east of 21446 is drawn as an instance with a proper entrance where it stands now (or its miniature gets its walls); its place is kept.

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

## Batch 834 (map-edit coordinator, 2026-11-16/17)

Edit: tools/place_by_hand/hand_20261116_hythe.json: space:hythe-on-the-celebrant drawn as an instance (display instance); its place is kept. Undo: drop the spec's line.
Visual acceptance: not inspected. No preview bake (the user, 2026-11-17 02:40: no preview bakes, "I will test later"); the picture check comes after the landing. Branch mapedit/batch-834.

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> similar as tharbad instance - the entrance is missing. a small hut may be placed here

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already held: after the acceptance of 2026-11-17 the icons batch (f02e56ff7) gave the hythe its entrance, the white elven boathouse Hythe_Boathouse_Elven at 21446 east, and 28298faf2 (2026-11-17 late) moved the model from the front portal (where nothing drew it) to the space's `model`, so it is drawn (spec hand_20261116_hythe.json, no drift). Nothing more to write. Undo: as those commits. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> It is placed, but should be more central in the room. like eastern side, but more center of the eastern side

Capture rooms: 21446

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: both pictures look from high above at a stream and the player stands in water; no miniature or instance with walls can be made out on 21446's east side, so its walls and its more central place cannot be judged.

Look at: room 21446, east side: is the building an instance with walls, set at the middle of the eastern side

Pictures:

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1368 (A house over the water stands on its side line and over the lawn behind, not inside its water room), and this ticket waits for it.

## Acceptance
- The elven boathouse stands smaller, in the middle of the eastern side of 21446

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: test_building_fronts.py
- remaining: the user's look
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
