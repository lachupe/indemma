---
id: "MAPEDIT.85"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.85"
owner: "unassigned"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit workers session", "Mapedits", "b640b521-18a6-4f2c-bab7-45aeef48daa3", "me-85-snow"]
landed: "9e24774376f2 2026-12-25"
landed_work: "5e014afbd948"
review: {"reviewer": "snow reviewer (fresh read-only agent)", "model": "Sonnet 5.6", "day": "2026-12-24", "sha": "4ef74ad257b3", "verdict": "land", "check": ["weather_smoke"], "remaining": "Landing. The follow-up commit d4b827ea0a (guard and dead word) was not re-read. Known: greyer patch on 8670's top; seam between blizzard and mountain snow.", "source": "<storage>/mapedit-batch/1223/reports/review-85.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "landed": "9e24774376f2 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.85 — Snow on the mountains: hard straight edges, covers too much

## Request

Request: Follow-up the user approved on 2026-10-21, after "Yes, bring snow back" (snow returned with bake ed9eac7a: the cover_land map, ground_cover.gdshaderinc). The snow now has hard straight edges and covers too much.
Rooms / stable keys: The mountains with snow cover; captures in ~/mume/storage/captures/snow-2026-10-21/ (before/after: foot-low, foot-play, pass-play; sheet.png).
Expected result: Snow only on the high tops (less area), with soft, wandering edges that blend into rock, never along a cell line.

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

**2026-10-24 audit:** covered by FEAT.86 (snow overshoot + snow edges line).

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.86.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FEAT.86 covers it; this place is in its note of 2026-12-21.

## The user's look 2026-12-24

The user, on the before/after pictures of 8670, 15161 and 8084 (winter; storage mapedit-batch/1223/pictures/me-85/compare-85.png), asked 'May the snow fix land as shown?': "Yes, land the snow". Left for later: a greyer rounded patch of room snow on the whiter mountain snow on 8670's top, there before too.

## Independent review 2026-12-24 · 4ef74ad257b3 · snow reviewer (fresh read-only agent)

- reviewer: snow reviewer (fresh read-only agent)
- model: Sonnet 5.6
- day: 2026-12-24
- sha: 4ef74ad257b3
- verdict: land
- check: weather_smoke
- remaining: Landing. The follow-up commit d4b827ea0a (guard and dead word) was not re-read. Known: greyer patch on 8670's top; seam between blizzard and mountain snow.
- source: <storage>/mapedit-batch/1223/reports/review-85.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Bake 2026-12-24

Bake: goes into the next bake with BAKE.186, which redoes step 8f anyway; branch stays at cd4fadc68f, not landed alone.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
