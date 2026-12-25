---
id: "FIX.502"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing"]
landed: "478db73fe56d 2026-12-25"
landed_work: "47237ae19ac8"
review: {"reviewer": "independent reviewer", "day": "2026-12-24", "sha": "478db73fe56d", "verdict": "land", "check": ["found_merge_local_smoke"], "source": "storage/topics/bugfixing-1223/review-502.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "478db73fe56d 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.502 — Found rules' keep/cave merge ("one place found in 2 pieces") flips on unrelated hand edits
## Goal and scope

The found rules' S-18 merge (one place found in pieces, `src/shared/map/space_rules_finds.gd` near "one place found in
%d piece", and its id keeping in `src/shared/map/space_rules.gd` S-18) gives a different answer after hand edits that do
not touch the place: a keep is split into a cave rule space, or pieces merge or part, when only a space far away changed
its display. A found refresh then shows a rule space nobody meant, and the landing refuses it (flagged) until a hand pins
the rooms back. The merge must depend only on the rooms, ways and hand entries of the place itself.

Owned paths: `src/shared/map/space_rules_finds.gd`, `src/shared/map/space_rules.gd` (S-18), the found refresh's diff
(`tools/found.gd`), a new rule test.

## Acceptance

- A hand edit to a space that shares no room, way or front with a place leaves that place's found pieces and merge as
  they were (same rule spaces, same rooms, same ids).
- The Dark Entryway case below holds without the hand pin of batch 2: with `space:old-druid-s-house` drawn as an
  instance, the found refresh keeps Dark Entryway (keep, S-6) whole and finds no cave "The Road to Fornost" (S-8).
- No order dependence: the rules give the same spaces whatever order the hand entries are read in.

## Validation

A rule test on a synthetic map (two places far apart; a display change on one does not change the other's pieces),
for any map, not today's room lists; `tools/found_refresh.sh --dry-run` on main with the batch-2 pin taken out shows 0
flagged for the Fornost road; `tools/quick_gate.sh`.

Named checks: a new test: test_found_merge_local.py (to be written by the fix: a hand edit to a space sharing no room, way or front with a place leaves its found pieces, rooms and ids unchanged, on a synthetic map).

## Decisions and evidence

Found by the map-edit batch 2 worker (2026-11-14, Road to Fornost, branch `mapedit/batch2-fornost-road`), by bisecting
`tools/found_refresh.sh --dry-run`: Dark Entryway (keep, S-6) split into a cave rule space "The Road to Fornost" (S-8,
flag "opens into a building") taking 5 rooms (mume:10427186, mume:14598429, mume:16474715, mume:2635586, mume:321824)
when the only edit was `space:old-druid-s-house`'s display changed to instance (at 202,-73, far from the keep); the
same split came from crude-shelter, the tower space and wide-cavern edited together. Fixed for now by hand: the rule
space rejected and its rooms in dark-entryway's `add` (`tools/place_by_hand/hand_20261114_fornost_road.json`). Once this
fix lands, that pin may be taken out (keep its evidence until the refresh shows it is not needed).

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: filed on `mapedit/batch6-caves` (no code yet)
Implemented: none
Validation: none yet
Next action: reproduce with the batch-2 pin taken out on a scratch copy of the hand layer, then find which input of
S-18 the far display change reaches.
Blockers / unverified: the cause is not diagnosed; only the symptom and its bisection are known.

## State note 2026-12-17 (old-bugs batch 7)

Still open, not diagnosed. The rules moved: S-18 is now tools/found_gd/layout/space_rules_finds.gd merge_one_places() and its id
keeping tools/found_gd/layout/space_rules.gd (the S-18 comment near "keeps the way in its largest piece had"); ADR 0352 makes the
found refresh an authoring tool, so the flip still costs a hand pin at each refresh. The batch-2 pin is still in
tools/place_by_hand/hand_20261114_fornost_road.json (dark-entryway's add).

Read of merge_one_places(): the keeper is the largest piece with ties broken by the space's index, and the union keeps the lower
index as root; space indices follow the order spaces are made, which a hand display change elsewhere can shift. That explains a
changed id, not the reported split of the keep into a cave rule space (S-8), which happens before S-18 (the claims). The cause
needs the reproduction the ticket names (found_refresh.sh --dry-run with the pin taken out on a scratch copy of the hand layer,
then bisecting which claim input the far display change reaches); left for a worker with a Godot slot for full-map runs.

## Note 2026-12-24

2026-12-24: the triage hint (index order in merge_one_places) is refuted by reading; display is read by no rule. Candidates left: S-18's apart set, emit()'s minting order with FoundMatch.match_ids, the hand rooms section reaching _stated. Next: full-map dry runs and a bisect of the hand edits. Findings: storage topics/bugfixing-1223/b5-502-findings.md.

## Independent review 2026-12-24 · 478db73fe56d · independent reviewer

- reviewer: independent reviewer
- day: 2026-12-24
- sha: 478db73fe56d
- verdict: land
- check: found_merge_local_smoke
- source: storage/topics/bugfixing-1223/review-502.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

Reviewed LAND 2026-12-24 at fix/502-found-merge-local-1224 @ 478db73fe56d034e49ad1e5dca615126ada66165, for the bake after tonight's, never the code alone: it goes into one branch with FIX.1371, 1453 and before FIX.1367. On the merged tree: tools/found_refresh.sh, review the four changed entries (dark-entryway 10 to 15 rooms, flooded-basement gone, the-last-bridge-fortress 32 to 54, ruined-tower gone), accept, commit; keep RULES_VERSION 16 and recompute RULES_CODE when FIX.1367 joins. Smokes: found_merge_local, found_run_apart, space_schema_predicates, rules_hash, space_rules_cache, then found_fresh with --map and found_equivalence. Look after the bake: 116953 west, 5567 to 5579 and the fortress tower rooms.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
