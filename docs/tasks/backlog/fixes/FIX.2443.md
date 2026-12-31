---
id: "FIX.2443"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "No slit over the lip into the rock"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_cave_shell_overhead"
deep_check: "every shell storey before and after, in memory"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
landed: "b5cae40665d0 2026-12-31"
landed_work: "f9813b70cd5a"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "488093ab57", "verdict": "land", "check": ["test_cave_shell_overhead.py"], "source": "<storage>/topics/bugfixing-1230/review-336.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "b5cae40665d0 2026-12-31"}
user_word: {"quote": "Ok, close bugs in verify state.", "day": "2026-12-31", "source": "chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-31"
---

# FIX.2443 — Over the opening from a cave into a hall the rock lip's head stops short of the cave's ceiling
## Goal and scope

Request: found 2026-12-30 by the map-wide check of FIX.2408, not asked by the user. The architect of the Ost-in-Edhil topic (board
9e6b42ec6f0d): "File pre-existing unrelated groove and unexplained old misses separately, keep out of this scope."
Over a way from a cave into a hall the bake hangs a rounded lip of rock. Its back edge is meant to go past the cave's ceiling, but at 12 of the
57 openings measured it ends under it: by 0.02 to 0.15 at nine, 0.45 at 116174 (Beginning of a Dike), 1.11 at 37400 and 3.17 at 120093
(old mine). Whether a player can look through the slit into the rock is not proved; at the last two the cave is much taller than the hall
and the face over the lip may close it.
Outcome: the lip's head meets the cave's ceiling, or the rock over it, at every opening.
Not in it: the floor and the wall's cut end at the jamb (FIX.2408), the rock's top (FIX.2425).
Depends on: none.
Constraints: no opening into a built room gets lower or narrower (MAPEDIT.1218).

Fact and owner: `shell.hollow_closed` (bake/cave_shell/mesh.py:build); the lip is made by joins.lip().

## Acceptance

- First a look from the cave's side at the 12 openings tells whether a slit is seen; if none is, the ticket is closed with that proof.
- storage/topics/edhil-1230/f2408_lip.py, run on faces built anew by f2408_faces.py, finds no lip ending under the ceiling with nothing over it.
- Loose edges and folds stay as they were in every frame.

## Validation

Not routed yet. A test on made-up rooms, a cave with an uneven ceiling beside a hall, then the comparison over every frame.

## Decisions and evidence

- Measured 2026-12-30 at the 57 openings where FIX.2408 had looks to explain, not at all 418: f2408_lip.txt there. The section of 116174 is in
  f2408_upright.png (top row). At 8 of the 57 no lip point was found, so they say nothing.
- FIX.2408 changes the lip at banks only (how far it stands proud of the side), not its head.
- 98606 (Steep Gravel Passageway) draws no ceiling over 8 of its 15 lip points; that is not explained.

## Handoff / resume

Updated: 2026-12-30
Commit: none
Implemented: nothing
Validation: none
Next action: the look from the cave's side at the 12 openings
Blockers / unverified: whether it is seen

## The ceiling's edge at the corners, 2026-12-30

Beside the opening, between its end and the wall's strip to the jamb, the cave's drawn ceiling begins 0.15 to 0.37 off the hall's side at all 63 corners measured (storage/topics/edhil-1230/f2408_ceil.py), and nothing closes the gap up to the jamb; at the four corners built with the old code too it is the same as before FIX.2408. The long way round at 34407 goes up there, across over the lip and down behind the wall at the other jamb (f2408_leak.py). Whether a player sees it is not proved. It belongs to the same join as the lip's head: one fix for the roof along the side.

## W4, 31 Dec 2026

A slit is seen: the cave's wall is left out along a way's opening at every height, the face over the opening ended at the built ceiling. Fixed for that (b5cae40665, 38ebd24dcf): face from the built ceiling up to the cave's roof; 36 storeys of 24 frames (walls_high). Looks lost on the slit targets: 37400 700 to 16, 120093 1132 to 65. NOT cured or explained: 98606 470 and 120948 30 lost looks, unchanged, they rise past the cave where no ceiling is drawn. Acceptance line 2 (f2408_lip.py on faces built anew) not run; the corner gap of the ceiling's edge not addressed. Ticket should stay open for those, although the commit carries Fixes: FIX.2443. Branch fix/cave-shell-bake-1231. Bake steps woken by the branch: 5, 6c, 7k (and what follows them); nothing baked. Map counts: main's bake without mapedit/edhil-workshops, 807 storeys in memory, loose edges 0 before and after, folds 3 before and after.

## Note 2026-12-31

31 Dec: PARTLY cured on fix/cave-shell-bake-1231 @ f9813b70cd (37400: lost looks 700 to 16; 120093: 1132 to 65). NOT cured: 98606 (470) and 120948 (30), which rise past the cave where no ceiling is drawn; the f2408_lip acceptance line and the ceiling's corner gap are not done. The commit carries a Fixes trailer: a landed mark on this ticket does not close it.

## Independent review 2026-12-31 · f9813b70cd · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: f9813b70cd
- verdict: land
- check: test_cave_shell_overhead.py
- remaining: 98606 (470) and 120948 (30) lost looks above unroofed caves, f2408_lip.py acceptance check, and ceiling corner gap remain open.
- source: <storage>/topics/bugfixing-1230/review-323.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2026-12-31

Partly cured in fix/bugs-bake-1231 @ 4cc8ce6879 (review 323), waits for the 13:00 bake of 31 December. Stays open for 98606 and 120948.

## Note 2026-12-31

Rest on fix/cave-shell-b-1231 @ 81fe6b1da5: 98606 lost looks 470 -> 0 (smoke hole's side over the hall was unlined). Still open: 120948 30 lost looks (cause not found; no ceiling drawn at cells there), ceiling edge 0.15..0.37 off hall sides at 63 corners, f2408_lip.py not run. Do not close on the Fixes trailer of the earlier bake branch.

## Independent review 2026-12-31 · 488093ab57 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 488093ab57
- verdict: land
- check: test_cave_shell_overhead.py
- source: <storage>/topics/bugfixing-1230/review-336.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-31

> Ok, close bugs in verify state.

Source: chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
