---
id: "FIX.2400"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "mume-c9"
verification: {"scenario": "An examined creature is filed and sent with its description alone and its equipment apart; meeting a creature, a new room, room line or flag queues nothing"}
topic_plan: "self"
fast_check: "A smoke on the filing and the outbox; tests/test_finds_updates.py for old clients' records"
deep_check: "Landing gate"
stage: "handed-over"
branch: "fix/2400-play-data-1230@6bfca1af72"
worktree: "mume3d-fix2400-1230"
stage_note: "gate running"
assignment: {"session": "70cfa538-d356-51e6-ba1b-d249785ce418", "name": "mume-c9", "machine": "archalpha", "worktree": "mume3d-fix2400-1230", "branch": "fix/2400-play-data-1230@6bfca1af72", "started": "2026-12-30T14:07:59Z"}
implementers: ["70cfa538-d356-51e6-ba1b-d249785ce418", "Income sorting station", "mume-c9"]
review: {"reviewer": "independent Opus reviewer (read only)", "day": "2026-12-30", "sha": "269714e7ec72", "verdict": "land", "check": ["mobs_smoke"], "source": "storage/intake-1230/review-2400.md", "topic": {}, "recorded_by": "70cfa538-d356-51e6-ba1b-d249785ce418"}
---

# FIX.2400 — Play data: a creature's description is filed without its condition and equipment, and sightings and flags stay on the player's machine

## Goal and scope

Request: the user, 2026-12-30, in chat, on reviewing pushed play data:

> why do we log something like that?
> * sources.seen.room: ["Angdil the elven smith is here, fashioning exquisite armour and weaponry."]
> This is a normal or may be not so normal, but stil ljust mob in a room. Not an examine
> Also, why do we log where we SAW the mob at all. I mean, log it on the players machine, but this is not critical. Do not send it to the remote server.

> The description also picks everything with it. There is a description, then there is condition, and it might be different line.
> There there is this is using line and his equipment. May be this line never comes. We need to only store the description and
> equipment is stored separately. So, we need to extract description from all the lines below. Which are variative.

> * sources.seen.flags: ["hidden"]
> Also this is very dynamic no need to push updates every time for this flag

> * sources.seen.flags: ["opponent"]
> And this might be side dependent

On the object record of "A graceful and slender tree grows here." (its description, line and rooms):

> This is a much more important info, we may use it

Outcome:
1. An examine reply is split once, where it is filed: the description; the condition line, not kept; the equipment, kept as its own field.
2. `sources.seen` (rooms, room lines, flags, labels, names, first day) stays on the player's machine and never enters an update.
   A change in it alone queues nothing.
3. Older clients keep sending the old shape: tools/finds_updates.py drops their sightings and splits their descriptions by the same rule.
4. The shipped data/mobs/mobs.json is cleaned by the same rule.
5. An object's reply loses what lies on it or fills it ("On the oak table (here):" and all after it, "It is full of a clear liquid."),
   as "In ... (here):" is cut already (src/runtime/session/thing_words.gd, and its twin in tools/finds_updates.py). Nothing left: nothing filed.

The user, 2026-12-30, on starting the work: "start a worker to implement the fixes. So that users stop sending and logging such changes".
Changing flags (hidden, opponent and the like) are therefore not recorded at all, unless a reader of the local record needs them.

Unchanged: a room object is still sent with its line, description and rooms. Exits are not in this ticket.

## Acceptance

- An examine with equipment, one without it, and one with another condition ("is in very bad shape", "seems unwearied and is in ...")
  each give the description alone; the equipment, where there is some, stands apart.
- A description whose own prose holds words like "looks" or "is in" keeps every line.
- A reply with no condition line is not filed as a creature's description.
- A reply that describes another creature than the one filed is not filed under it (`examine man` answered by the innkeeper).
- Meeting a creature, in a new room, with a new line or a new flag, queues no update; the local record of names, lines and rooms still grows.
- Examining a table with mugs on it files no description made of its contents.
- No shipped description holds a condition or an equipment line.

## Validation

A smoke on the filing and the outbox; tests/test_finds_updates.py for old clients' records.

## Facts found (2026-12-30, main 67464d597f)

- src/runtime/session/mob_database.gd: record_examined() keeps the whole reply; own_entry() puts seen and examined into every update,
  so a new sighting alone sends the creature again.
- Of 1233 creature updates ever received, 638 held no examine at all, only a sighting (or a model beside it).
- 102 distinct examine texts were received. 98 have exactly this shape: description, one condition line directly before
  "X is using:" (70) or at the end (28). The other 4 are no examine replies: a passing line, a drawing, a spell line, a refusal.
- 64 of the 65 shipped descriptions hold a condition line, 38 an equipment list.
- src/runtime/hud/examine_popup.gd already splits a reply for its window (is using, condition words). One splitter must serve both.
  AGENTS.md puts MUME text parsing in the shared C++ libraries: decide in refinement where the one splitter lives.
- No bake code names data/mobs/mobs.json, so no rebake is expected; confirm before hand-over.

## Decided for this ticket

- `sources.seen.keeper` (who is a shopkeeper or guildmaster in which room) is still sent, alone, and only when it changes. The session's
  recommendation; the user was asked twice on 2026-12-30 and has not answered. It must be easy to switch off.
- One splitter in GDScript, beside ThingWords, serves the filing and the examine window (the session, 2026-12-30: ThingWords already does this
  for things; the shared C++ libraries are not touched here).

## Review 2026-12-30

Independent review of d31e19bfc2: hold. Split records are split again on load, a bad old examine hides the shipped one, an unlisted condition wording loses the examine, a reply can be rejected wrongly. Round two also takes the wear words out of the equipment, and stops an update for changed clothes alone. Findings: storage/intake-1230/review-2400.md

## Independent review 2026-12-30 · 269714e7ec72 · independent Opus reviewer (read only)

- reviewer: independent Opus reviewer (read only)
- day: 2026-12-30
- sha: 269714e7ec72
- verdict: land
- check: mobs_smoke
- source: storage/intake-1230/review-2400.md
- recorded_by: 70cfa538-d356-51e6-ba1b-d249785ce418

## Decision 2026-12-30: roles stay

The user, 2026-12-30, in chat, asked whether players' clients should go on sending that a creature is a shopkeeper or guildmaster and in which room: "Yes". This is how the branch behaves already; no change needed.
