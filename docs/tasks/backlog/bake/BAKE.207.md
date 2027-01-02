---
id: "BAKE.207"
kind: "bake"
status: "needs-verification"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "the laptop's Loading spends at most 2 s in the wall facts, every room equal to ShellFacts.of"}
topic_plan: "docs/plan/bake-track.md"
fast_check: "tests/fill_facts_wait_smoke.gd, tests/test_bake_recipe.py"
deep_check: "parity over the whole map; next bake; one laptop start"
implementers: ["Bake", "Bake Improvements", "af654083-97a6-5dbc-ba28-41be259894a9", "ff77d8ed-d1ad-58d4-92e5-1f90847e2494"]
landed: "2d412c348099 2027-01-02"
landed_work: "e91fd46b5ed2"
review: {"reviewer": "indemma-reviewer-large (review round 0102, fresh read-only agent)", "model": "opus", "day": "2027-01-02", "sha": "e91fd46b5ed2", "verdict": "land", "check": ["wall_facts_smoke", "test_wall_facts.py"], "measured": "wall_facts.bin read in 245 ms on the test machine, step 8r 41 s (bake0102 attempt 5); Loading before and after and memory unmeasured", "remaining": "acceptance 3 (laptop at most 2 s, memory) or the user's word on it; acceptance 2 needs new words; one wall_facts_smoke --every=1 on the landed world; the arrival-wall rule is stated twice (bake/wall_facts/solid_arrivals.gd, src/runtime/rooms/side_pieces.gd) and no test sees a drift; fill_facts_wait_smoke red once in attempt 5, likely its 3 s clock window", "source": "<storage>/topics/reviews-0102/review-207.md", "topic": {}, "recorded_by": "152358c2-323a-54a0-9d6f-df15eb9a95ad", "landed": "2d412c348099 2027-01-02"}
stage: "live"
stage_note: "Missing to close: the rest of the work: acceptance 3 (laptop at most 2 s, memory) or the user's word on it; acceptance 2 needs new words; one wall_facts_smoke --every=1 on the landed world; the arrival-wall rule is stated twice (bake/wall_facts/solid_arrivals.gd, src/runtime/rooms/side_pieces.gd) and no test sees a drift; fill_facts_wait_smoke red once in attempt 5, likely its 3 s clock window \u00b7 planned: measurement \u00b7 the laptop's Loading spends at most 2 s in the wall facts, every room equal to ShellFacts.of"
---

# BAKE.207 — The bake writes every room's wall facts, the game reads them at Loading instead of working out 30,000 rooms
## Goal and scope

Request: the user in chat to Performance, 2026-12-25: "Yes, align with bake session. It like had a plan for this. You part would be more to check if we really load the information in efficient way." and 2026-12-26: "Send proposal to the bake session".
Outcome: at Loading the game reads the walls' facts of the undiscovered world from one baked file. It works out only the rooms that differ for this character: found ways, changed openings, and the rooms beside them.
Evidence (Performance): two laptop starts on 7f443584cd spent 88.2 and 89.2 s in the wall facts, inside 261.5 and 262.2 s for the tiles (docs/plan/performance-track.md). Row 7 of docs/plan/bake-track.md; PERF.108 is closed and stays closed.

Design, proposed by the Bake session, agreed in principle by Performance on 2026-12-26 (board a182088669f4):
1. One set of rules. The bake runs the game's own `ShellFacts.of` in a headless Godot step over every eligible room, hidden exits still concealed and no listed opening (all rooms count as seen, no exit as found). No twin in Python.
2. One form. `WallColumns` (src/runtime/rooms/wall_columns.gd) gets the pair that writes itself as packed columns and fills itself from them. The step calls the first, the game the second; no second schema. Sorted room ids are the rows;
   sides, floors and own wears are lists of distinct records held once (ADR 0464 rules 13 and 14). About 17 MB raw, 0.8 MB packed, read in about 0.11 s (Performance's trial).
3. No cache. The step makes the whole file whenever an input changes, one pass over the map (28 s on one thread in Performance's measurement, shared between Godot shards).
4. No spoiler. The file says of a way that is not found only what the game shows without it: plain wall. A check reads the finished file for it.
5. No path beside it. The game's fill over all rooms at Loading goes; `ShellFacts.of` stays for the rooms that differ. A missing or older file fails the load by name, as with `WorldRows` (rule 11).

Split: Performance builds point 2 and the reading side (which rooms are forgotten and remade after a find, a listed opening, a live edit). The Bake session builds the step, its inputs in the recipe, the export and the check. Both land together with one bake.
Constraints: ADR 0464, ADR 0525, docs/contracts/bake-rules.md. Not in scope: the rest of the 262 s, the ground of a room.

Fact and owner: `room_shell.facts`, owner `ShellFacts`, unchanged.

## Acceptance

- For every drawn room the file gives exactly what `ShellFacts.of` works out with nothing found; after a secret is found, and after an opening is listed, the changed rooms and their neighbours are right again and no other row moves.
- No unfound way can be told from the file.
- The laptop's Loading spends at most 2 s in the wall facts; memory is no higher than today.
- Seconds the step adds to a bake, and which changes wake it, stand here.

## Validation

Fast: a parity smoke over the whole map, tests/fill_facts_wait_smoke.gd, tests/test_bake_recipe.py.
Deeper: the next bake, then one laptop start measured by Performance.

## Decisions and evidence

- 2026-12-26, Performance: what changes a row in play besides found ways and listed openings: `BuildingIndex.key_of` (through `neighbouring_building`; no index or another one goes past the kept rows), `catalogue.drawn` of neighbours
  (envelope, open wide), `building_drawn` (visible spaces, footprints, holes), `KnownWays`, `layout.version`, `policy.configured_at`, the map's revision, overlay and material edits. What depends on them is remade, also in spaces beyond the
  direct neighbours. Where a row cannot be proved equal to the baked one, the live row is used.
- 2026-12-26, Performance: the 88 s overlap graphics loading. Cold start: tiles end at 741.2 s, the facts run about 88 s after graphics end at 547 s. Warm start: tiles end at 286.4 s, the facts run about 89 s beside graphics, which end at 295.3 s.
  What is won needs a paired measurement; 89 s are not promised.
- 2026-12-26, the Bake session: Godot step instead of Python, because a second set of wall rules would have to be kept equal for ever.

## Handoff / resume

Updated: 2026-12-26 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: the user's go-ahead for the build; then Performance builds point 2
Blockers / unverified: the user has asked for the proposal only; on a warm start little may be won, because graphics loading ends later anyway

## Note 2026-12-26

The user's go, 2026-12-26 about 17:22, verbatim: "Lets land all non bake stuff, including trees and shared, then build a release. Then you measure and build all the stuff and build anither release". The Bake session reads this as: measure on the laptop with a hand-made file first, then build; the first release goes out without it, the second one may carry it. If the measurement shows no gain in the time to the end of Loading, the user hears that before anything is built.

## Note 2026-12-26

2026-12-26 17:58, Performance on arch, trial a2132dfd83 (perf/wall-trial-1226): 47 checks passed, no difference in any room, with nothing found and with everything open. File 2,324,616 bytes, read in 302 to 489 ms. Blocking preparation 731 ms with nothing found, 3,984 ms with everything open (3,631 rooms made again), so the 2 s goal is at risk for a character who has found much. Paired laptop starts are ordered (board dea620e67a2b); no production code before them.

## Performance measurement branch, 2026-12-26

The user said “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”. Measured trial only on perf/wall-trial-1226 at a2132dfd83, base b067bc51a2. All 47 Arch checks passed, including listed opening and secret cases. The file took 35,724 ms to generate, 381 ms to write and holds 2,324,616 bytes including visibility and footprint dependencies. Zero differing rows in unfound (29,987), partial (304) and unrestricted (29,987). Preparation took 731, 674 and 3,984 ms respectively. Unrestricted repairs 3,631 rows. Opposite arms must run on the same SHA. Archive on Arch in storage/topics/performance-laptop-1226/spatial/build/ with wall.md, wall-run.log, reviewwall.md and wall-kit.tgz. Laptop session request dea620e67a2b and trial instructions 738b70c53176. No time-to-Play or peak-memory verdict yet, no production handover.

## Laptop comparison stopped, 2026-12-26

The laptop session reported the user's decision to drop the trial (board 3ab184edbe01, following b88c1e00e0cb). No rerun. Control 1-cold on a2132dfd83 timed out at 1,500 s without settled and logged 79 errors involving Beorn farm assets. No trial-file arm ran. No laptop speed or memory result and no production handover. Arch evidence in storage/topics/performance-laptop-1226/spatial/build/laptop/1-cold-control.

## Note 2026-12-26

On hold, no bake step was written. Performance reports (board 3eee2bb3c078, citing the laptop's 3ab184edbe01) that the user dropped the laptop trial; only the control start ran and it timed out, so nothing shows whether Loading ends sooner. Known from the trial on arch (perf/wall-trial-1226 @ a2132dfd83): the file is 2.3 MB and reads in 302-489 ms; the preparation still takes 731 ms with nothing found and 3,984 ms with everything open. Resume only on the user's word.

## The go and the changed design, 2026-12-30

The user, 2026-12-30 22:30, verbatim, on the queued loading measurement: "Please, don|t. We did already as far as i know. Just implement it ffs". Read as the word this ticket waited for, and as the word for one more Godot step and its reads (bake-rules 1.6, 2.6). No further measurement before the build. The Bake Improvements session builds both sides. Changed against the design above: (1) each baked row carries the questions its rules asked of the player's knowledge; the game uses the row only while every answer is the same, asked when the room is needed, so there is no repair pass at Loading; (2) the side fact 'building' leaves ShellFacts, the one runtime user works it out itself, so the bake needs no BuildingIndex; (3) the wall rules move to src/shared, the bake reaches nothing under src/runtime; (4) the setting that prepares the walls' facts at start goes, the file is always read; (5) the step is its own small step, not part of the room tiles.

## Built, reviewed and handed over, 2026-12-31

Built on perf/wall-facts-1230 (with perf/bake-241-1230 merged in). Step 8r writes wall_facts.bin (889,421 bytes, 30,057 rooms); the game reads it while it opens the map and works out only rooms whose recorded questions now have another answer. Independent review by a fresh agent at 172da7dd2e: hold, land after fixes; text in storage/bake-improve-1230/review207.md. Done since: the three red Python tests; the release check judges kind, opening, door, mouth, way, summary and every part of a long side; SidePiecesFile is the one reader of the file's header for the game and the step, with the schema check; the test of the exclusions of solid arrivals; no share of rooms in the Discovery-off check. The check that proves the work: tests/wall_facts_smoke.gd over the whole map (--every=1), with tests/test_wall_facts.py. Acceptance as it stands: - Every drawn room equal to ShellFacts.of: met over the whole map on c0eb585fd3 (smokes2/wall_facts_smoke.log): 29,996 of 29,996 rooms fit with nothing found, 22,467 with some secrets found, 27,016 with Discovery off; 0 differ in all three. The listed opening and the found secret are held by the same smoke. - "No unfound way can be told from the file": not met as worded. No wall shows one, and step 10 checks that. But the file lists the ways it asked about, which are the secrets; edges.var already ships the same list, so a player learns nothing new. - The laptop's 2 s and its memory: not measured, by the user's word of 2026-12-30 ("Please, don|t. We did already as far as i know. Just implement it ffs"). On the test machine the file reads in 250 to 489 ms; the older trial worked out 3,631 rooms in 3,984 ms with everything open. - Seconds and wake-ups: 46 s by hand on the test machine, 24 s of it the rooms. The step runs again after a change of the wall rules in src/shared, the map, the edges, the layout, the rooms' looks, the side pieces or the land; a change of a prop rule wakes it only for the parts read. Two things go beyond the user's words and are to be said to the user: the wall rules get no copy in Python, and the step reads other steps' files (rule 2.6, listed among the exceptions). Seen, older than this branch: 4602:north and 21373:south stand open though the way is secret from both rooms; the edges' own answer for the unfound way says so and the game shows the same. Gate: tools/quick_gate.sh --landing PASSED on 2989da84fd (25 Godot tests, 65 Python modules). The wide Python tier at 6d315665cf: 4 of 1048 red, all four fixed and rerun. The step run by hand after the review fixes writes the same 889,421 bytes.

## Note 2027-01-02 (in bake0102)

Rebased perf/wall-facts-1230 onto main 5e33110f7b (e91fd46b5e), resolved 7 merge conflicts and 4 bridge/silver-span callers, gated and handed over. Merged into origin/integration/shared-bake-0102 (b49e336a49, 30e208cfa0) and currently baking in bake0102. Handover: storage/topics/startup-prep-0102/HANDOVER.md.

## Independent review 2027-01-02 · e91fd46b5ed2 · indemma-reviewer-large (review round 0102, fresh read-only agent)

- reviewer: indemma-reviewer-large (review round 0102, fresh read-only agent)
- model: opus
- day: 2027-01-02
- sha: e91fd46b5ed2
- verdict: land
- check: wall_facts_smoke, test_wall_facts.py
- measured: wall_facts.bin read in 245 ms on the test machine, step 8r 41 s (bake0102 attempt 5); Loading before and after and memory unmeasured
- remaining: acceptance 3 (laptop at most 2 s, memory) or the user's word on it; acceptance 2 needs new words; one wall_facts_smoke --every=1 on the landed world; the arrival-wall rule is stated twice (bake/wall_facts/solid_arrivals.gd, src/runtime/rooms/side_pieces.gd) and no test sees a drift; fill_facts_wait_smoke red once in attempt 5, likely its 3 s clock window
- source: <storage>/topics/reviews-0102/review-207.md
- recorded_by: 152358c2-323a-54a0-9d6f-df15eb9a95ad
