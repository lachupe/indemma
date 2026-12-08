---
id: "FIX.831"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "6892878c8527 2026-12-03"
asked_user: "2026-12-08 6892878c8527 58cff244bf470027 the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
branch: "fix/riding-players"
---

# FIX.831 — Riding players are not drawn on their mounts: MUME says who rides only in the room line ("ridden by you"), never a riding field
## Goal and scope

The user, 2026-12-03: "And riding needs to be fixed - we should be able to render riding players"; earlier, a
#createticket in Market Square (MAPEDIT.1356): "riding a horse does not work. i am riding this pack horse".

A player riding (the player's own character, and other players seen riding) is drawn seated on the mount's saddle in
the ride pose, the mount carries the rider through its moves, and getting off stands the rider on its feet. The
drawing side existed (RoomOccupants.sync_pairs()/seat_player(), BodySaddle, FIX.608's saddle finder); the reader fed
it nothing live: RoomChars.mount_link() read only Room.Chars `riding`/`driving` fields, and MUME never sends them.
MUME says who rides only in the room line Room.Chars carries as `desc`: the mount's "A pack horse is standing here,
ridden by you." / "..., ridden by *an Orc*." and the rider's "*an Orc* is here, riding a hungry warg.".
Owned: `src/runtime/session/room_chars.gd` (mount_word(), linked_all(), mount_pairs(), MOUNT_FIELDS).

Fact and owner: new: figure.mount (RoomChars.mount_pairs)

## Acceptance

- MUME's live frames for the own pack horse (desc only, position "standing") seat the player on it at the saddle's
  height; a step moves the pair; the line without a rider puts the player on their feet where the horse stood.
- Another player's pair from the two room lines (rider's ", riding X", mount's ", ridden by X") is seated; a lookalike
  on foot is not; labels "(my)" and a ", fighting ..." clause do not break the match.
- The `riding`/`driving` fields, if MUME ever sends them, are still read first.

## Validation

`tests/riding_smoke.gd` (mume_words_checks: the live frames of 2026-12-03); `tools/quick_gate.sh` before hand-over.
Live: ride the pack horse in Fornost and look; another player riding in GMCP has not been seen (the shape is taken
from the text logs' room lines).

## Decisions and evidence

Evidence: the user's own live capture on the test machine (Indemma userdata captures/live/all-2026-12-03-004136.log,
the ride of MAPEDIT.1356): `Char.Vitals {"ride":true}` then `Room.Chars.Update {"desc":"A pack horse is standing here,
ridden by you.","id":2}`; on "lead" `{"ride":false}` and the desc without "ridden by". No `"riding":` field in any of
the 161 live captures. Text logs (keep/mume-logs) give the other-player lines. Notes: storage/riding/NOTES.md.

## Live evidence 2026-12-03

Live test 2026-12-03 10:14-10:19 CET, Idwar online on Indemma's main of that morning through the sandbox MMapper (release build session).
NOT TESTED: Idwar has 0 gold (his equipment was confiscated at the last rent: "Your rent was two copper, but you had no money."), so no horse could be ridden. Needs money for a pack horse in Fornost, or the user. Stays at shots.

## Handoff / resume

Updated: 2026-12-03 (Europe/Berlin)
Commit: fix/riding-players
Implemented: see Goal and scope.
Validation: see Validation.
Next action: coordinator lands fix/riding-players; a live look riding the pack horse.
Blockers / unverified: another player's riding in GMCP never captured; the ride pose's look on the pack horse body.

## Retake 2026-12-03

The verifier could not answer from the pictures (tools/verify_tickets.py apply): No room and no pictures: riding is a live client behaviour (MUME's 'ridden by' room line feeding the mount pairing), which an off-screen still of a stored room cannot show.
Missing view: Live capture: in room 3885 (Market Square), mount the pack horse and shoot at play eye height from the side, showing the own character seated in the saddle, then one moving step and one after dismount; plus another player seen riding if available.

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no room picture can show this: the off-screen still of 3885 (Market Square, daylight) has the player standing on foot beside the Pack horse (3885-close x545-610 y370-480), because no live 'ridden by you' line feeds a stored room. Riding is live client behaviour.
Missing view: Live capture in 3885: mount the pack horse and shoot from the side at play eye height with the own character seated in the saddle, then one move and one dismount; plus another player seen riding. Or prove RoomChars.mount_pairs() on the 'ridden by you' / 'riding a ...' desc lines
