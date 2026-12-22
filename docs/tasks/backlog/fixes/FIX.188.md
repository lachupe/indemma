---
id: "FIX.188"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.188"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.188 — Hungry and thirsty no longer show in the lower-right effects strip
## Goal and scope

The user (TODO list, 2026-10-14): "Effects notifications like hungry and thirsty do not show up anymore, on the
right lower side that is."

In the 2026-10-14 session MUME said "You begin to feel hungry." / "You begin to feel thirsty." (23:33:30) and "You
are hungry." / "You are thirsty." (23:34:30) (`captures/live/all-2026-10-14-230826.log` lines 5202-5208, 5978-5984).
The lower-right effects strip showed neither.

The display is in place: `src/runtime/hud/hud.gd:186` (`EffectsStrip`), laid out lower right at `hud.gd:860-863`, notices
over it at :230 and :872-874, bound at :681-683. `src/runtime/hud/effects_strip.gd:351-390` (`find_troubles()`) ranks Hungry
and Thirsty 0 and 1 (:66). The top-left unit frame's row (`src/runtime/hud/character_effects.gd`, `hud.gd:187`, :380-388)
reads the same source.

## Cause

Hunger never reaches any source the strip reads, and an explicit "no" blocks the fallbacks:

1. The only carrier in the capture is `MMapper.Log.Line {"rule":"d.s.hunger","route":"log"}`. The client uses Log.Line
   only for the log and the "screen" route (`src/runtime/app/session_controller.gd:959-968`); no rule is mapped to a trouble.
   `git log -S "d.s.hunger"` / `-S "feel hungry"` over src/ and data/ find nothing: the client never read these lines.
2. `Group.Set` at login (line 51) gave the player's own member `hungry:false, thirsty:false`; no Group.Update with
   hungry/thirsty ever came (only `waiting`). `src/runtime/hud/effect_bubbles.gd:54-60` (`live()`) takes the Group member
   first, and `:75-86` reads `stat`'s condition only when no live source said anything (`said < 0`), so the stale
   false wins even over a fresh `stat`.
3. One `MMapper.Char.Affects {"affects":[]}` (line 185) puts `src/runtime/session/char_affects.gd` into package mode
   (:214-216), after which Combat.Event and Char.Stat affects are no longer read; MMapper's `src/parser/CharAffects.*`
   has no hunger/thirst. Even an Affects entry mapped to hungry/thirsty (`data/ui/affects.json:51-52`) is shown only if
   `flags.live(flag)` is non-zero (`effects_strip.gd:366-371`).
4. No saved capture has `hungry:true` from Group; only `all-2026-10-11-113521.log` (line 4) carries a `stat` with
   `condition:["hungry"]`. So when hunger showed before, it most likely came from `stat` while no "you" Group member
   with a hungry key was present.

Likely regressing commits (none clearly alone; the live data changed too): ed7c6b7cd (2026-09-30, "Bottom bars,
second pass", added `live()` priority and the `said < 0` gate), c80ffe064 (2026-10-02, "The effects strip", added the
`flags.live(flag) != 0` suppression), 2a1eae6ec (2026-10-11, "HUD round 4", the last change to effects_strip /
effect_bubbles / character_effects; not diffed), 5199e8b77 (2026-10-10, lower-right layout; looks intact).

## Proposed fix

Make hunger and thirst come from MUME's own lines: MMapper publishes them as state (CharAffects or a Group-like flag
for the player, set by "You are hungry/thirsty" / "You begin to feel ...", cleared by the eat/drink lines), or the
client maps the `d.s.hunger` rule's lines to the troubles. Do not let a Group member's never-updated false outrank a
newer source. MUME parsing belongs in MMapper (AGENTS.md); a client mapping by rule id is the stopgap.

## Acceptance

- After "You are hungry." the strip shows Hungry (and Thirsty likewise) until eating/drinking clears it.
- A Group member's initial `hungry:false` does not hide a later hunger line.
- Other troubles keep showing as before.

## Validation

- A mapless smoke replaying lines 51, 185 and 5978-5984 of the capture: the strip's troubles contain Hungry and
  Thirsty. Red on main. `tools/quick_gate.sh <that smoke>`; plus MMapper's test if the fix is there.
- Live (user): wait for hunger in play.

## Decisions and evidence

- Closed 2026-10-25 by test: effects_strip_smoke and effect_bubbles_smoke (the capture's lines replayed: Hungry and Thirsty show after the Group login false and an empty Affects list, go on eating and drinking; a newer Group change or stat wins), fast tier passed on 9bbb62649.

- Investigation 2026-10-14 (records/user-todo-1014), capture and code; no Godot run.
- Open: the wording of MUME's lines that end hunger/thirst (eating/drinking) to clear the trouble.
- Related: 8.2 (the effects on the character), 8.6, 11.7 (bottom bars), FEAT.20 (effect tooltips and notifications).

## Fix 2026-10-15 (night-hud-session): the client reads MUME's need lines (the stopgap)

- `src/runtime/session/char_needs.gd` (new, `CharNeeds`, owned by `CharSheet.needs`, cleared with the sheet): hungry/thirsty
  **up** on `MMapper.Log.Line` whose plain text is "You begin to feel / You are hungry|thirsty." or whose rule is
  `d.s.hunger`; **down** on `MMapper.Char.Command` `eat`/`drink` with a success, and on the Log lines "You eat ...",
  "You are full.", "You drink ...", "You do not feel thirsty...". The eat/drink wording is the capture's (23:35:00-17).
- `src/runtime/session/char_sheet.gd`: hands Log.Line and Char.Command to it.
- `src/runtime/hud/effect_bubbles.gd` `live()`: the lines first for these two keys; the Group member's value counts over them
  only where the member's key *changed* after the line (`group_changed_at`, from GroupState.member_updated); the login
  snapshot alone no longer outranks anything. `current()`: a fresh `stat` newer than the line that lists a `condition`
  decides. The strip (`effects_strip.gd`) and the top-left icons read the same source, unchanged.
- MUME parsing belongs in MMapper; the long-term fix is MMapper publishing the needs as state (e.g. in
  MMapper.Char.Affects or the player's Group member). Not done: separate repo.

Tests: `tests/effects_strip_smoke.gd` replays the capture's lines 51 (Group.Set false), 185 (Char.Affects []),
5983-5984 (the two lines) and the eat/drink of 23:35: Hungry and Thirsty in the strip, then gone after eating and
drinking (red on main: the lines reached nothing). `tests/effect_bubbles_smoke.gd`: begin/are lines, rule or words,
failed eat, "You are full.", a newer Group change wins, a newer stat decides, clear. Both pass the new checks;
effects_strip_smoke has two older reds that main has too (the group beside the frame stands at y 30, the check wants
the edge pad), not this record's.

## Handoff / resume

Updated: 2026-10-15 (night-hud-session)
Commit: night/hud-session
Implemented: CharNeeds (lines up/down), the source order in EffectBubbles, the replay checks
Validation: effect_bubbles_smoke PASS; effects_strip_smoke: the FIX.188 checks pass, 2 older reds also on main
Next action: the user, in play: after "You are hungry." / "You are thirsty." the lower-right strip shows Hungry /
Thirsty (and the top-left frame's icons); eating / drinking takes it down
Blockers / unverified: live play; other wordings for ending hunger/thirst (a fountain's "You drink from ..." is covered
by "You drink "; anything else is not)
Proposed TODO / changelog text: FIX.188 Hungry and Thirsty show again in the lower-right effects from MUME's own lines, and go when you eat or drink.
