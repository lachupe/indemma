---
id: "FEAT.183"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-03"
---

# FEAT.183 — Shop: list the single pieces of a stack (shop.pieces) so one with its own price and state can be picked and bought
## Goal and scope

Live test 2026-11-02: expanding a stack row in the shop window (the arrow, e.g. "547 fine pair of rigid leather gloves") says "The pieces: not yet
 - MMapper does not do it yet." So the flow a player wants (list all fine gloves, see each single piece with its own price and
condition, pick one, buy that piece) stops at the stack: only a stack's number can be bought (shop.buy), not a chosen piece. MUME lists
pieces by `list <item>` and numbers each piece; the client has the row's pieces UI (expand arrow, piece selection) waiting for it.

User's note (2026-11-02, after the live test): "fine gloves" is a specific item, and rows that already carry a count (5, 10 ...) hide pieces
that differ; the MUME command that shows such a stack in detail is, as the user remembers it, `show` (probably `show <number>` or
`show <item>`), not `list <number>` as src/runtime/session/trade_state.gd (header comment) and the client's pieces request assume. First step for
the worker: try `show 547`, `show gloves` and `list 547` at the King's Armoury with Idwar (rented at the Crown of Arnor Inn, 3926; the
live driver and its MMapper sandbox are in tools/live_play_driver.gd on tools/verify-tickets, run notes in FROM-LAPTOP.md) and
copy the real replies into this record, then decide the request MMapper should make. Not verified yet.

Verified live 2026-11-02 20:07 at the King's Armoury (Idwar), the real replies:
- `list 547` (a number) is the pieces command, as the client assumed: "547. two fine pairs of rigid leather gloves:" then one line per piece with
  its own number, state and price ("548.  (flawless, seasoned) for two silver and twenty-eight copper." / "549.  (well-maintained,
  well-seasoned) for one silver" + wrapped "and eighty-nine copper."). `list 593` gives ten pieces 594-603 with prices from 3s34c down to 3s22c.
- `show <number>` shows one item or piece in detail, also a piece number: `show 549` -> "They are a fine pair of rigid leather gloves
  (well-maintained, well-seasoned). ... They are starting to look difficult to mend. ... weigh a couple of pounds." + the keeper's "It would
  cost you one silver and eighty-nine copper." `show gloves` (a word) just lists again.
- So the missing part is only MMapper's `shop.pieces` (a quiet `list <number>`, piece lines wrapped like the list's: FIX.355); the client
  shows the pieces once it is advertised. Buying a piece is by its piece number (not tried: it costs money).

## Acceptance

- Expanding a row shows its single pieces, each with its own state and price, and Buy buys the chosen piece by its number.
- MMapper offers shop.pieces (or the list answers with pieces), advertised in its capabilities, so the client enables it.

## Validation

MMapper side: a reader test for the pieces listing; client: shop_window_smoke piece cases; live repeat at the Armoury with gloves.

## Handoff / resume

Updated: 2026-11-02 (play-test session)
Commit: none
Implemented: nothing
Validation: seen live only (the user's character Idwar, The King's Armoury #3887, pictures storage/play-test/out/shots/a1.png, a3.png, a4.png)
Next action: a worker reads MMapper AGENTS.md and the shop spec, then adds the pieces request on the MMapper side and wires the client row (the client UI for it exists)
Blockers / unverified: MMapper owns the missing request; the client part may need only the capability

Verified live 2026-11-02 23:05-23:12 (Idwar at the King's Armoury, MMapper fix/shop-wrapped-rows built as the frontend,
client fix/play-test-bugs-1102-2 at 01c0dd0b7):
`list gloves`, expand 547 -> "The pieces: done." with piece 1 (flawless, seasoned, 2s 28c) and piece 2 (well-maintained, well-seasoned, 1s 89c); a piece
selected and Show -> the side pane shows MUME's description ("They are starting to look difficult to mend ...") and the armourer's price, by the
piece's own number (show 549). Two MMapper things were needed beyond shop.pieces: a pieces reply is recognised by its shape (the remembered
`list` queries drifted once), and `show <number>` joined the quiet-command whitelist. Not tested live: Buy of a piece by its number (it costs money).
The prices of pieces still read with the stack's "<=" mark although a piece has its exact price (cosmetic, for the coin widget FEAT.185).
Closed on the user's word. Code: MMapper fix/shop-wrapped-rows, mume3d fix/play-test-bugs-1102-2 (neither landed).


MMapper: https://github.com/lachupe/MMapper.git mume3d 08721f5a
