---
id: "FIX.355"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-03"
---

# FIX.355 — Shop list rows lose price and condition when MUME wraps the line (fine gloves, breastplates with a long name)
## Goal and scope

Live test 2026-11-02 at the King's Armoury (listing `list gloves` and the plain `list`): when the keeper's name is long, MUME wraps the line:
`547. two fine pairs of rigid leather gloves (flawless, seasoned) up to` / `      two silver and twenty-eight copper.` The shop window
shows the first line only as the item text ("fine pair of rigid leather gloves (flawless, seasoned) up to"), with the Condition and Price
columns empty and nothing to pick a price from. The same with "fine, rigid leather breastplates (satisfactory, new) up to". These are
exactly the "fine" items a player wants to look at. A one-piece row ("spiked collar (satisfactory, new) for one silver") reads fine.
Read the paging rule (memory mume-output-may-be-paged): the list reader must join continuation lines (indented) before reading; likely in MMapper's Shop.List parser (read its AGENTS.md).

Second symptom, same cause (seen in the Log of storage/play-test/out/shots/a1.png and the grocery list): the indented continuation lines
of the wrapped rows ("and four silver.", "and twenty-five copper.", "and seventy copper.") are not taken as part of the list and print
into the Log as stray lines, while the first lines are swallowed by the list capture.

## Acceptance

- The Log shows no stray continuation lines of a list: a wrapped row is swallowed whole, as an unwrapped one is.

- A listing row whose line wrapped shows its name, count, condition and price exactly as an unwrapped one does.
- A reader test with the two-line fixture above (and a three-line one).

## Validation

A rule test on the list parser with wrapped fixtures; live repeat at the Armoury (`list gloves`, `list breastplates`).

## Handoff / resume

Updated: 2026-11-02 (play-test session)
MMapper: https://github.com/lachupe/MMapper.git fix/shop-wrapped-rows d2e61d8813959f09095e15080e2459fd2418f205
Commit: none in mume3d
Implemented: MMapper TradeLines joins an indented continuation line to the row before it (price, condition, no stray Log line); TestTradeLines::shopListWrappedTest with the Armoury rows, 31 of 31 tests pass on arch
Validation: TestTradeLines (Debug, ccache, ~/mume/MMapper-wrap/build); verified live 2026-11-02 21:47 with the fix branch built as the frontend (RelWithDebInfo, MMapper-wrap/build-fe), Idwar at the King's Armoury, `list gloves`: every wrapped row shows count, condition and price (547 fine gloves flawless, seasoned, 2s 28c; 525 gauntlets 5g 2s), no stray lines in the Log. Closed on the user's word; the MMapper branch is still to be merged by the integrator (the user's character Idwar, The King's Armoury #3887, pictures storage/play-test/out/shots/a1.png, a3.png, a4.png)
Next action: integrator merges the MMapper branch into mume3d (MMapper), rebuilds the frontend, then a live repeat at the Armoury (`list gloves`: prices and conditions on every row, no stray Log lines); then status needs-verification
Blockers / unverified: whether MMapper or the client owns the join: check the Shop.List package for these rows
