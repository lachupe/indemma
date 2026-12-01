---
id: "FEAT.368"
kind: "feature"
status: "open"
priority: "P2"
area: "gameplay/input"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "feat/client-actions"
stage_note: "landed 2026-11-28; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.368 — Client language 3: #action triggers, #gag as their shorthand, lines routed to output zones

Area: gameplay/input
Depends on: FEAT.365
Owner: unassigned

## Goal and scope

Spec: [docs/tasks/client-language/spec.md](../../client-language/spec.md), "Actions, gags and output zones". 9.7 left triggers out ("Not now:
triggers"); the user, 2026-11-27, wants "aliases, actions / gags, bindings" covered well.

- `#action [>label] PATTERN={COMMANDS}` in powwow syntax (`$1`..`$9` captures, `&1` words, `^` anchor),
  `#action +label` / `-label`, `#unaction`; kept in the profile files like aliases; bounded like aliases.
- `#gag PATTERN` is shorthand for an action that keeps the line out of the Log; today's gag list becomes these.
  The Transcript keeps every line.
- `#show ZONE TEXT` and routing the matched line: `log`, `comms`, `combat`, `group`, `info`, `notice`, `banner`,
  `status`. Heard group calls become a shipped action shown in the banner zone (from `group_calls.gd`'s hearing).
- Actions never fire on the player's own echoed commands.

## Acceptance

- `#action >unlocks ^&3 unlocks the $1.=#var tmpdoor=$1` sets the variable from that line.
- A gagged line is gone from the Log and present in the Transcript.
- A routed line appears in its zone.
- An action cannot fire on text its own command produced (a loop-bound test).

## Validation

Command engine and gag smokes; a new action smoke on recorded lines; `tools/quick_gate.sh`.

## Decisions and evidence

Loop-bound acceptance added by Fable, 2026-11-27.

The user, 2026-11-28: "an #action may also send to MUME" (ADR 0156; keeping within MUME's rules is the player's
call; shipped actions only show). Contract 10 reworded.

Design calls made while building (the user may overturn them):
- powwow's manual is followed for the slots: `$n` is one word, `&n` the shortest text (at the end, the rest of the
  line); a pattern without `^` matches anywhere. Every enabled action that matches fires, in file order. An action
  keeps its line in the Log (powwow drops it); `#gag` removes it.
- `#gag` takes an optional `>label` (a powwow extension) so the Log settings can switch Gags as the old groups did;
  gags.txt's `[group]` becomes the label (group, group.2 ...), a group switched off becomes Gags written off.
- Not migrated (kept as a comment line in actions.txt): `re:` and colour-conditioned rules; `%d` became `$n` (one word),
  `{a|b}` one Gag per choice; an old rule matched to the line's end, a pattern has no end mark.
- Hit counts of Gags are kept for the session only (gags-state.json is no longer read after the migration).
- The loop bound: no action hears a line arriving while a command runs; one firing more than 10 times in 2 s is
  switched off for the session and says so. A heard line equal to one of the last 8 commands sent is their echo.
- The Gag editor stays, as an editor of `#gag` actions only (literal, `$N`, `&N`, a label; no colour or choice).
- GagList became LineRuleList, the base of the Highlights only (they keep FEAT.34's syntax and the C++ index).

## Handoff / resume

Updated: 2026-11-28
Commit: branch feat/client-actions
Implemented: `#action`/`#unaction`/`#gag`/`#ungag` in CommandEngine (actions.txt in the Core and Character
profiles, Character wins), ActionPattern (powwow syntax), hearing from MMapper.Terminal.Output (`mud`,
`simulated-output`), `#show ZONE` (OutputZones: log, comms, combat, group, info, notice, banner, status), gags.txt
migrated once (RulesMigration, marker rules-migrated-feat368), GagList/GagCommands/gag_log_smoke removed, ADR 0156.
Validation: client_actions_smoke (new, fast), gag_editor_smoke, highlight_smoke, command_engine_smoke,
saved_store_smoke, profile_creation_smoke, gag_engine_smoke, architecture_smoke, scripts_compile_smoke,
test_no_key_table; tools/quick_gate.sh.
Next action: land.
Blockers / unverified: heard group calls are still GroupCalls' own hearing (speech elements and GMCP, with the
member and call-word checks), not a shipped action file: a powwow pattern cannot say "the speaker is in my group" or
"only call words"; `#show banner` is there for a player's own action. `bubble` has no place yet (not built).
Not looked at in a running game (no capture).
