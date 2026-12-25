---
id: "FEAT.310"
kind: "feature"
status: "done"
priority: "P2"
area: "session/data"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted release list and the two finds tickets)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.310 — Collect everything examined, diff against the local database, send the differences at session end
## Request

The user, 2026-11-17: "collect exits, examined objects, examined doors, chests, mobs, equipment - anything examined,
collect, compare to local database. in case of difference, bulk send at the end to the collection worker. May be in
chunks, may be typed. Are there message size limits? Show a progress bar when closing and sending, if the size is big.
Add details description of ALL things we collect to the program participation agreement. We will do this later."

Parked on the user's word ("We will do this later").

## Goal and scope

Builds on FEAT.125 (finds), FEAT.280 (requests to the Worker) and FEAT.281 (the data collection program); same switch,
same outbox (`src/runtime/features/finds_share.gd`), same Worker (`services/requests-worker/`).

- **Collect during play** everything the player learns by looking: exits (and `look <dir>` replies), examined
  objects, doors, chests and other containers, mobs, equipment and items (worn, carried, on the ground), and anything
  else that answers an `examine` or `look`. One collector, typed records (one record kind per thing kind).
- **Compare to the local database** the client ships with (`data/mobs/mobs.json`, `data/items/items.json`,
  `data/world/exits.json` and their kin). Only a difference is kept: a thing not in the database, or one whose reply
  differs from the stored one. Identical finds are dropped on the machine and never sent.
- **Send in bulk at the end** of the session (on quit or disconnect), in chunks that fit the Worker's limits, typed by
  kind. Sending stays inside the program: nothing leaves an install that has not joined.
- **Progress bar on close** when the pending upload is big (more than one chunk, or above a size threshold to be set):
  the client shows how much is sent and lets the player wait or leave the rest for the next start (the outbox already
  keeps unsent records).
- **The program's text** (`src/runtime/hud/data_program_dialog.gd`, FEAT.281; the wording is the user's to approve)
  lists in detail ALL the things collected: each kind above, what of it is kept (the reply text, room id, key), and
  what is never sent (communication, passwords, other characters' names), as the program already promises.

## Size limits today (answer to the user's question)

From `services/requests-worker/src/index.js`, 2026-11-17:

- one upload: at most 256 KB (`MAX_BODY`) and at most 25 records (`MAX_BATCH`);
- one record's payload: at most 16 KB of JSON (`MAX_PAYLOAD`); a request's description at most 4096 characters;
- more than 3 web links in one record is refused as spam;
- the Worker accepts only the kinds `request`, `examine`, `look`, `exit` (`KINDS`): new typed kinds (door, container,
  mob, item, equipment) need the Worker's `KINDS` and `checkRecord` extended, or they fit under `examine` with a
  sub-kind in the payload (a design choice for this ticket);
- Cloudflare's own request limit (100 MB on the free plan) is far above these, so the 256 KB/25-record chunk is the
  real limit: a big session goes as many chunks, which the outbox already batches (`FindsShare.BATCH = 25`).

## Acceptance

- After a session, only finds that differ from the shipped database are in the outbox; identical ones are not.
- On quit with a large outbox, a progress bar shows the chunks sent; quitting early keeps the rest for the next start.
- Every chunk respects the Worker's limits; no record is refused for size.
- The program dialog lists every kind collected, and the user has approved its wording.

## Validation

Unit tests of the diff (same, changed, new) and the chunking (records and bytes per upload); the Worker's tests
(`services/requests-worker/test/`) for any new kind; quick_gate.

## Decisions and evidence

- Open: new Worker kinds versus `examine` with a sub-kind; the progress bar's threshold.

## Handoff / resume

Updated: 2026-11-17
Commit: none (ticket only)
Implemented: nothing; ticket filed
Validation: none
Next action: none until the user takes it up
Blockers / unverified: parked by the user

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted release list and the two finds tickets). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
