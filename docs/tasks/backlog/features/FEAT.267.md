---
id: "FEAT.267"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.267 — Room database and room book: one source for room data, a richer room info
## Goal and scope

One database of everything known about a room, and a compiled "room book" for the game. Fable designed it on
2026-11-12: `storage-notes/reviews/fable-room-database-2026-11-12.md`.

- **Database** (`data/rooms/`, in git): a mirror of MMapper's map, every reading run (one folder per run), the hand
  files, groups and sites (Weathertop, hill and canyon chains) as entries of their own, and lore. A new reading is a
  new folder; no reader or bake step needs editing.
- **Decisions** (prop, culture, look) are made by the bake's first step and are no longer committed as old files.
- **Room book** (store world pack, the bake's last step): the facts, the decisions and what was drawn, per room. The
  game reads it. The bake never reads the book.

The user, 2026-11-12: wanted in the long term, to replace all room data (coordinates, everything MMapper has, extra
knowledge, lore). It is **low priority** for now, because it changes little for the bake. The main gain is room info.

## Room info first

If only one part is built, build the room book plus the dossier sections:

- the words;
- what each reading found;
- what was decided, by which rule;
- the hand entries;
- the groups the room belongs to;
- lore;
- the map (the export beside MMapper's live room);
- what was drawn here.

The room card keeps its two Drawn / Missing lines. The book can at first be compiled from today's files
(tools/room_record.py already joins them, into data/world/room_records/, 29,991 rooms, 9.8 MB gz).

## Acceptance

- Limits:
  - the room book is at most 20 MB, at most 1.5 MB per area block;
  - the index loads in 50 ms or less;
  - a room change takes 1 ms or less, warm;
  - the game holds at most 4 area blocks, 40 MB or less parsed.
- The dossier shows the sections above for any room, from `RoomBook.of(key)`.
- For the full migration (8 steps in the design), each step gives identical bake output sums
  (`bake/stale.py --against`), and the old files are deleted in the same step.

## Open questions for the user

1. The 37 twin maze rooms lose their notes at every re-export. Should MMapper be asked for a stable id for twins?
2. A room's words change in MUME: does the land keep its old reading's shape, do the props go generic, and does the
   room go back on the reading list?
3. Group ids drift when the members change. Should a group get a hand name when it gets a landmark ticket, or should
   its id be frozen at first sight?

## Decisions and evidence

- The design: `storage-notes/reviews/fable-room-database-2026-11-12.md`.
- The room record plan: `storage-notes/reviews/fable-room-record-2026-11-12.md`.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
