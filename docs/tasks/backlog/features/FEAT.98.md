---
id: "FEAT.98"
kind: "feature"
status: "done"
priority: "P2"
area: "assets"
legacy_id: "FEAT.98"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.98 — Animation library: every clip inventoried, categories by phase, gaps
## Goal and scope

The user, 2026-10-23: study the animations, take every clip we have and build a library covering all player races
with the main animations (combat by weapon style, parry, dodge left/back/right, sneak, climb, fall, ride, swim,
mine, loot, taking damage, casts on target/self/area with start/end/fail/interrupt, delayed actions such as bash,
backstab, corrupting and creating a focus, doors, ...), split armed/unarmed, with timings; split into what already
happened (one clip, drawn fast) and what is under way (start, loop until the event, finish). Race-specific clips,
the "same" clip from several libraries picked at random, varied deaths, hits by damage. KayKit only for unarmed
mobs (or only mobs).

Delivered as data (not wired: FEAT.99): `data/animations/inventory.json` (1533 clips), `library.json` (40
categories), `coverage.json` (timings, gaps), `skeletons.json` (which clips play on which body's skeleton), `tools/animation_inventory.{gd,py}`, `tools/animation_library.py`,
[the animation library doc](../../../current/animation-library.md). Owned paths: those.

## Acceptance

- Every clip of every library in the repo, the store and keep/ is in the inventory with length, loop, fingers,
  root motion, armed/style and notes (made by script, not by hand).
- Every category the user named has pools split armed/unarmed and once/process phases, race overrides, mob-only
  pools, death variety and hit bands; `tools/animation_library.py --check` knows every clip id.
- The gap list says what has no clip or one clip, and what could fill it at what cost.

## Validation

`tools/animation_library.py --check` (every id known); the inventory made by `tools/animation_inventory.gd` on the
Arch desktop (2026-10-23, against the store's animations pack and keep/tripo, keep/meshy). No Godot code changed.

## Decisions and evidence

- Kept as data beside ACTION_CLIPS; the game is unchanged.
- KayKit policy (user, 2026-10-23): unarmed mobs only (`policy.kaykit` "unarmed_mobs" in library.json).
- MUME triggers checked against MMapper's `Combat.Event` (the doc's last section); missing data is FEAT.100.

- 2026-10-28 (coordinator, the user's word): branch ual-pro is dropped. Its UAL Pro install landed on main by
  fe808657b; its one unique piece, 8480e5ddb (the Pro clips added to the coverage pools in
  data/animations/coverage.json and library.json: dodges, climbing, bow, falls, unarmed, work; gaps 100 -> 76), is to
  be redone on current main as part of this task. `git show 8480e5ddb` keeps it after the branch is gone.

## Handoff / resume

Updated: 2026-10-23 CEST
Branch: animation-library
Next action: the user reviews the library; then FEAT.99.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
