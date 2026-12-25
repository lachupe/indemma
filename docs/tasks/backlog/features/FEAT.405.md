---
id: "FEAT.405"
kind: "feature"
status: "open"
priority: "P2"
area: "session/finds"
renamed_from: []
owner: "unassigned"
---

# FEAT.405 — Share finds: the client sends examined mobs, objects, items, look replies, exits and doors; finds.py merges them
## Goal and scope

The user, 2026-11-29: "Do we actually already have sending of the new examined items, mobs, exits, doors? Sending via
createticket". The answer was no, and then: "Yes, please" to this ticket. This is FEAT.125's stage 2 for finds, which
was planned but never wired.

Today:
- The client's FindsShare (`src/runtime/features/finds_share.gd`) sends only `#createticket` requests, through
  `queue_request()`, and only while the player is in the data collection program (FEAT.281).
- The Worker already accepts the kinds `request`, `examine`, `look` and `exit`
  (`services/requests-worker/src/index.js:22`). Only a request's payload is checked further.
- `tools/finds.py pull` counts the finds and logs them to `keep/finds/remote/records/`. It merges nothing.
- What the client learns is written only into that machine's `data/mobs/mobs.json`, `data/items/items.json` and
  `data/world/exits.json`, by ExamineCapture, the collector and MobDatabase.

Build:
1. **Client.** Every new find becomes one outbox record through FindsShare, beside the local write:
   - `examine`: a mob, object or item description;
   - `look`: a `look <dir>` reply;
   - `exit`: what an exit holds;
   - `door`: a new kind, the door's name, its direction and the room, as MUME named it, including a secret door
     found by search.
   Each record carries the key, the command, the verbatim reply, the MUME room id where known, the map hash and the
   client version, as FEAT.125's stage-1 record says. The program switch, batching, retry and backoff stay as they are.
2. **Privacy filter, before queueing.** No communication lines (tells, says, narrates, group talk ...) and no other
   characters' names in a payload. A test over captured transcripts proves it (FEAT.125 acceptance).
3. **Worker.**
   - Add the `door` kind.
   - Light payload checks per kind (key and reply present, sizes), alongside the request's.
   - A migration only if the schema needs one; the D1 table takes any kind today.
   - Deploying the Worker is the user's step (wrangler); say so in the handoff.
4. **finds.py.** `pull` merges finds into `mobs.json`, `items.json` and `exits.json`, plus doors where the map data
   keeps them. Merging is idempotent: duplicates are dropped by key and reply hash, and a longer description wins, as
   MobDatabase rules. A record is deleted on the Worker only after it is merged. The merge runs offline on the
   coordinator's machine, so the merged files land like any data change.

Not in this ticket: FEAT.125's marks for unexamined things and the Wanted list.

## Acceptance

- In the program, a hand examine of a mob, an item, a `look west` and a found secret door each give one outbox record
  of the right kind. Out of the program, nothing is queued.
- The privacy test passes over the recorded session fixtures.
- `finds.py pull` twice on the same records changes nothing the second time, and none of today's 42+ examined mobs
  is lost.
- The Worker accepts `door` and rejects a malformed find with its reason (Worker unit tests).

## Validation

A client smoke over a fake HTTP answer (as FindsShare's existing one), the privacy test, finds.py unit tests, the
Worker's tests, a dry run against `wrangler dev`, quick_gate. No bake.

## Decisions and evidence

- The user, 2026-11-29 (above): yes, share examines, looks, exits and doors.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Carried over from FEAT.203 (2026-12-21)

The dialog names what is sent: map requests, examine replies for mobs, objects and items, look <direction> replies and found exits; with each the character's name, the client version and the map's hash. It names what is never sent: tells, says, narrates, emotes, other characters' names, passwords. Confirm: one `npx wrangler deploy` was waiting on the user (the deployed Worker had 5 installs per address and no overall caps).

## Merged from FEAT.125 (2026-12-25)

This ticket now also holds what was left of FEAT.125: the mark on anything not yet examined (nameplate, room panel line, inventory) and the Wanted list of unexamined things near the player and by zone. Its full wording is in FEAT.125's record.
