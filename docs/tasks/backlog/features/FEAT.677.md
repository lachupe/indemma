---
id: "FEAT.677"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "TestCombatLines afterEffectTest and TestMumeCore give the down then the up and Char.Affects lists the after-effect; the census lists none of the eight lines"}
topic_plan: "self"
fast_check: "tests/test_message_places.py"
deep_check: "ctest in indemma-libs; tools/messages_census.py"
implementers: ["0de121d9-d16e-46da-8f0c-a10920a0c98e", "60a59fa4-9e14-4e7b-9232-08bcdf18b42f"]
landed: "401977190360 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.677 — After-effects: one game line ends one effect and starts the next (haste recovery, winded, faded senses, faded dark aura)
## Goal and scope

Request: FEAT.419 step 4, "MMapper gaps as MMapper tasks" (the user, 2026-11-29; Fable's order 2026-11-30), and its
handoff of 2026-11-30: "the after-effects (winded, haste recovery, faded senses and aura) need one line to give two
events in MMapper".
Outcome: in the line table (indemma-libs `mumetext/src/mumetext/CombatLines.cpp`, `g_affectLines[]`), one game line may
end one effect and start the next, so MMapper.Char.Affects sends both events. The lines (community timer table,
`data/ui/effect_timings.json`, ADR 0184):
- `You feel less hasty.` ends haste, starts haste (recovery); its end `Your muscles feel normal again.`
- `Your energy wanes as your second wind fades.` ends second wind, starts winded; its end `You feel less winded.`
- `Your new-found clarity fades and is replaced by a slight headache.` ends heightened senses, starts heightened senses
  (faded); its end `The prickly feeling behind your eyes dissipates.`
- `The dark aura surrounding you fades.` ends dark aura, starts dark aura (faded); its end `The last vestiges of darkness
  surrounding you dissipates.`
Excluded: new lines from help pages or guesses (FEAT.678 is for captured lines); invented durations (ADR 0123).
Depends on: FEAT.419 (done parts: census, place table).
Constraints: ADR 0184 (one place table), ADR 0123 (affects tracked from their messages). A new event kind is wired end
to end (AGENTS.md: decoded and exposed by the client, `data/ui/message_places.json` gives each new effect a class).

Fact and owner: the effects a line starts and ends; the line table in indemma-libs (`tools/facts.py who affects`).

## Acceptance

- Each of the four lines gives a `down` for the first effect and an `up` for the second in MMapper.Char.Affects.
- `tools/messages_census.py` no longer lists these eight lines under "Community lines MMapper does not read".
- Each new effect has a row in `data/ui/message_places.json` and `tests/test_message_places.py` passes.

## Validation

indemma-libs TestCombatLines with the four lines; `tests/test_message_places.py`; the census run; quick_gate.

## Decisions and evidence

- The lines and timings: `data/ui/effect_timings.json` (the community table, copied by the user's decision, ADR 0184).
- Census of 2026-12-19 (FEAT.419): 18 community lines unread, these eight among them.

## Handoff / resume

Updated: 2026-12-19 CET
Commit: Indemma feat/681-677-group-leader-after-effects-1219 4019771903; libs 9bb2206
Implemented: AFTER_LINE in g_affectLines and afterEffectOf(); GameObserver publishes the after-effect's up after the end; names haste recovery, winded, faded senses, faded dark aura and their four end lines; place rows keyed by those names with `community` beside; census reads indemma-libs and AFTER_LINE (18 unread to 10).
Validation: TestCombatLines afterEffectTest, TestMumeCore (Combat.Event and Char.Affects for haste recovery); test_message_places in the gate; quick_gate --landing passed.
Next action: coordinator lands libs, MMapper and Indemma together.
Blockers / unverified: the after-effects' names are MMapper's, not seen in a live `stat` (a stat listing another word drops them); no live capture of the eight lines.
indemma-libs: https://github.com/lachupe/indemma-libs.git feat/681-679-677-mmapper-1219 9bb2206 (32/32 ctest, clang-format clean)
MMapper: https://github.com/lachupe/MMapper.git feat/681-679-677-libs-1219 873286ac
MMapper notes: submodule at 9bb2206; 24/24 ctest

## Left open by the review 2026-12-22

test_message_places.py proves only the place table; the after-effect events are tested in indemma-libs (TestCombatLines, TestMumeCore). Missing: a test in this repository that turns red when AFTER_LINE breaks, or the user's own word. (Orga reviewer subsession; <storage>/orga-audit-1221/review-30.md)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
