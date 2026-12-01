---
id: "FIX.599"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: bcd3004db (2026-11-22) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.599 — Verifier red: Door looks on the made-up maps: a plain outdoor door now reads fence, hidden doors are no flush leaf (outdoor_doors, door_words)
## Goal and scope

Found by the verifier's first full run since 54467107c, at main 69ae7bd64 (2026-11-21, about 2,150 commits later, so the landing was not searched). Triage: storage-notes/verifier-red-2026-11-21.md (sibling folder). Logs: the verifier's run of 69ae7bd64 (`<git common dir>/verifier/runs/69ae7bd64/{fast,map,serial}/NAME.log`).

Fast tier, made-up maps, so a code change, not map state:
- outdoor_doors_smoke: `The door of 130 is  from both rooms: fence, fence`; `and its side is stone from both: fence, fence`; `The tree's door, "oldbark", is a built door in the hall's wall, not a clump of growth: kit, kit (stone, stone)`.
- door_words_smoke: `A hidden door nothing names in a built wall is a flush leaf of the wall ()`; `A hidden door in a timber wall is a flush leaf, no stone arch ()` (made_meta empty).

Landing guess: 41feb546f (fences of ruined rooms, room_arches.gd), FIX.567 9181c94c1 (the verifier saw red there in another search); unsearched.

## Acceptance

- outdoor_doors_smoke and door_words_smoke green.
- Fix the rule's cause; never re-record a number or golden to pass (AGENTS.md Principle 2).

## Validation

The named smokes through `tools/quick_gate.sh NAME...`; NO SLOT is incomplete, never a pass.

## Decisions and evidence

Triage 2026-11-21 (branch fix/verifier-red-triage). Failing lines quoted from the verifier's logs.

## Handoff / resume

Updated: 2026-11-22 CET (branch fix/verifier-doors-ground)
Commit: see the branch tip
Implemented: both smokes asserted rules the user and Fable had replaced; no code was wrong, the tests are brought to the rules
(AGENTS.md: a test of an outdated rule is changed, not the code). Reproduced red on arch at 52f6d13ec first, then green.
- outdoor_doors 130 (a "gate" between two elven-kit gardens, fence, fence): FIX.475 (26b9a1b09, the user, 2026-11-13: "If the
  exit is a fence or a gate - pick one"; "where neither says wall, it is a fence or a gate, never stone") reads FENCE_WORDS over the
  door's name and the words, so a gate between two unbuilt rooms is a fence line with its gate whatever kit the region wears. The
  check now expects fence/fence. Decided by Fable, 2026-11-22 (the user may overturn): the gate's NAME counts as its words do (the
  alternative, words only, would put named gates in region-kit farmland back in the kit's stone wall, FIX.475's complaint).
  Nameless ways in the kit (140, 150) stay the kit's doorway, as the user said 2026-10-07.
- outdoor_doors "oldbark": FIX.512 (e2ba5d309) widened GROWTH_DOOR with "rotting ?wood", so both faces' names say growth and
  DoorLook.door_named() keeps the face's own (rottingwood). The rule checked (look growth, a built leaf in the hall's wall, the
  same leaf from both rooms) holds; the check now takes either name.
- door_words, two hidden-door checks (made_meta ""): FIX.512 (366df23ff, decided by Fable, 2026-11-14; the user on 5096/5098:
  "why do we have this strange default stone slab standing everywhere as default?") removed the default flush slab: a nameless
  secret in a built wall hangs as the wall's own door once shown, HIDDEN deciding discovery (FaceCover's kit wall while unfound).
  The checks now ask for one leaf, no slab (record leaf not "slab", made meta not "wall"), and for the timber wall still no arch.
Untouched: GemStand.hang_gates()/FenceDoors and the hidden-door cover (no code changed).
Validation (arch, slot): ./run.sh --headless --script tests/outdoor_doors_smoke.gd (PASS, 120 checks) and
tests/door_words_smoke.gd (ok); tools/quick_gate.sh outdoor_doors_smoke door_words_smoke: see the branch's gate record.
Bake needed: no (tests only).
Next action: land with the branch.
Blockers / unverified: none
