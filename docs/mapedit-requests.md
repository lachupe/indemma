# File mapedit requests from the client

How requests are filed, sent and taken in. For players, see
[Reporting a problem](current/player-guide.md#reporting-a-problem).

In the client's normal command input, type:

```text
#createticket Move this room closer to the entrance
#createticket The door north of here is drawn on the wrong side
```

This is a client command (`#createticket`, was `mrequest` until FEAT.364): a bug or a request, triaged later. It
needs a loaded map. It files the description and context without changing geometry. It uses the viewed room, then
the player's current room if the viewed room is unavailable; a request about several rooms says so in its words. During
Discovery it refuses context for rooms that have not been entered. Descriptions
must contain text and fit within 4096 characters.

The saved JSON includes the original description, stable room keys and map IDs,
map source/hash, grid cells, authored geometry, displayed positions/frames,
selected space and current/viewed rooms. It is a snapshot: the processor checks
those keys and the source against the current map before applying an edit. A
request for an entire space should describe that explicitly; a selected space
does not silently expand to all its rooms.

## Where a request goes

A request goes only to the Indemma project's Worker (`services/requests-worker/`, FEAT.280); nothing is written on
the machine but the client's upload queue (`user://share/outbox/`), which keeps it until the upload succeeds, also
offline and over a restart. The console says what became of it: queued, then sent, refused with the server's reason,
or not sent yet. Only players in the data collection program send (FEAT.281): the client offers the program once to
everyone not in it, and Settings › Profiles & Data › Data collection program… opens it again with Join or Opt out. A `#createticket` from a
player not in it offers the program; Join sends the request, Not now drops it, said so. Requests do not launch agents
or modify tracked tickets.

## A picture of the screen (FEAT.363, FEAT.686)

A request may carry a picture of what the player saw. On `#createticket`, the client asks once per request "Add a picture
of your screen to the request?" with Yes, No, Always and Never; Always and Never are kept (in `user://share/install.cfg`)
and changed in Settings › Profiles & Data › Picture with map requests (Ask each time, Always, Never). The picture is taken
as the command is typed, before the question is drawn, and is the whole screen exactly as the player saw it: the root
viewport's last drawn frame, HUD windows, chat and log text included, since many reports are about the HUD (the user,
2026-12-20, FEAT.686; this replaces FEAT.363's 3D-view-only picture). The question says the picture shows the player's
windows and chat (the grab:
`src/runtime/features/request_picture.gd`). It is lossy WebP, at most 1920 px wide, aimed at 300 KB and never over
1 MB (quality lowered first, then the size). The record says a picture goes with it (`payload.picture`: size, and the
camera's position, compass heading and downward look). The picture waits beside its record in the outbox
(`<id>.webp64`, base64 text written through AtomicFile); once the Worker took the record it is uploaded on its own (`PUT /v1/pictures/<id>`) and leaves the
outbox only when that succeeds, or when the Worker no longer has the request. Requests held while the player is out of
the data collection program go without a picture.

The picture is an input of intake, not a record (the user, 2026-11-27). The Worker keeps it in R2 until its record is
filed or rejected, then deletes both. `tools/finds.py pull` downloads the pictures of the requests waiting to
`<storage>/request-shots/` (`tools/store_paths.py storage`; never git, never keep/) only on the machine that is its
own test host (`TEST_HOST` empty: the Arch desktop), and deletes pictures there older than 30 days. `accept --write`
reads each picture with `tools/request_picture_reader.py` (Claude Haiku 5.5 through `tools/claude_batch.py`'s key and
request shape, a live call on the user's credit, a fraction of a cent a picture) together with the request's words and
captured context, and writes `## What the picture shows` into the ticket: the view, what is drawn by side, what looks
wrong against the request, which rooms it points at. A request with a picture is filed only where its picture can be
read, and nothing is filed when a reading fails. The ticket names no picture file; nothing downstream (workers,
`verify_tickets`) needs one. A picture the user pastes into a session follows the same rule: the ticket carries the
description, not the picture.

### Deploy (the user's steps; Claude does none of them)

In `services/requests-worker/`, once:

```sh
npx wrangler r2 bucket create mume3d-request-pictures       # the bucket wrangler.toml binds as PICTURES
npx wrangler d1 migrations apply mume3d-finds --remote      # 0002_pictures.sql: the records' picture column
npx wrangler deploy                                         # the picture routes
```

Until the Worker is deployed with the bucket, an upload answers 404 and the client drops the picture (said in the
console); the request itself goes as before. Free-tier headroom: R2 keeps 10 GB free (about 40,000 pictures), and a
picture lives only until its request is processed.

Caps (wrangler vars, `services/requests-worker/wrangler.toml`): `MAX_PICTURE_BYTES` (default 8 GB = 8589934592, the
stored pictures together) and `MAX_PICTURES_PER_DAY` (default 1000, all installs together). Past either, `PUT
/v1/pictures/<id>` answers 507 and the client drops that picture without retrying (like 413/415); the request record is
never refused because of these caps. Expiry of anything left behind, once, by hand (R2 lifecycle, 30 days):

```
npx wrangler r2 bucket lifecycle add mume3d-request-pictures expire-30d --expire-days 30
```

After changing the Worker or its vars, run `npx wrangler deploy` again in `services/requests-worker`.

## Intake: the Worker is the one queue

`tools/finds.py` (FEAT.279) reads the Worker from any checkout with main's tickets:

```sh
python3 tools/finds.py pull                      # store finds; delete requests already filed; count what waits
python3 tools/finds.py review                    # the requests waiting, with their rooms and words
python3 tools/finds.py accept ID,ID              # preview the MAPEDIT tickets
python3 tools/finds.py accept ID,ID --write      # file them, then delete them on the Worker
python3 tools/finds.py reject ID,ID --reason=... # delete them on the Worker, with why
```

A request is deleted on the Worker only after its ticket file exists, so a failed write keeps it and a retry is safe;
one already filed on another machine (its `request_id` in a committed ticket) is deleted by the next pull. No machine
keeps a cursor or verdicts: every machine sees the same queue. Each processed record is kept once, with its verdict,
in `<keep>/finds/remote/records/` as evidence. Ticket writing (`tools/mapedit_inbox.py`, a library) skips identities
already recorded, fails on malformed or conflicting input before writing, and repairs interrupted indexes on retry.
One integration processor allocates IDs; branch-local numbers are not global reservations.

Imported requests start as P1 open mapedit tickets with captured context. The
processor may adjust priority, clarify intent and group compatible requests
using [the batch workflow](agent-workflow.md#small-map-edits-in-batches). Filing a
small request needs no separate design document or test run. Applying a batch
gets one deduplicated union of focused checks, one quick gate and one landing;
keep each ticket's provenance, undo and visual result separate. Separate complex
changes, incompatible requests, new heuristics/contracts and rebakes.

## Verification

`mapedit_request_smoke` uses three synthetic rooms to cover room selection, Discovery, the hand-off to the sender and
local command routing; `finds_share_smoke` covers the outbox, the Worker's answers and the program (offered once,
Join, Leave, held requests). `tests/test_finds_pull.py` covers the queue against a fake Worker (delete after filing,
a failed write deletes nothing, rejects, requests filed elsewhere) and forbids a local inbox anywhere in the tree;
`tests/test_mapedit_inbox.py` covers ticket identity, context, invalid requests, retry and generated indexes.
`request_picture_smoke` covers the picture (encoding sizes, a grab that holds only a camera of the game's 3D world, Yes /
No / Always / Never, the outbox and its upload); the Worker's tests cover the picture route (its own size cap, WebP
only, only the install's own request, deleted with the record); `tests/test_finds_pull.py`'s Pictures cases cover the
download only where pictures are kept, the 30-day sweep and the reading into the ticket with a stubbed model call.
None needs the full world map or the live Worker.
