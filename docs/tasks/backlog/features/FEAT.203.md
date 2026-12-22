---
id: "FEAT.203"
kind: "feature"
status: "superseded"
priority: "P2"
area: "session/data"
renamed_from: []
owner: "unassigned"
superseded_by: "FEAT.405"
closed: "2026-12-21"
---

# FEAT.203 — Sharing finds with the project: ask at first start, explain what is sent, a setting, and send examines, looks and exits too
## Request

The user, 2026-11-07, after FEAT.125 stage 2 landed (f8b356784: the Worker, `tools/finds.py`, the client's
"Share map requests", 116 shared requests filed as MAPEDIT.332–447): "Merge what we have and we'll need the following
done later:

- ask user on first startup, if he wants to participate.
- the 'ask' should explain what it is - examines results on X,Y,Z, mrequest will be sent to my server and collected
  for improvements
- allow switching it on later over settings
- add missing collected stuff sending"

## Goal and scope

Every player decides once, at first start, whether to help the project, knowing what that sends; the choice can be
changed later; and everything FEAT.125 plans to collect is sent, not only map requests.

- **First-start question.** On the first start of an install that has never answered (no `asked` in
  `user://share/install.cfg`), one short dialog asks whether to share. It names what is sent: map requests (`mrequest`:
  the words and the rooms they name), examine replies for mobs, objects and items, `look <direction>` replies and found
  exits; with each, the character's name, the client version and the map's hash. It names what is never sent:
  tells, says, narrates, emotes, other characters' names, passwords. It says where it goes (the project's server,
  collected and reviewed before anything changes the map or the databases). Two answers, Share and Not now, neither
  preselected as a trap; the answer is kept and the question is not asked again. Follows the restrained-text rules
  (docs/decisions/current-project-decisions.md); no play-mode tooltip.
- **Setting.** Settings › Data and logs › the switch (today "Share map requests", FindsShare.MENU_WORDS) becomes "Share
  what I find", the same switch the dialog sets; it can be turned on or off at any time.
- **The missing senders.** FEAT.125 stage 1's finds records (examine, look, exit: kind, key, command, verbatim reply,
  date, client version, room id, install id) go into the same outbox as map requests (`FindsShare`, one record per
  find, the Worker's kinds `examine`, `look`, `exit`), filtered by the privacy rule before they are written. Builds on
  stage 1's writer (FEAT.125), which is not built yet; the two can be done together.
- **Fetch side.** `tools/finds.py` keeps finds in `records/<date>.jsonl` today; it grows the merge into the databases
  (FEAT.125: identical report from two installs is trusted, a single one waits for review).
- `world_key` (the world pack's bake key) is filled in, not sent empty.
- Owned paths: `src/runtime/features/finds_share.gd`, a first-start dialog under `src/runtime/hud/`, the finds writer
  (FEAT.125 stage 1), `tools/finds.py`, `tests/finds_share_smoke.gd`, `tests/menu_smoke.gd`.

## Acceptance

- A fresh install (empty user folder) shows the question once; after either answer it never shows again; the answer
  is the switch's state.
- The question's text names the kinds sent (map requests, examines of mobs, objects and items, looks, exits), the
  extra fields (character, client version, map hash), what is never sent, and that it goes to the project's server
  for review.
- The switch in Settings › Data and logs changes the same state; with it off, nothing is written to the outbox and
  nothing leaves the machine.
- With it on, a hand examine of a mob, an object and an item, a `look <dir>` and an exit find each arrive at the Worker
  as one record of their kind, and `tools/finds.py pull` keeps them.
- A shared record never contains communication or other characters' names (a test over captured transcripts:
  FEAT.125 Acceptance).

## Validation

`tests/finds_share_smoke.gd` grown for the question's state and the new kinds; `tests/menu_smoke.gd` for the renamed
entry; the privacy test; `tests/test_finds_pull.py`; then one live check against the deployed Worker (with the user's
word: it uses the admin token).

## Decisions and evidence

- FEAT.125 stage 2 (landed f8b356784) built the Worker (`services/requests-worker/`, deployed at
  mume3d-finds.mume3d.workers.dev), the review gate (`finds.py review/accept/reject`: the user, 2026-11-07, "I would
  like the mapedits to go through your control first") and the opt-in for map requests only.
- Waiting on the user, separate from this ticket: one `npx wrangler deploy` from `services/requests-worker/` puts the
  overall caps live (the deployed Worker still has 5 installs per address and no overall caps).
- Open for later: someone pulls and reviews regularly (a scheduled job or a push from the Worker; FEAT.125 notes).

## Handoff / resume

Updated: 2026-11-07 CET
Commit: none yet
Implemented: nothing; the ticket only
Validation: none
Next action: build FEAT.125 stage 1's finds writer, then the question, the setting and the senders here
Blockers / unverified: none

## Superseded 2026-12-21 by FEAT.405

Three of the four asks landed as FEAT.281; the senders are FEAT.405. Audit 2026-12-21, reviewed by Fable.
