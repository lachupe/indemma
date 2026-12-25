---
id: "MAPEDIT.325"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 86a967021921aece the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
track: "House kit track"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.325 — East Gate of Moria: 16435 behind the gate sits higher on the mountain's slope; the gate model at 80%

## Request

Request: The user, 2026-11-04: "The east gate of moria sits OK. The room behind it (16435) got to sit higher and have slope of the mountain structure. It constantly gets dropped down. Actually, may be the gate itself could be scaled down a bit. Keep the stair, keep the ground, but scale the gate down to 80% of current."
Rooms / stable keys: gate:hand:great-gates / space:the-east-gate-of-moria: 16350 (held, -0.29), 16435 On the Slopes of a Rising Ridge (behind and above), 17903; see MAPEDIT.13, MAPEDIT.30.
Expected result: 16435 stands high on the mountain's slope above the gate (MAPEDIT.13 asked at least 17.5 over the road) and stays there across bakes; the gate model at 80% of today's size, the stair and ground unchanged. Find why 16435 keeps dropping (a rule, not a pin).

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

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e4-redhorn, branch mapedit/1107-e4-redhorn): partly. 16435 gets height statements HS.451 + HS.660 (see MAPEDIT.451): at least 15 over the Threshold of Moria 16350 (about 78.9 after round 3: 17 over), above the gate model's top as drawn now (about 77), so it stays high on the mountain. Left: the gate at 80% of its size: the size is a field of the 1083-room hand entry space:moria's portal (sized 11 -> 8.8, sink 0.71 -> 0.57, sized_front 0.58 -> 0.725), and no portal-only scale field exists (a spec restates a whole space, keeping only its rooms/name fields; a --force restatement of space:moria is fragile). Track: a portal-only model scale field (feature, code). Undo: drop HS.660 and bake again. Visual acceptance: pending.
Follow-up 2026-11-08: the gate at 80% needs a portal-only model scale field, filed as FEAT.209. HS.660 is now 17 over the Threshold of Moria 16350 (about 78.9, the user's ~79), above the unscaled gate's top (about 77); HS.661 is kept only as a margin for HS.56.

Reopened 2026-11-08 (map-edit coordinator, from the main coordinator's pkg12 release verify): HS.451, HS.660 and HS.661 were held back (branch mapedit/pkg-1108-1-held, b2015d0d8). The verify measured HS.56 97472 over 16350 at 7.74 (wants 7.80), HS.660 16435 over 16350 at 10.99 (wants 17.00), and HS.661 missed too. The height solve does not lift 16435 far enough above the Threshold, and the meadow 97472 stays short of HS.56 even with HS.451 dropped. A later batch must find why the solve gives these up (the soft order fact hand:redhorn-16292-16435 in data/world/terrain_facts_hand.json; neighbours pinning 16435) before writing new statements. The landing package's bake is the only check.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): HS.689 in data/overlays/heights_hand.json: 16435 `at` 79 (the user's ~79, over the gate's top about 77). Why it kept dropping: the solve gives up the soft order fact hand:redhorn-16292-16435 and the relative HS.451/HS.660 (held back 2026-11-08); an `at` floor is set after the solve, so nothing else moves (HS.56's meadow untouched). Neighbours then: 16434 74.0, 16265 74.5, 16436 71.1. Not proved by a trial (bake input only); check heights.json hand_floors HS.689 and `unmet` at the bake. Left: the gate at 80% needs FEAT.209 (portal-only model scale, code). Undo: drop HS.689 and bake again. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Its ok, model is ok. room behind is also nice and high, could be even lower now. Now the gate does not touch the wall behind it. Move it a bit deeper into the mountain west

## fix/ground-bumps 2026-11-22 (A9 ground bumps worker)

Not done here (fix/ground-bumps): the 11-20 acceptance asks to move the East Gate model deeper west into the mountain (and allows 16435 lower), a portal/model placement of space:the-east-gate-of-moria, not a ground bump; for the doors/gates worker.

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Note 2026-12-24

The user, 2026-12-24: all Moria tickets belong to the House kit session.

## Parked 2026-12-24

Parked (status unchanged: waiting on the user's look). 16435 stands at 79 as asked, 18.6 over the Threshold 16350 (measured). Look at the gate against the rock behind it. FEAT.209 is needed only if the user still wants 80 percent. Head ticket: FEAT.451 (hand-over for a fresh agent; plan and readings in the knowledge repo, readings/moria-hall-or-cavern-2026-12-24/plan/).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
