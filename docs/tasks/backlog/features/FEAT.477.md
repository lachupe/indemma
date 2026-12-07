---
id: "FEAT.477"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "c051a6d5e483 2026-12-03"
stage: "shots"
branch: "feat/avatar-state"
stage_note: "landed 2026-12-03; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.477 — Avatar state first in each status row: standing, fighting (red), resting, sleeping, incap, dead
## Goal and scope

The user, 2026-12-03 (exact words): "We have "state" of player in gmcp group manager? Lets add a state as the very
first status in each avatars notification
standring, fighting, resting, sleeping, incap, dead (just died, up to at least a 1-2 minutes ago)
So this fighting status has to be red and this together with the probably reddish highlight in the room info will
show, that you are being attacked."

Each avatar's state (standing, fighting, riding, resting, sleeping, incap, dead) is the first item of its status row: the player's (leading the effects' row under the bars,
UnitFrame) and every group member's (after the name, GroupFrames). Six states from MUME's position word
(Char.Vitals, Group.*), the fight (an opponent; a member's figure fighting or fought in Room.Chars) and a death seen
(Char.Vitals or Group `dead`, MMapper.Combat.Event `death`), held 90 s.

Fact and owner: new: avatar.state, owner src/runtime/session/avatar_state.gd:state

## Acceptance

- The first item of the player's row and of each member's is the state; fighting in the palette's `danger` (bold),
  incap `warning`, dead `off`, standing, resting and sleeping `text_dim`.
- "dead" stands at least 90 s after the death is seen, then MUME's word again.

## Validation

tests/avatar_state_smoke.gd; tools/quick_gate.sh. A look at the frames in play is the verifier's.

## Decisions and evidence

- Mapping and its sources: AvatarState.WORDS (MMapper mmapper2character.h positions, recorded Room.Chars frames in the
  smokes, MUME's lines in data/ui/action_rules.json helpless.*). Sitting reads as resting, riding as standing.
- Riding is its own state (the user, 2026-12-03, on "riding counts as standing": "Riding may be riding - do we have
  this stte in gmcp?"): the player's Char.Vitals `ride`, a member's Room.Chars mount link (RoomChars.mount_of(), FIX.831)
  while in the player's room; MMapper's position list has none, so elsewhere a member's MUME word stands. Calm colour.
- Precedence: dead > incap > fighting > riding > sleeping > resting > standing (attacked asleep or mounted shows red).
- The room info panel already marks an attacker red (InfoBar.person_row: name and "fighting you" in `danger`, sorted
  first, pulsing on each hit), so no ticket for it.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture at all: no status row with the avatar state first (standing, red fighting, resting, sleeping, incap, dead) is shown
Missing view: not a room picture: HUD capture of the player's frame effects row and the group frames, each row led by its state, with one avatar in red 'fighting' beside the room info's fight highlight
