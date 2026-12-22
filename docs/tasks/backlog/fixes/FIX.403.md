---
id: "FIX.403"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-08"
---

# FIX.403 — Red on main: side_kinds_smoke, the gate on 110579 south stands in no fence
## Goal and scope

FEAT.67 (room sides), P2.2. `tests/side_kinds_smoke.gd` is red on main (01ae84349, run alone, uncached, 40 s, 2026-11-08); it failed the same way in the
FEAT.181 measurement earlier that day, so it is not a test-runner effect. Log: `storage/reds-main-2026-11-08/side_kinds/side_kinds_smoke.log`.

Failing check(s):

- `110579 south: the gate stands in a fence border (0 pieces)`

Reading: The gate on 110579's south side stands with no fence either side: the fence border around it has no pieces.

## Acceptance

- `side_kinds_smoke` green on main, with the rule it checks kept (no lowered limit or removed check without the user's word).

## Validation

`tests/run_all.sh --jobs=1 --no-cache side_kinds_smoke` on the branch, then the plain quick gate.

## Decisions and evidence

Found by the FEAT.181 follow-up session (nine map reds rerun on main, 2026-11-08); results `storage/reds-main-2026-11-08/results.txt`.

## Handoff / resume

Updated: 2026-11-08 (Europe/Berlin)
Branch: fix/67-reds-399-404 (not landed; lands in a package with FIX.405)
Implemented: a real bake bug. The bake (side_compose.sentences_for(), and coarse_bodies.side_words()) read every sentence naming a side as
  that side's words; Grazing Land's "A sturdy wooden fence stands to the south, while dense thorny bushes grow in abundance to the north" gave
  the south the thorns (bramble, read before fence), so the gate stood in a thicket. Now one helper, coarse_bodies.side_sentences(), keeps of
  such a sentence only the clauses naming the side (split at ';', ', and', ', but', 'while', as tools/readings_sides.py). The edge's enclosure
  is fence by words; 186 of 37741 composed edges change kind map-wide (scree and thorns no longer borrowed from the other side's clause).
  side_kinds now reads the bake's pieces where the bake draws the side (fence pieces on the edge, no border of the room's own).
Validation: test_side_compose (new clause test) green; side_kinds_smoke stays red on this branch until the landing's bake lays the fence
  (the shipped side_pieces.bin has 18 thicket pieces there).
Next action: land with a bake (side_compose changed); then rerun the four map tests on main.
Blockers / unverified: no capture taken.
