---
id: "FIX.1145"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0fc5d52c029f 2026-12-15"
closed: "2026-12-16"
---

# FIX.1145 — Keep reader content and communication replies tied to the visible selection and session

## Goal and scope

Keep each draft tied to its command and each reader action tied to the document on screen.

The owners are CommsFeed.reply_prefix (hud.reply_destination), TextReaderState.update_room_fixtures
(reader.room_posts), GlobalReaderWindow.select_section (reader.active_section) and
ReaderPane._scroll_to_match (reader.find_position).

## Acceptance

- A new message cannot redirect an existing draft. Tabs and speaker filters restore their own drafts.
- Help opens on Help after News. Find scrolls to the matching wrapped line. A new board cannot act on an old post.
- Changing session clears private drafts, search, article text and pending actions.

## Validation

wave4_dialogs_smoke, wave4_text_core_smoke and offline captures of Help, News, room posts and replies.

## Decisions and evidence

Seven regression checks failed before the fixes. A reply in Watched uses a private tell to the
filtered or last watched speaker. With no recipient the input stays disabled. This avoids an
unintended public say. The displayed command and the one sent use the same prefix.

The user approved the UI on 2026-12-15. The architecture review found that incoming documents
assigned the tab directly and carried over another section’s expanded row count. The reader now uses
select_section for both an incoming document and a click. A reply within the current section keeps
its expanded index. A change of section starts with a fresh index.

## Closure on 2026-12-16

0fc5d52c02 bound drafts to the speaker and session. The architecture follow-up 602734b1e0 routed incoming documents through select_section too. The offline probe and 144 dialog checks passed.

The user approved the UI branch on December 15 and the architecture review cleared it (board 481eba5c76f5). The branch landed through 07dc78d882. This legacy closure uses the recorded checks and branch approval under ADR 0370. No new screenshot verdict or individual acceptance is implied. File a recurrence if the symptom returns.
