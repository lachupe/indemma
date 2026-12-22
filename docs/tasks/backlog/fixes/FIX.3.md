---
id: "FIX.3"
kind: "fix"
status: "done"
priority: "P3"
area: "bugfix"
legacy_id: "FIX.3"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2449-2465"
closed: "2026-10-12"
---

# FIX.3 The player's own blows: what is left

## Current triage

Stale opening says live check needed, but final paragraph verifies player hit/miss/dodge against actual 2026-10-03 capture; complete absent new evidence.

Evidence: ["TODO.md:2449", "archive: tasks/live-test-2026-10-03/all-2026-10-03-110500.log (git tag docs-archive-2026-10-21):842 (TODO cites verified capture)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2449–2465

- **FIX.3 The player's own blows: what is left** (F M · U M · I L · C S). The patterns, the director, the bolt
  that names no caster and the rest of the attack spells are done (CHANGELOG 2026-09-29 and 2026-09-30, "FIX.3").
  Left: check live that the user's own blows and misses read (MUME's wording in 2026 may differ from the 2003-2006
  logs). Wrapped lines are rare in the logs (one of the player's 51,826 blow lines); if live play shows more, the
  join needs a continuation buffer in `MumeXmlParser` (`mumexmlparser.cpp:187`), which feeds `parseCombatLine` one
  line at a time. MUME's `<hit>`/`<miss>` elements are still unused as a fallback.
  - **Open questions:** what do the player's own misses look like in MUME with the user's settings
    (*live*, L)? The logs show "Your attempt to slash a shadow fails." and "X swiftly dodges your
    attempt to pierce it.", both now read.
  - **Checked live 2026-10-04 against the capture of 2026-10-03** (the rooster fight,
    archive: tasks/live-test-2026-10-03/all-2026-10-03-110500.log (git tag docs-archive-2026-10-21):842-1127): the player's own blows ("You strongly slash
    a rooster's left wing and shatter it.", 858), misses ("Your attempt to slash a rooster fails.", 923) and the
    rooster's dodge ("A rooster swiftly dodges your attempt to slash him.", 999) each came as MMapper.Combat.Event
    (hit, miss, dodge). No line of the fight wrapped (none over 105 characters), so no continuation buffer is needed.
    MUME's markup matched the text one for one: 10 `<hit>` for the player's 10 blows, 3 `<miss>` for the two misses
    and the dodge, 1 `<damage>` and 12 `<avoid_damage>` for the rooster's; the fallback stays unused, and nothing
    calls for it. FIX.3 is done unless a longer fight with the user's settings shows otherwise.
