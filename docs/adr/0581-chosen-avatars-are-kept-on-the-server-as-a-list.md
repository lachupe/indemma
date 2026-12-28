# 0581 — Chosen avatars are kept on the project's server as a list every joined client fetches
Status: accepted
Date: 2026-12-28   Decided by: the user (that it goes over the server); the agent (how)
Tags: data, hud, protocol, settings   Tickets: FEAT.872, FEAT.866

## Evidence
The user, 2026-12-28: "What i so not like about the tells, you see the indemma style only when the char tells it to you.
Others work automatically. Do intro tell right now, but we will need to extend it. Likely over profile data storing on
indemma server. If possible do it already".

## Context
0580 point 3 let an avatar travel only by a group tell the player clicks, with no server.

## Decision
1. With the data collection program's consent a client gives the avatar of the character being played to the project's server
   and fetches the list of all given avatars, in the game, once an hour.
2. The client takes the whole list and never asks about one name, so the server does not learn whom a player met.
3. A character's name is stored only as a hash of its lower case form. Who knows or guesses a name can check it. The list holds no time; a
   counter of changes per installation and day, for the limit, goes after two days,
   and the list comes in the order of the names. A client gives an avatar only when the player's own choice changed, never
   because the list names another: such an answer would show who is playing.
4. The newest word on a name wins, whoever gives it. A group tell heard later wins over the server, a later change on the
   server over the tell. The own character follows neither. An avatar the player's known race cannot have is not drawn.
5. Opt out takes the avatars this installation gave off the server.

## Why
A list by hashed name needs no account and tells nobody who is online or where, which MUME's rules forbid. Proof of who owns a
name would need MUME's help; the user accepts jokes with other people's looks. Somebody who already knows a name and
watches the list can see the moment its avatar is first given or changed; this is accepted, once for each choice.
The price: after somebody else claimed a name, the right avatar comes back only when its player changes it or tells the group.

## Consequences
Replaces 0580 point 3's "no server"; the tell stays for players outside the program. The page's words changed
(`FindsShare.TERMS` 4). The Worker and its migration 0005 are deployed by the user before a release that uses them.

## Sources
FEAT.872, `services/requests-worker/README.md` (Looks).
