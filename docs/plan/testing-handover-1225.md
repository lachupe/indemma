---
status: current
checked: 2026-12-25
---
# Testing: handover, 2026-12-25

[The track and its roadmap](testing-track.md). Session "Online testing", handing over to another session.

The user, 2026-12-25: "Keep testing, start workers either opus or sonnet for fixes".

## Done

Round 1 (2026-12-24): FIX.1639 and FIX.1643-1648, on main.

Round 2 (2026-12-25, stand-in MUME at 1280x720), all reviewed and on main:

| Ticket | What was wrong | Landed |
|---|---|---|
| FIX.1716 | shop, guild and trophy windows said "Asking..." after the request had ended | 4ad461bd17 |
| FIX.1717 | MUME's bare prompt shown as part of a reader or tracking reply | 4ad461bd17 |
| FIX.1720 | on a first play "Save & Enter World" returned to the character list; the play was refused in silence | eea62ef165 |
| FIX.1721 | a long message on the line above the bottom bars ran over the Log | eea62ef165 |

FIX.1720 changed one behaviour: a double click on a character before the world is ready holds the play and says so, where
it refused; choosing anything else drops it with a message.

Seen working: the room header after a reconnect (FIX.1647), the guild window right after Info (FIX.1645), key names in
Settings (FIX.1648), the message line (FIX.1643), rent and log off through the Inn window, Keymap, a saved binding after
reopening.

## Not verified

- FIX.1716, 1717 and 1720 were not replayed on the stand-in after landing; 1721 was seen on screen on its branch only.
- The stand-in has no teacher and no shop, so those windows were seen only with nothing to show.
- The tickets FIX.1716-1721 still hold the template text under Goal and Acceptance.

## Next

1. Confirm on the stand-in or in a smoke, and file if real (read in code, never reproduced):
   - the guild window may show the last teacher's table for a new teacher that gives none;
   - group calls are centred against the whole screen and may reach the Log (`src/runtime/hud/group_calls.gd`);
   - a play queued behind a paging character list may still be refused in silence (`send_waiting`).
2. Roadmap steps 2 (Trading and News with real content), 3 and 4.

Nothing is in progress; no worker, play server, branch or worktree of this session is left. Notes and two pictures:
`<storage>/play-testing-1225/`; round 1: `<storage>/play-testing-1224/findings.md`.

## Traps

- `press` reaches buttons under a modal dialog. Look at a picture before pressing, or the flow you test is not a player's.
- `connect` after a dropped link leaves the client on the start screen; press "Play online" as a player does.
- `key` types nothing into the multi-line command editor, and `type` fills one-line fields only.
- A play client needs about 14 GB of the machine's Godot budget and can wait 15 minutes or more for it; run `do "ready ..."`
  in the background.
- The windows plan needs a wait of 30 s after entry: the inventory is read about 11 s in, by design (FIX.714).
- Before picking up a ticket, check its owner.
