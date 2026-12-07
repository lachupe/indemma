---
id: "FEAT.462"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "cfce085d5558 2026-12-03"
stage: "shots"
stage_note: "landed 2026-12-03; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.462 — Collector modes Disabled, Developer, Careful (shunned after a fight), per-kind switches, its state on the top-bar pill
## Goal and scope

The user, 2026-12-02 (exact words):
> 2 small feature requests. clicking on capture turns it off.
> Capture has state (should show above)
> * developer (dangerous, doesn't care, just spams commands when it wants)
> * careful, turns itself off in combat, turns back on if no fight for 1-2 minutes
> * shunned for X minutes
> * disabled
> The mode developer or careful should be selectable in the menu,
> there should also be options:
> * examine exits automaticaly
> * examine doors automatically
> * examine mobs automatically
> * examine items and objects automatically
> * something else?
> Players should be able to turn it on and off each
> Plus the mode should be selectable: Disabled, Developer, Careful.
> Shunned happens automatically, if fight happens
> disabled is when user disables it by clicking above or clickin in menu.

The collector (src/runtime/features/collector.gd, "capture" on the top bar) today is on/off only (`collect on|off`,
Developer › Collect descriptions). Wanted:
- Modes Disabled, Developer, Careful, chosen in the menu. Developer: today's behaviour (looks whenever its own pacing
  allows). Careful: stops at once when a fight starts and is "shunned" until no fight for 1-2 minutes, then resumes by
  itself. Disabled: the player's choice (click on the pill or the menu); nothing goes out.
- The top-bar pill shows the state: Developer, Careful, Shunned (with the minutes left), Disabled. A click switches it
  off (Disabled); a click on Disabled turns the last mode back on.
- Per-kind switches, each on or off: exits, doors, mobs, items and objects. Doors are split from exits (today one
  gatherer looks at every exit, doors included).

Fact and owner: the collector's mode and switches: one owner (the collector's settings, kept like today's on/off choice);
the pill and menu only read and set it.

## Acceptance

- The four states show on the pill; a click on an active mode gives Disabled, a click on Disabled the last mode.
- In Careful, no look goes out from a fight's first line until 1-2 minutes after its last; the pill counts down.
- Each per-kind switch stops exactly its kind; doors and exits apart.
- The choice survives a restart.

## Validation

Client smokes for the changed HUD/menu parts in quick_gate; the user's look on a live session (online play).

## Decisions and evidence

- "something else?": the gatherers today cover exits (doors among them), mobs, objects in the room and the character's
  items; nothing else is examined. Proposed answer to the user: no other kind for now.
- Shunned length: 90 s after the last fight line unless the user says otherwise (the user: "1-2 minutes").
- The top-bar "capture" mark the user clicks today is LiveCapture's ("● capture", records what MUME sends, sends
  nothing, shown only with the Developer menu on); the collector had no mark. Worker's call (2026-12-02): the collector
  gets its own pill in the same top row, "examine: Careful" etc., shown to every player; the capture mark is left as
  it is. Open for the user: merge the two, or rename the capture mark.
- Menu: Game › Examine automatically (the three modes, then the four switches), for every player; Developer › Collect
  descriptions is gone. An old settings file's collect on reads as Careful, off as Disabled. A new profile is Careful.

## Handoff / resume

Updated: 2026-12-02 CET
Commit: none
Implemented: none
Validation: none
Next action: build in a client worktree (one slice); the user's look online
Commit: branch feat/collector-modes-462
Implemented: Collector owns mode/last/kinds (set_mode, toggle, set_kind, settings, restore), Careful shunning on
  fighting() for SHUN_SECONDS 90, doors apart from exits (door_exits), CollectorPill, Game › Examine automatically,
  `collect on|off|developer|careful`; old enabled/set_enabled/toggled deleted; facts row collector.mode
Validation: collector_smoke (mode_checks: driven clock), menu_smoke, mob_gatherer_smoke; quick_gate
Next action: land; the user's look online (pill, menu, a fight in Careful)
Blockers / unverified: none

## Retake 2026-12-03

The verifier could not answer from the pictures (tools/verify_tickets.py apply): No pictures: a UI feature with no room; nothing shows the top-bar collector pill states or the Game menu with the mode choice and per-kind switches.
Missing view: no room: live UI capture of the top bar pill in Developer, Careful, Shunned (minutes left) and Disabled, plus the Game menu open showing the mode choice and the switches exits, doors, mobs, items and objects

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture at all: the top-bar pill states and the menu's mode choice and per-kind switches are not shown
Missing view: not a room picture: live UI capture of the top-bar pill in Developer, Careful, Shunned (minutes left) and Disabled, a click on it switching to Disabled and back, and the Game menu open with the mode choice and the switches exits, doors, mobs, items and objects
