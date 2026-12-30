---
id: "FEAT.916"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "mume-70"
verification: {"scenario": "Hit, key, skill, spell and follower order at a group member, keeper, guard and neutral player are sent at the first press; sides still lay the battle line"}
topic_plan: "self"
fast_check: "tests/first_press_smoke.gd"
deep_check: "tests/crowd_smoke.gd"
stage: "handed-over"
branch: "feat/916-no-friend-guard-1230@49af1d0abd6e5063f6753cd5c5b77994d6757c60"
worktree: "mume3d-no-friend-guard-1230"
assignment: {"session": "46d34696-f2b1-5ba7-8bc7-c8618efef713", "name": "mume-70", "machine": "archalpha", "worktree": "mume3d-no-friend-guard-1230", "branch": "feat/916-no-friend-guard-1230@49af1d0abd6e5063f6753cd5c5b77994d6757c60", "started": "2026-12-30T14:39:42Z"}
implementers: ["46d34696-f2b1-5ba7-8bc7-c8618efef713", "UX & UI", "mume-70"]
review: {"reviewer": "independent reviewer agent", "day": "2026-12-30", "sha": "c70c210ce2a8", "verdict": "land", "check": ["first_press_smoke"], "source": "<storage>/topics/no-friend-guard-1230/review.md, Fourth look 2026-12-30", "topic": {}, "recorded_by": "46d34696-f2b1-5ba7-8bc7-c8618efef713"}
---

# FEAT.916 — Remove the friend and do-not-anger system: no verdicts, no held attacks, no warnings
## Goal and scope

Request: the user, 2026-12-30 (UX & UI session): "Remove the friend and do not anger sistem completely"
Outcome: no verdict "friend" or "do not anger" anywhere: attacks go at the first press whoever is picked, no words about it on the fight bar,
the cards or a typed line, no `#target friend`, no such field in the mob database or its tool. Which side somebody is on stays, since other
features read it (battle line FEAT.756, room list colours, palette and ornaments ADR 0489, help spells' aim).
Depends on: none. FEAT.719 (buttons show their command's state) changes some of the same files and tests: expect merge conflicts.
Constraints: ADR 0612 (this decision); MUME's rule on robots: an armed action is never one against a player; ADR 0489. No bake.

Fact and owner: fight.side, now `src/runtime/session/fight_sides.gd:whose` (was `friend_rules.gd:whose`)

## Acceptance

- Hit, the attack key, a skill, a spell and a follower's order at a group member, an allied or neutral player, a keeper, a guard and one of
  the player's own side are each sent at the first press.
- The fight bar shows the bare name; no card line, no "Careful: ..." line on a typed attack.
- The battle line, the room list's colours, the window's palette by side and Tab work as before.
- `data/mobs/mobs.json` differs from before only by the field `do_not_anger` and its note.

## Validation

`tests/first_press_smoke.gd` (new, from friend_guard_smoke), `tests/fight_sides_smoke.gd` (new, from friend_sides_smoke), `exact_target_smoke`,
`action_cutover_smoke`, `armed_actions_smoke`, `smart_panel_smoke`, `action_model_smoke`, `action_rules_smoke`, `room_card_smoke`,
`badges_smoke`, `input_routing_smoke`, `client_verbs_smoke`, `thing_card_smoke`, `crowd_smoke`, `fight_wells_smoke`, `combat_smoke`, `profile_creation_smoke`, `scripts_compile_smoke`;
`tests/test_mob_sides.py`, `tests/test_import_mobs.py`, `tests/test_fact_owners.py`, `tests/test_move_paths.py`.

## Decisions and evidence

Two answers differ from before, both without the old marks: a help spell with a guard or keeper of the player's own side picked is aimed at
him (ADR 0612, point 3); a keeper missing from the database whose name says the other side is shown as hostile in the room list.
ADR 0612. The user decided the removal; the interface session decided what stays (sides, MUME's own refusals, no arming against players).

## Handoff / resume

Updated: 2026-12-30
Implemented: code, data, tests and docs on the branch
Validation: review 2026-12-30 "land" @ 67ab18fcaf (`<storage>/topics/no-friend-guard-1230/review.md`), if the last smokes pass; four small gaps in the
tests named there are left
Next action: the last smokes, merge of main, quick gate, hand over
Blockers / unverified: none

## Independent review 2026-12-30 · 67ab18fcafb3 · independent reviewer agent

- reviewer: independent reviewer agent
- day: 2026-12-30
- sha: 67ab18fcafb3
- verdict: land
- check: first_press_smoke
- source: <storage>/topics/no-friend-guard-1230/review.md, Second look 2026-12-30
- recorded_by: 46d34696-f2b1-5ba7-8bc7-c8618efef713

## Independent review 2026-12-30 · c70c210ce2a8 · independent reviewer agent

- reviewer: independent reviewer agent
- day: 2026-12-30
- sha: c70c210ce2a8
- verdict: land
- check: first_press_smoke
- source: <storage>/topics/no-friend-guard-1230/review.md, Fourth look 2026-12-30
- recorded_by: 46d34696-f2b1-5ba7-8bc7-c8618efef713
