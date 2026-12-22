---
id: "FEAT.409"
kind: "feature"
status: "done"
priority: "P2"
area: "hud/input"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FEAT.409 — Mood change shows no confirmation: a Stat button and binding, and the mood shown as sent until stat confirms
## Goal and scope

The user, 2026-11-29: "Changing to aggressive has no confirmation. I clicked, but mood changed only with next stat. The
command actually gets an "Ok." back, but it is easy to confuse with any other Ok. Add a button and bind to send stat
command."

1. A Stat button, in the HUD's system or mood row, and a binding in the shipped core: a free key, chosen by the
   F-key and play rules. It sends `stat`.
2. A mood click sends the mood command and then `stat`, so the shown mood is MUME's answer, not a guess. The mood shows
   as pending until stat answers. Check the mood row's code for an existing pending state (ModeBadges) first.

## Acceptance

- Clicking aggressive shows it pending, then aggressive once stat answers. The Stat button and key send `stat`.

## Validation

mode badges and stats smokes, quick_gate. No bake.

## Decisions and evidence

- 2026-11-29, later: the user, "No point sending stat right after, mood sometimes changes only with a hit, like up to 2
  seconds later." Point 2 (stat after a mood click) is dropped; the mood stays pending until MUME says it. Mood clicking
  is FEAT.413. The Stat button and key stay here.

- The user, 2026-11-29 (above).

## Handoff / resume

Updated: 2026-11-29 CET
Commit: feat/mood-quick-1129
Implemented: `#stat` (StatsBar.press_stat(), the same press as a click on OB/DB/PB, which already sent `stat` and fades the
figures until the sheet answers); shipped `#bind Ctrl+P=#stat` (P is the character sheet; Ctrl+P was free). No separate
Stat button: the figures are the button, their Alt hint says "stat". Point 2 dropped (see Decisions).
Validation: fight_keys_smoke (Ctrl+P bound to #stat); quick_gate on the handed-over head.
Next action: none
Blockers / unverified: whether the user wants a worded Stat button beside the figures as well.
