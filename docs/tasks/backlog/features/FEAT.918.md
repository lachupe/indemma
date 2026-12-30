---
id: "FEAT.918"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "mume-70"
track: "UX & UI"
verification: {"scenario": "One click on War in the right-hand column opens the war pages, Warlords at most one more click away"}
topic_plan: "self"
fast_check: "tests/menu_smoke.gd"
deep_check: "tests/wave4_dialogs_smoke.gd"
review: {"reviewer": "independent reviewer (fresh context)", "day": "2026-12-30", "sha": "210c01f3f9ba", "verdict": "land", "check": ["wave4_dialogs_smoke", "menu_smoke"], "source": "<storage>/topics/war-button-1230/review.md", "topic": {}, "recorded_by": "46d34696-f2b1-5ba7-8bc7-c8618efef713"}
implementers: ["46d34696-f2b1-5ba7-8bc7-c8618efef713", "UX & UI", "mume-70"]
stage: "handed-over"
branch: "feat/918-war-button-1230@210c01f3f9ba"
worktree: "mume3d-war-button-1230"
stage_note: "review land, landing gate passed; user: Fine for now. Land"
assignment: {"session": "46d34696-f2b1-5ba7-8bc7-c8618efef713", "name": "mume-70", "machine": "archalpha", "worktree": "mume3d-war-button-1230", "branch": "feat/918-war-button-1230@210c01f3f9ba", "started": "2026-12-30T20:13:06Z"}
---

# FEAT.918 — War button in the right-hand column: war page, Warlords, Conquerors, Explorers one click away
## Goal and scope

Request: "Where is the warlord list after all??" and, told it is News -> Viewed -> Warlords: "This is way too far. May be we need a whole it's own button War" (the user, 2026-12-30, to the Mapedit and small map fixes session)
After the first pictures, the same day (UX & UI session): "War button is good"; "Place two warlord lists on the first tab, or rather - selected per
default. Show two lists one next to each other. Whities on the left, darkies on the right. other tabs - joint list, then conquerors etc"
Outcome: a `War` button of its own in the right-hand column (`SideColumn`), which opens the war pages at once: War, Warlords, Conquerors, Explorers.
Depends on: none
Constraints: MUME commands stay `view war`, `view warlords`, `view conquerors`, `view explorers` (FIX.2353).

## Acceptance

- One click on `War` in the right-hand column opens the war pages; the Warlords list is at most one more click away.
- The button has its own picture and the tooltip "War (War of the Ring, Warlords, Conquerors, Explorers)".
- The column with seven buttons still fits at the smallest supported window height.

- War opens on Warlords: Armies of the West on the left, Forces of the Dark Lord on the right, both from one `view warlords`.
- Then the tabs Joint list (`view warshared`), Conquerors, Explorers, War. A reply without the two headings is shown as sent.

## Validation

- `tests/menu_smoke.gd` (counts six side buttons today), `tests/wave4_dialogs_smoke.gd`, `tests/key_hints_smoke.gd`, `tests/zones_smoke.gd`.
- A picture of the column and the opened window for the user's first look.

## Decisions and evidence

- Where it is today: `src/runtime/hud/global_reader_window.gd` `VIEWED_QUICK_ACTIONS`; the column's buttons are `src/runtime/hud/side_column.gd` `GROUPS`; their pictures are listed in `src/runtime/hud/system_buttons.gd`.
- Proposal (not decided by the user): War becomes a section of its own in the News window, and the button opens that section, as the Journal and Field buttons open theirs. The four buttons then leave Viewed.

## Handoff / resume

Updated: 2026-12-30 +01:00
Commit: none
Implemented: nothing yet
Validation: none
Next action: the UX & UI track takes it
Blockers / unverified: none

## Independent review 2026-12-30 · 210c01f3f9ba · independent reviewer (fresh context)

- reviewer: independent reviewer (fresh context)
- day: 2026-12-30
- sha: 210c01f3f9ba
- verdict: land
- check: wave4_dialogs_smoke, menu_smoke
- source: <storage>/topics/war-button-1230/review.md
- recorded_by: 46d34696-f2b1-5ba7-8bc7-c8618efef713
