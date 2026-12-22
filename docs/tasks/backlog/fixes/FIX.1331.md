---
id: "FIX.1331"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A purchase sent behind an unanswered command reports the purchase's own reply; an unrelated line with a prompt never ends a trade step; an unclear answer never reads as a failed purchase"}
topic_plan: "self"
fast_check: "indemma-libs ctest -R TestCommandRunner"
deep_check: "indemma-libs ctest, 32 suites"
landed: "8916d5a81842 2026-12-22"
landed_work: "8916d5a81842"
implementers: ["650beea8-1922-568e-b4e9-39c31cd8a06e", "96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "C++ libraries review and sync", "Game UX/UI", "mume-c6"]
review: {"reviewer": "indemma-reviewer, fresh subagent of 2026-12-22", "model": "claude-sonnet-5-6", "day": "2026-12-22", "sha": "efd2add3708f", "verdict": "land", "check": ["indemma-libs:TestCommandRunner", "indemma-libs:TestCommandFlow", "shop_window_smoke", "trade_windows_smoke"], "source": "report to session 930ca363 of 2026-12-22; library half <storage>/topics/feat-715/review-1331-1406-1330.md; earlier client looks <storage>/topics/ux-review-1221/review-lock.md", "landed": "8916d5a81842 2026-12-22", "topic": {}, "recorded_by": "930ca363-2328-486c-9f19-35345df82498"}
closed: "2026-12-22"
---

# FIX.1331 — A trade click can take another command's reply for its own, so a second click buys twice; skipped replies name the wrong spell, skill or label
## Goal and scope

The user, 2026-12-21: "Review the C++ libs we use. [...] The review the WHOLE code we use in indemma. For the pieces that we use shared with mmapper - try to avoid changes whatsoever. However warn for real critical things."

Outcome: an answer is paired with the command it answers, or with none.

- CommandRunner::judge takes the first prompt after any line as the end of the step's reply, though `m_owed` counts the prompts still due.
  With `look` typed and shop.buy sent before the look is answered, the operation ends `failed, no reply`; MUME then does sell the item, and
  a second click buys twice. A dwarf arriving during shop.value is published as the valuation.
- The queues in CombatLines (casts), TradeLines (prac, list) and CharFollowers (label) are popped only by the expected answer, never by a
  refusal: `cast 'fireball' orc`, refused, then `cast 'armour'` is reported as fireball; the trade queue stays off by one for the session.
- CharConsider loses its target when a stranger's line and a prompt come first.

Constraints: indemma-libs code is also built into the MMapper fork, so its own suites and the fork's ctest both hold.

Fact and owner: which command a reply answers, owner mumeproto/src/mumeproto/CommandRunner.cpp for operations.

## Acceptance

- shop.buy sent behind an unanswered command reports the buy's own reply, and never fails while MUME's answer is still due.
- A line that is not a reply does not end shop.value, shop.mend, shop.resize, shop.list, inn.rent or inn.retire.
- After a refused cast, practise, list or label the next answer names its own command.

## Validation

CommandRunner and reader tests in indemma-libs with the sequences above.

## Decisions and evidence

Found by the C++ review of 2026-12-21 on indemma-libs 841c82a: `<storage>/readings/cpp-review-1221/mumeproto-mumesync.md`. Finding 5, and `mumetext.md` M4 and L5. Shown by running the libraries; `judge` and `onPrompt` read again in the source.

## Handoff / resume

Updated: 2026-12-21 Europe/Berlin
Commit: none
Implemented: nothing yet
Validation: none
Next action: refine, then fix on an indemma-libs branch.
Blockers / unverified: none

## Scope 2026-12-22

The user, asked whether to fix the double buy first and start the concept session: "Well, start both, i guess." This ticket now covers the trade operations only: acceptance 1 and 2. Acceptance 3 (refused cast, practise, list, label; the consider target) moves to FEAT.715, which decides one owner for matching replies.

## Core half done, 2026-12-22

indemma-libs fix/1331-reply-order-1222 @ 837dcd41 on 309c8a90, pushed, read by mume-c6; TestCommandRunner 41, ctest 32/32; the new cases failed on the old code. A step lets the prompts owed to earlier commands pass, then only a recognised answer ends it. A costly step without one ends stopped / "no clear answer", never failed. New field `unanswered` in MMapper.Trade.Operation. Price: refusals no reader knows ("You cannot rent here.", "You can`t carry that many items.") now end after 15 s instead of at once; FEAT.715 can restore that with the empty line that starts an unasked block. Open: the client half (Game UX/UI), the field in the protocol spec section 34.4, the fork`s ctest, and an entry left in m_sent when a step never reaches MUME (read only, not shown). Not handed over until the client half is there.

## Client half 2026-12-22

The client half (Buy stays locked while an answer is due; an unanswered end says so and never reads as a failed purchase) is built on fix/1331-client-1222, worktree mume3d-1331client1222, by the session Game UX/UI. Brief: <storage>/topics/ux-review-1221/fixer-1331.md. The words and the Buy again button are an interim rule until the user decides on FEAT.715 (one owner for the channel to MUME).

## Limit 5 s, 2026-12-22

Core half now @ 516bdb82 (indemma-libs fix/1331-reply-order-1222): a step has 5 s from the command`s leaving, not 15, and earlier answers do not restart it (ADR 0520). ctest 32/32.

## Client half after ADR 0520, 2026-12-22

fix/1331-client-1222: a costly action is given up 6 s after its last status, a later final status replaces the words, only the pressed action is locked. Reviewed twice by fresh agents (review-trade.md, review-lock.md in <storage>/topics/ux-review-1221); K1 to K3 and K6 to K9 fixed. Left, both only with an older core and a rare order of presses, gone with FEAT.719: K4, the late end of a purchase shows in the next shop's window; K5, the figure card and the inventory forget the older request when a newer one is refused busy. Not tested in Godot yet.

## Tests complete 2026-12-22

place_trade_smoke green too (18 checks); nothing of the client half is left to run.

## Independent review 2026-12-22 · efd2add3708f · indemma-reviewer, fresh subagent of 2026-12-22

- reviewer: indemma-reviewer, fresh subagent of 2026-12-22
- model: claude-sonnet-5-6
- day: 2026-12-22
- sha: efd2add3708f
- verdict: land
- check: indemma-libs:TestCommandRunner, indemma-libs:TestCommandFlow, shop_window_smoke, trade_windows_smoke
- source: report to session 930ca363 of 2026-12-22; library half <storage>/topics/feat-715/review-1331-1406-1330.md; earlier client looks <storage>/topics/ux-review-1221/review-lock.md
- recorded_by: 930ca363-2328-486c-9f19-35345df82498

## Note 2026-12-22

Review of 2026-12-22 on main efd2add370 with libraries 3b9f3ba4 (Sonnet, reading only): LAND. Acceptance 3 (casts, practise, lists, labels) is on FEAT.715. K4 can still happen with the new core: its 5 s clock stretches during a pager or a spinner (CommandList.cpp:579-612), the client's 6 s (trade_state.gd:386-388) does not; after a change of keeper in the same room the old purchase's late 'done' shows beside the new keeper's Buy (trade_window.gd:239-245). A misplaced message, no double purchase. MMapper fork: 32 of 32 tests green on f1516c542e.
