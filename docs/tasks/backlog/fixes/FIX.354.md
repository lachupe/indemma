---
id: "FIX.354"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-03"
---

# FIX.354 — Offer shows 'timeout' although the keeper's price reply wrapped over two lines arrived
## Goal and scope

Live test 2026-11-02, the Offer button at a weaponsmith (the user's character Idwar): the status line read "Offer: timeout." although the
keeper's price answer had arrived in the Log. The answer wrapped over two lines ("... will cost you ..." / "... copper."), so the
reader that waits for it seems to look at one line only (picture storage/play-test/out/shots/63-weaponry-offer.png). FIX.351 changed
what an Offer shows (the price, not the mending quote); this is the wrapped-reply case next to it.

## Acceptance

- An Offer whose price reply wraps over two or more lines shows the whole price in the window and no "timeout".
- A reply that never comes still says so (the timeout stays for that case).

## Validation

A rule test feeding the wrapped reply to the Offer reader (tests/trade_windows_smoke.gd has the Offer cases); a live repeat at a
weaponsmith or armourer with something to value.

## Handoff / resume

Updated: 2026-11-02 (play-test session)
Commit: none
Implemented: nothing
Validation: seen live only
Next action: a worker checks MMapper's quiet read of `value <item>` with a two-line reply (the status 'timeout' is MMapper's reply; the client's Offer reader in src/runtime/hud/trade_windows.gd offer() already joins the lines it is given and prints 'Offer: <status>.' only when none came). Likely an MMapper fix (reply end detection), so read MMapper's AGENTS.md first
Blockers / unverified: the exact reply text was not copied; read it from out/events.log of the play-test if kept

Reproduced live 2026-11-02 23:15 at The Mighty Hammer Weaponry (Idwar, Yours, Offer on "a shortbow"): the Log shows the keeper's tell
"A weaponsmith tells you 'Well ... I wouldn't give more than eight silver and / seventy-seven copper for that.'" (wrapped over two lines) while the
window says "Offer: timeout." (picture storage/play-test/out/shots/w2.png). So the quiet `value` read ends without its lines: MMapper's quiet capture
did not take the tell (a communication-tagged line) or its untagged second line as the reply. `show <number>` (FEAT.183) does return the keeper's
one-line tell, so the wrapped second line is the suspect. Look in MMapper src/parser/QuietCapture.cpp (what counts as the reply's own
line) with the two-line tell as a fixture.

Fixed and verified live 2026-11-02 23:56 (Idwar, The Mighty Hammer Weaponry, Offer on "a shortbow", MMapper fix/shop-wrapped-rows built as the frontend): the status line and
the row show the keeper's whole answer, no timeout. The cause was in MMapper's QuietCapture: a keeper's tell is communication traffic, which
a quiet window leaves out of its reply, and a `value` reply is nothing but that tell, so the read waited for a reply until it timed out. A quiet
`value` now opens its window as BEGIN_TELL (CommandRunner) and a tell, with its wrapped second line, is the reply (tests in TestTradeLines).
The client then drops MUME's "A weaponsmith tells you '...'" wrapper from the Offer text (b454d0024, smoke-tested; that last step not seen live).
Closed on the user's word. Code: MMapper fix/shop-wrapped-rows, mume3d fix/play-test-bugs-1102-2 (neither landed).


MMapper: https://github.com/lachupe/MMapper.git mume3d 08721f5a
