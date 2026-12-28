---
id: "FIX.383"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Bake", "d869c508-761f-535d-9205-e0d6efccbc04", "fixer FIX.383"]
landed: "4a317362f8c0 2026-12-25"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.383 — Tests: rewrite the remaining map-pinning tests as rules (room_mobs, redhorn_pass, notables, stairs/height_invariants pins, place_reading list, ways_ends)
## Goal and scope

Rewrite each remaining test that pins today's map (a fixed room, a named mob, an exact count, a hand-kept list) as a rule any correct map satisfies, or delete it. Named by the audit as self-breaking: redhorn_pass_smoke (one room's boulder), room_mobs_smoke (one fixed room's shop counter), notables_smoke (named mobs), stairs_smoke and height_invariants_smoke (pinned rooms), test_place_reading.py (hand-edited STALE_READINGS list), ways_ends_smoke (stale expectations). The five pinned tests rewritten after 11-03 went from red in about half their runs to about 1 in 7-22, which shows it works. wall_foot_courses_smoke was rewritten on 11-07 (fix/wall-foot-courses-by-rule).

Done when: Each named test rewritten as a rule or deleted; a red on a geometry edit means a real defect.

## Decisions and evidence

Evidence: test audit 2026-11-07 (arch:~/mume/storage/test-audit-2026-11-07/REPORT.md and tests.csv; gate records 10-23..11-07, logs 10-31..11-07), following the 2026-11-03 audit (arch:~/mume/storage/test-audit-2026-11-03/PROPOSAL.md). AGENTS principle 2: tests guard rules, not map state.

## Handoff / resume

Updated: 2026-12-17 CET (old-bugs batch 5, read against main de7b45025a)
Commit: none (state note only)
Implemented: nothing; the state of each named test today:
- room_mobs_smoke: done elsewhere. The shop counter and every placement check run on a made-up map since 77e0216b60 (2026-12-09);
  the real map is only asked for a share (nine in ten of the layer's mobs find a spot).
- height_invariants_smoke: done elsewhere. Its golden went on 2026-10-21; it holds only rules (every plate exact, every land room on
  its drawn floor, stepped terraces at their plate); the Misty block and Redhorn counts are printed, not held.
- stairs_smoke: no self-breaking pin left. RoomWays cases use a made-up catalogue; KEPT (11145 up, 106703 down) and 37199 only add
  rooms to the real sample when they exist (a missing room is skipped, never red).
- redhorn_pass_smoke: still pins the map: ROAD (44 room ids) and ORDERS, BOULDERS 15257's hidden looserocks door and cover, DOME
  15161's way sides, 15279. Needs each check mapped to the rule it stands for (a hidden door's cover, a road's step, a trail's way
  sides) and moved to a made-up map (the room_mobs_smoke way), or deleted where a rule test already holds it.
- ways_ends_smoke: pins 8551 (forced buried check), 101262 (its mouth on the land) and the Redhorn sample round 15251; make the
  mouth check hold for every sampled room with a Mouth and drop the id cases.
- notables_smoke: name resolution of data/mobs/notables.json rows (Gandalf, Elrond, Broghha, Mithnaur) is a data table read with
  its own entries, not the map; the real-map part is a share (MOB infomarks filed). Only the Balrog lair check names one marker.
- test_place_reading.py: STALE_READINGS (about 20 places, hand-kept) and PLACES still pin today's readings; the rule is "a stored
  reading matches its place's rooms or is marked stale", so the stale mark belongs in the reading's own file (written by the tool that
  sees the map change), and the test keeps only the checker on made-up places.
Validation: none
Next action: pick it up as part of a test-cleanup track
Blockers / unverified: none

## Validation

Named checks: redhorn_pass_smoke and room_mobs_smoke are rewritten as rules or deleted; each keeps passing on any correct map.
Next action: a fresh worker takes redhorn_pass_smoke, ways_ends_smoke and test_place_reading.py (one branch each), then the two
small pins in notables_smoke
Blockers / unverified: the stale mark's home in test_place_reading needs the readings tool's owner (tools/facts.py who place reading)

## Note 2026-12-24

fix/383-refix-1224 @ 69b47257b1 (pushed, not gated, not landed). redhorn_pass_smoke keeps only map-wide rules; ways_ends_smoke has no room ids and checks every sampled own-way down mouth. NOTHING RUN (no Godot, tests, gate, gdlint): the new mouth check (stones under 2 high, within 0.6 of the land) may go red on real defects or need tolerance. No longer held by any test: a hidden door's leaf standing on drawn ground (15257 rock screen), props standing on drawn ground in the pass rooms, 15161 scree, neighbours' held sides/rock sides, Redhorn height orders and cliffs. Remaining, so the ticket stays open: test_place_reading.py STALE_READINGS (waits on fix/936-input-stamps-1224) and the two notables_smoke pins.

## Independent review 2026-12-25 · 69b47257b1c3 · fresh reviewer 1225

- reviewer: fresh reviewer 1225
- model: opus
- day: 2026-12-25
- sha: 69b47257b1c3
- verdict: land
- check: redhorn_pass_smoke
- source: storage/verify-queue/reviews-1225.md
- recorded_by: 927ad807-151c-5fc8-8bcf-b5815dc2ebac

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
