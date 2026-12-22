---
id: "FEAT.590"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
superseded_by: "FEAT.588"
closed: "2026-12-21"
---

# FEAT.590 — Player-made HUD values: #show zones for the floating tells and the fight band, and gauges
## Goal and scope

The user, 2026-12-09 (exact words): "Can he send a message to the combat looks? Can he sent a message to the where the
tells appear on the screen? or group tells appear? Can he add a notification himself? blinded mobs counter?"

Today `#show ZONE TEXT` writes to log, comms, combat, group, info, notice, banner and status (the Builtin Client
session's reading of the code). It cannot reach the floating tells (FloatingMessages, fed by MUME's tell element only)
or the 3D fight, and there is no lasting player-made value on the HUD.

Proposal (UX/UI, not agreed by the user yet):
- two more `#show` zones, `tells` (the floating messages) and `fight` (the band over the fight);
- a row of player-made gauges beside the stat corner: a name and a text or number that stays until changed or removed
  (a command like `#gauge NAME=TEXT`, the command side is the Builtin Client session's; a counter such as "blinded
  mobs" needs FEAT.545's expressions and timers).
Needs the user's yes on the places before any build.

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Superseded 2026-12-21 by FEAT.588

The user asked for one ticket of unfinished built-in commands; this is entry 4. Audit 2026-12-21, reviewed by Fable.
