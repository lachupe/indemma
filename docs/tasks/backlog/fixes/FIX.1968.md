---
id: "FIX.1968"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1544"]
owner: "unassigned"
request_id: "d9130612349efa30fb473a16515a59cf"
requested_at: "2026-12-26T21:42:51Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
implementers: ["log lines side session"]
landed: "4da6309c20de 2026-12-27"
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "opus", "day": "2026-12-27", "sha": "6acf2a7343", "verdict": "land", "check": ["indemma-libs:TestLogRules"], "remaining": "land indemma-libs fix/log-wrapped-comm-1968 (b80974a) and rebuild the native library before the game branch", "source": "reviewer's report to the builder session, 2026-12-27: verdicts carry over to this change once config_include_smoke passes, which the landing gate at 6acf2a7343 shows", "topic": {}, "recorded_by": "143f6183-800b-4681-aee6-b333f9882fff", "landed": "4da6309c20de 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1968 — output of gandalfs says is broken in several lines in log

## Request and captured context

```json
{
  "context": {
    "current_room": "123232",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "123232"
  },
  "created_at": "2026-12-26T21:42:51Z",
  "description": "output of gandalfs says is broken in several lines in log",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 200520,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1232,
        15.79,
        222.65
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "d9130612349efa30fb473a16515a59cf",
  "rooms": [
    {
      "authored": {
        "centre": [
          103,
          -49
        ],
        "frame": "space:cosy-inn",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-tower-hills",
        "position": [
          103,
          -48,
          0
        ]
      },
      "key": "mume:4831075",
      "map_id": "123232",
      "mmapper_cell": [
        103,
        -49,
        0
      ],
      "name": "Cosy Room"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-26T21:42:57.723Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0, north up on the map) from a high vantage, tilted down about 46 degrees with a 40-degree field of view. It is aimed at the Cosy Room (#123232), which is the viewed and current room. The player, Bimbarin, is not clearly visible as a separate figure.

**What is drawn:**
- **Ground:** Grey-tan cobblestone or flagstone covers the whole floor, with a slightly darker band near the bottom edge.
- **North wall (far, top):** Whitewashed plaster with dark timber framing and a wide central opening. A wooden door post stands on the left side of the opening. This matches the "N (door)" exit label.
- **East and west walls (left and right of the view):** Tall whitewashed walls with dark oak framing. The left wall has a diamond-leaded glass window. The right wall shows plain plaster and beams.
- **Props and figures:** A round, dark-cloaked figure stands near the centre, with a teal ring marking it. Gandalf is in the lower foreground, labelled "Gandalf" with a gold ring. A wooden beam or pillar sits near the centre-left.
- **Overlay:** The chat log at left has lines of Gandalf's speech broken mid-sentence, for example "...but my" followed by "heart fears something darker." The command line holds the partial request text.

**What looks wrong against the request:** The request says Gandalf's "says" output is broken across several lines in the log. That is a chat-log text problem, not a map problem. The broken lines are in the log panel at left (around "but my / heart fears", "great famine / that followed", and "Dwarven halls of / Erebor and Moria"). Nothing in the 3D room itself appears to need changing.

**Also seen:** No gaps, floating pieces or overlapping walls are visible in the room. The minimap at top right shows a yellow route line and several small labels, but they are not part of the request.

**Likely target:** The Cosy Room, #123232 (mmapper key 4831075), is the only captured room, but the request points at the chat log rather than this room. I am low-confidence that any map piece is involved.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- A message MUME wraps over several lines is one line in the Log: its coloured `text` is joined as `plain` is, with no line break or blank line inside, whatever width the player set.
- The fix is in the libraries' LineTagger; the Transcript keeps MUME's own lines.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1544.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-27 · 45bb257d6a · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: opus
- day: 2026-12-27
- sha: 45bb257d6a
- verdict: land
- check: indemma-libs:TestLogRules
- remaining: land indemma-libs fix/log-wrapped-comm-1968 (b80974a) and rebuild the native library before the game branch
- source: reviewer's report to the builder session, 2026-12-27, after 45bb257d6a
- recorded_by: 143f6183-800b-4681-aee6-b333f9882fff

## Independent review 2026-12-27 · 6acf2a7343 · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: opus
- day: 2026-12-27
- sha: 6acf2a7343
- verdict: land
- check: indemma-libs:TestLogRules
- remaining: land indemma-libs fix/log-wrapped-comm-1968 (b80974a) and rebuild the native library before the game branch
- source: reviewer's report to the builder session, 2026-12-27: verdicts carry over to this change once config_include_smoke passes, which the landing gate at 6acf2a7343 shows
- recorded_by: 143f6183-800b-4681-aee6-b333f9882fff

## The user's word on wrapped messages, 2026-12-27

The user, 2026-12-27: "If Gandalf has spoken a very long like / Gandalf says aaaaaaaa bbbbb zzzzzz / Then it should stay one line, without extra line anywhere - within (between bbbbb and zzzz) or after. And one line is also correct". So a wrapped message is one line, with no line end inside and no empty line after it. The library commit b80974a (FIX.1968) joins the rows; FIX.2079 goes on top of it.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
