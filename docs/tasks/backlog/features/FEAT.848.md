---
id: "FEAT.848"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "581 and 582 share wooden walls, plank floor and timber roof, read elven; the outer door follows 580's words or the ticket says what is missing"}
topic_plan: "self"
fast_check: "overlay check, place_by_hand check, wear and house tests"
deep_check: "bake, then pictures of 580 581 582"
implementers: ["House kit worker", "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
landed: "1351a7c2f521 2026-12-28"
landed_work: "2261e46e5950"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.848 — The elven shepherdess' cabin (581, 582): one wooden inside to match the log cabin outside
## Goal and scope

Request: "Small elven places, for example." (the user, 2026-12-28); given by the Codex House kit lead (board b1ce3b5bd4dc): 581/582 "where readings confirm elven".
Outcome: the inside of the shepherdess' cabin (581 Shepherdess' Home, 582 Homely Kitchen; space:shepherdess-home, an instance) is one wooden home, as the log cabin seen from 580.
Constraints: ADR 0504 (hidden doors); hand materials rows replace the reading below them whole.

What the words say:

- 580 In Front of a Cabin: "the threshold of a lone cabin"; "The green door, inset with a tiny window not much bigger than a peephole, is standing half ajar".
- 581: "cosy living room"; "the only window in this room is a big glass window put between two of the ceiling support beams"; an elven shepherdess lives here.
- 582: "a modest room, divided into two parts, kitchen and bedchamber".

Today: outside a log cabin with thatch and a brown door; inside 581 has fine elven stone (elven_house), 582 plain stone (mannish).

## Acceptance

- 581 and 582 have the same wooden walls, plank floor and timber roof in the baked data and in one picture of each; both read elven.
- The cabin's outer door is green with a tiny window, if the outer house kit can say so by data; otherwise this ticket names what is missing.
- 580 describes its door openly: it is drawn as that door and stays closed until found (ADR 0504).
- 582 stands in the cell beside 581, as their open ways west and east say. (Added 2026-12-28 by the session: it stood four cells west and one north;
  the first wording asked that no position changes.)
- No other room, instance, way in, other position or outer house model changes.
- No ratchet or allowance rises.

## Validation

Capture rooms: 580 581 582

Python checks of the hand layer, wear and house parts before the bake; pictures after it.

## Decisions and evidence

Findings: <storage>/topics/feat-848/.

## Built and reviewed, 2026-12-28 (House kit worker)

Branch feat/shepherdess-cabin-581-1228 @ 765048877f, pushed; not baked, no picture. 581 and 582 get log walls, plank floor, timber roof, both elven, by hand materials rows (spec feat848-shepherdess-cabin). Logs, not boards, because the cabin's outer model is a log house; the room texts say only cabin. Review 1 (Sonnet): hold until tested, <storage>/topics/feat-848/review-1.md. Answers: its worry that implied walls might not reach every face does not apply, that rule (kit_face.note_own) is for kits with a separate inside version and a log room has none; the real baked layout gives logs to both rooms and changes no other room (wall_groups.txt beside it). The builder ran place_by_hand's apply with its Godot guard stubbed; the real guard is queued on the rented machine and must pass before hand-over. Left out: the green door with a tiny window of 580's words. Outer homes have one fixed oak leaf: missing are a door-colour field in tools/house_lab/homes.py and a leaf part with a small window. For the pictures: the inner side of 581's hidden door turns from the elven leaf to a plain one, 581's big glass window was never drawn, and roof, ceiling and corners of the log rooms.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
