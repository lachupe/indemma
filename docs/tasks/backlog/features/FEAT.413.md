---
id: "FEAT.413"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FEAT.413 — Mood: a click opens the list of moods; keys and in-fight quick actions for aggressive and wimpy
## Goal and scope

The user, 2026-11-29: "Selecting aggressive mode is not very comfortable." Today (ModeBadges, StatsBar) one click on
the mood word swaps wimpy and aggressive, a second click or a right click opens every mood. Asked, the user: "keep it
as is, a list. And there will be keys or may be even quick actions in-fight to go aggressive or wimpy."

1. A plain click on the mood opens the list of every mood (wimpy ... berserk) with the current one marked; no swap on
   a click.
2. Shipped bindable commands for the moods (`change mood aggressive`, `change mood wimpy` and the rest), unbound or
   on keys the user picks; the fight band (TargetBar) offers "Aggressive" / "Wimpy" as quick actions in a fight.
3. No `stat` after a mood change: the user, 2026-11-29: "No point sending stat right after, mood sometimes changes only
   with a hit, like up to 2 seconds later." The mood shows as sent (faded) until MUME's own vitals say it.

## Acceptance

- One click opens the mood list; picking one sends it; the mood shows pending until MUME confirms.
- The in-fight quick actions and the mood commands work from keys.

## Validation

mode badges smokes, quick_gate. No bake.

## Decisions and evidence

- The user's answers, 2026-11-29 (above). FEAT.409's "send stat after a mood click" is dropped for this reason; its
  Stat button and key stay.

## Handoff / resume

Updated: 2026-11-29 CET
Commit: feat/mood-quick-1129
Implemented: the live HUD's bare mood already opened the list on one click; the older pill/status-line layout swapped
wimpy and aggressive, and that swap is gone (ModeBadges: one click opens every mood everywhere). The user, 2026-11-29, asked
for one way for every mode, and chose both of: (a) any `change mood|spellcasting|alertness|wimpy VALUE` line that goes to
MUME (typed, alias, key, button; MUME's abbreviations too: `cha mo agg`) makes that HUD word wait, faded, for MUME's answer
(CommandSink tap -> Hud.line_sent(), parsed once by CharModes.change_of()); (b) `#change mood|cast|alert|wimpy
VALUE|next|prev` through the HUD (asks the action rules, steps along MUME's order), unbound; the Keys window binds it. Old
`mood.next`/`mood.prev` keys migrate to `#change mood next|prev`. In a fight the fight band (TargetBar) shows Aggressive and
Wimpy, each while MUME's mood is not it, both faded while a change is out. No `stat` is sent after a mood change.
Validation: fight_keys_smoke, key_hints_smoke, refused_events_smoke; quick_gate on the handed-over head.
Next action: none
Blockers / unverified: the user's look in a live fight.
