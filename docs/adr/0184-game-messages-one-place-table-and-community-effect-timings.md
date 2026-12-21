# 0184 — Game messages: one place table decides where each is shown; the community timer tables may be copied as they are
Status: accepted, revised in part by 0213
Date: 2026-11-30   Decided by: the user (the copy), the user via the coordinator (the table and its rules, Fable's review)
Tags: hud, ui, protocol   Tickets: FEAT.419, FEAT.412

## The user's words
> We have a few places where we show stuff: avatars line, right lower corner, some land only in log, some may be
> notification-worth as a text. [...] Do we have a comprehensive list? Do we know which effects to put where?

(2026-11-29, FEAT.419.) Of the Khazdul spell-timer tables (2026-11-30, via the coordinator): free to copy, public
domain as the user sees them; no licence issue.

## Context
No catalogue of the game's messages existed; each view (the portrait row, the effects strip, the change notices, the
alert, the Log) decided for itself what to show. MMapper reads 95 effect lines; a community timer tool (Khazdul's
mumecockpit and its relatives) knows 47 effects with their lines and 37 timings. Its repositories have no licence file.

## Decision
- One data table, `data/ui/message_places.json`, says where each message is shown: per class (spell, boon, trouble,
  condition, wound, bleeding, need, lock, heal, being, other, reply) the place its lasting state stands, and per class,
  phase (got, continuing, refreshed, partly cured, lost) and severity (any, critical) the place of the moment. Every
  effect name has its class there. The client reads it in one place; no view decides on its own (the code step).
- Rules for every row: the Log and the game text always hold the line too, and nothing else shows it twice; a
  continuing message updates its cell in place and never notifies again; change notices in a fight join into one line per
  effect; a reply to a command the player typed stays in the game text; no sound.
- `data/ui/affects.json` stays the list of effects and their words; the place table is a new file beside it.
- The Khazdul tables (mumecockpit, MumeSpellTimers, the MUME Mudlet packages) may be copied as they are, naming the
  source repository and commit in the copied file's header: `data/ui/effect_timings.json`. nazgum's repository is GPLv2:
  facts only from it.

## Why
The user asked for one list and one rule for where things go; per-view rules let a message show twice or nowhere. The
copy saves re-deriving tables the user calls free.

## Consequences
- The timings are community-observed, from one source family; they are defaults, never the game's word. A cited
  timing may draw a countdown (the coordinator, 2026-11-30): marked as community-observed (a "~" or a dimmed ring); the
  real down or renew line always wins and resets it; an uncited timing draws none, nor does a conflicting one (dark
  aura) until a capture settles it. That is no invented duration, so [0123](archive/0123-affects-tracked-from-their-messages.md)
  holds.
- MUME's text is read in MMapper only (`g_affectLines[]`, shared with the core library); the client maps the events to
  places and never reads the game's words for an effect itself. The community lines MMapper does not read yet are added
  there (an MMapper task).
- The reader is `MessagePlaces` (src/runtime/session/message_places.gd); the change notices, the alert and the status
  line's sides ask it. `data/ui/affects.json` no longer holds a `kind`: the side is the class's.
- Checked by `tests/test_message_places.py`; the census `tools/messages_census.py` joins the sources.
- FEAT.412's list of important effects is the table's `word` column.

## Sources
FEAT.419, FEAT.412; docs/current/game-messages.md; docs/plan/tracks-messages-and-ways-2026-11-29.md (Fable's review,
2026-11-30); the coordinator's message of 2026-11-30 01:05.
