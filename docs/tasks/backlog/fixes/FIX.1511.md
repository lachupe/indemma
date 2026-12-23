---
id: "FIX.1511"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "UX & UI track: finish and land"
verification: {"scenario": "One item ticked, another clicked: Offer and Sell both act on the clicked one, and Sell names it"}
topic_plan: "self"
fast_check: "tests/shop_window_smoke.gd"
deep_check: "tests/trade_windows_smoke.gd, tests/inventory_actions_smoke.gd"
review: {"reviewer": "fresh reviewer agents (indemma-reviewer), several rounds", "model": "opus,sonnet", "day": "2026-12-23", "sha": "ae736ceacd5a", "verdict": "land", "check": ["shop_window_smoke"], "source": "side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5"}
implementers: ["UX & UI track session", "UX & UI track: finish and land", "f708b176-5c50-4943-8d0a-8f53ec85d8a5"]
stage: "handed-over"
branch: "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695"
worktree: "ux-ui-track-5f190c"
stage_note: "PLEASE LAND sent 2026-12-23 01:06, gate --landing 90 of 90 at f7f6e15f43, no bake"
assignment: {"session": "f708b176-5c50-4943-8d0a-8f53ec85d8a5", "name": "UX & UI track: finish and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "ux-ui-track-5f190c", "branch": "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695", "started": "2026-12-23T00:05:36Z"}
---

# FIX.1511 — Shop, Yours tab: one selection for Offer and Sell, and Sell names the item
## Goal and scope

Request: found by the review of the older dialogs, 2026-12-22. The user asked what is wrong in the shop's Yours tab; it was explained, and
to "Shall I have it built?" the answer was: "i guess so" (2026-12-22, relayed by the session "Wrapping up"). A yes to this small fix, not
to a redesign.

The fault: Offer asks about the highlighted row, Sell sells the ticked rows and the highlighted one only when none is ticked. With a sword
still ticked, asking the price of a ring and pressing Sell sells the sword, without a question and without its name on the button.

Outcome, as told to the user: one selection for Offer and Sell; Sell names the item and, once offered, the price ("Sell silver ring · 3s");
several can still be selected, and Sell asks before it sells more than one; layout, Stock tab, buying and mending stay.
How a click and a tick work together (decided by the building session): a click on a row makes it the only selection, a click on its box adds
or removes it, and ticked and highlighted are the same thing. Offer is off while several are selected, as MMapper asks about one item: the
one visible change beyond what the user was told.

Fact and owner: the ticks of ShopWindow's rows are the selection (ShopWindow.selected()); no second variable. Local to the window, no row.

## Acceptance

- With one item ticked and another clicked, Offer and Sell both act on the clicked one.
- The Sell button names a single selected item, and its price once the keeper offered one.
- More than one piece still asks first; another selection puts that question away.
- The answer of the keeper leaves the selection. A new listing, another tab or another visit starts with nothing selected.

## Validation

`tests/shop_window_smoke.gd` one_selection() (red on the old code), `tests/trade_windows_smoke.gd`, `tests/inventory_actions_smoke.gd`,
`tests/item_artwork_smoke.gd`.

## Decisions and evidence

- `<storage>/topics/ux-review-1221/dialogs-review.md`, Shop. The redesign of the older dialogs (question 3 of morning-questions.md) is NOT
  decided and not started.
- Seen, not changed: the Mend tab's pick also survives a new listing by its word ("helm"), so it can mean another item; its question names it.

## Handoff / resume

Updated: 2026-12-22 (CET)
Commit: fix/shop-one-selection-1222, on merge/client-1222 (which edits the next line), lands with or after it
Validation: none yet; review, then tests on arch after the bake has landed
Next action: independent review

## Reviewed 2026-12-22

HOLD at 80672033e4 by a fresh reviewer: after a sale the sold row stayed selected and named, and a second press sold its namesake unasked; the reread of the inventory was refused while the trade ran and never tried again. Older than this ticket. Repaired in the next commit: from a deal, or a sale that may have gone through, until the next listing nothing is offered ("Asking what you carry…"), and the listing is asked for until it goes. The Mend tab follows the same rule, as a mended thing stays with the keeper. Second look asked for. The longer Sell button wants one picture at the smallest window size.

## Second look 2026-12-22

HOLD at 04ba0fc4c9 for one line only (a closed shop still asked for the inventory); fixed as the reviewer wrote it in the next commit, which lifts the HOLD once shop_window_smoke, shop_mend_smoke, trade_windows_smoke, inventory_actions_smoke and scripts_compile_smoke are green. All four acceptance lines pass by reading. Open: one picture of the long Sell button at the smallest size; a live look whether a carried list longer than a MUME page leaves the pager open and gets the next Buy refused.

## Quiet listing 2026-12-22

With the C++ session: the listing after a deal goes as a quiet read, so a list longer than a page no longer leaves the pager open and the next Buy refused (the open question of the review). Needs a third look at that one change, and the smokes after LANDED.

## Library 2026-12-22

The quiet listing is only fully sure with indemma-libs 3b9f3ba4 (an older core can end a hidden read on somebody else's line). At 13:25 that commit is not on the libraries' origin/main (516bdb8); the C++ session has it with the coordinator. No hold for this ticket: other quiet reads live with the same limit today, a cut list keeps the rows held back, and the listing is asked for again. Look again at the hand-over.

## Third look 2026-12-22

LAND at 11e0bd0986, once the smokes are green. Its one medium point (the asking stopped for a refused first list and for a cut one) is mended in the next commit with a test; that commit needs a short look with the test results. Left as they are: a possible Info line "not read (MUME busy)" at the first ask, and a second Buy pressed within a moment may be refused as busy, with nothing sent. A list longer than a page is whole only with indemma-libs 3b9f3ba4; until then Yours shows its first page, with right words. Open: the picture of the long Sell button.

## Note 2026-12-23

The user looked at the seven Client pictures (New profile form, setup page, aliases list, place buttons, event rules, timers, long Sell button) and was asked whether the Client branch may land with this look once its tests are green. Answer, relayed by the session Wrapping up in the night of 2026-12-22 to 23: "Yes, land it". Pictures: <storage>/client-1222/pictures/1222-2325 and 1222-2110.

## Independent review 2026-12-23 · ae736ceacd5a · fresh reviewer agents (indemma-reviewer), several rounds

- reviewer: fresh reviewer agents (indemma-reviewer), several rounds
- model: opus,sonnet
- day: 2026-12-23
- sha: ae736ceacd5a
- verdict: land
- check: shop_window_smoke
- source: side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5
