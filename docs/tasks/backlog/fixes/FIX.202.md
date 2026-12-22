---
id: "FIX.202"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.202"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.202 — friends_fight_smoke red on main: F9 is the ninth cell's since HUD round 3
## Goal and scope

`friends_fight_smoke` (fast tier) is red on main (`/home/aza/mume/storage/long-6525a62f2/base-fast/friends_fight_smoke.log`): "F9, Shift+F9 and Ctrl+F9 are three
actions". Owned path: `tests/friends_fight_smoke.gd`.

## Acceptance

- F9, Shift+F9 and Ctrl+F9 are still three distinct actions as shipped; the test green.

## Validation

`./run.sh --headless --script tests/friends_fight_smoke.gd`: 156 checks, "friends fight smoke OK", exit 0.

## Decisions and evidence

First bad commit (bisect --first-parent 2eec44c91..414237e1e): **030b06cc9** "Merge hud-v1-r3"; the only commit in
that branch that touches the key tables is **29bc37e14** "HUD v1 round 3 (work in progress): ... F1-F12 cells"
(kept by 1737f0e64, round 4: "F1-F12 stay the cells'"). The user, 2026-10-10: "Skill slots assigned to F1-F12 by
default": FightKeys binds F9 to `slot.9` and leaves `rescue` unbound as shipped (F9 only in the "classic" preset).
The test still expected F9 -> `rescue`.

Verdict: **stale test**. The check now holds F9 -> `slot.9`, `rescue` with no key, Shift+F9 -> `save` and
Ctrl+F9 -> `order.rescue`: still three actions, citing 29bc37e14.

## Handoff / resume

Updated: 2026-10-15 (CEST)
Commit: on branch mume-da/fast-reds2 (the commit named "FIX.202")
Implemented: test only; no game code changed.
Validation: `GODOT_SLOT_STAGGER=0 nice -n 19 ./run.sh --headless --script tests/friends_fight_smoke.gd`: 156 checks, exit 0; the branch's quick gate.
Next action: none
Blockers / unverified: none; nothing drawn or shown changes.
Proposed TODO / changelog text: "friends_fight_smoke green again (FIX.202): F9 is the ninth skill cell's since HUD
round 3 (29bc37e14); Shift+F9 and Ctrl+F9 are still the group's save and order rescue."
