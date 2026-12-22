---
id: "FIX.1152"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "412091a45d5c 2026-12-15"
closed: "2026-12-16"
---

# FIX.1152 — Keep window commands, delayed MUD replies and paging tied to the requesting view

## Goal and scope

Restore the link from text windows and keep delayed results with the request that owns them. TextDialogs._try_send owns reader.window_send, SessionReaders.feed_terminal owns reader.terminal_lines, QuietRead.ask and cancel_pending own console.dialog_reply and console.pending_window, and ShopWindow.shown_for owns shop.description.

## Acceptance

Commands reach the shared sender once. Refused sends preserve a private draft. Changing tabs, closing a card, switching shop rows or changing sessions cannot put an old answer over the current selection. Paging pauses under another dialog. Closing a window leaves unrelated reads alone.

## Validation

wave4_dialogs_smoke, wave4_text_core_smoke, quiet_read_smoke, auto_gate_smoke, examine_popup_smoke, character_sheet_smoke, inventory_actions_smoke, shop_window_smoke, trade_windows_smoke and tools/quick_gate.sh.

## Decisions and evidence

The assembled client raised three script errors and sent zero commands for Help, Track and Comms. The new integration exercise uses an OfflineLink and includes local output, fragmented lines, a viewer reply, refused sends, paging, disconnect and reconnect. Both quiet and trade Show previously attached descriptions to the row selected at reply time. Completed request IDs now detach, and an outstanding cancellation can still acknowledge. The client cannot recall input MUME already received. No live character used.

## Closure on 2026-12-16

412091a45d fixed command dispatch and bound replies to their request. OfflineLink covered rejected private sends, paging, reconnect and changed selection. No live character was used.

The user approved the UI branch on December 15 and the architecture review cleared it (board 481eba5c76f5). The branch landed through 07dc78d882. This legacy closure uses the recorded checks and branch approval under ADR 0370. No new screenshot verdict or individual acceptance is implied. File a recurrence if the symptom returns.
