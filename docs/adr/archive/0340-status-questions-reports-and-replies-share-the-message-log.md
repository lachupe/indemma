# 0340 — Status questions, reports and replies share the message log

Status: superseded by 0516
Date: 2026-12-12  
Decided by: the user  
Tags: process, sessions  
Ticket: FEAT.583

## Context

The user asked to “fix the status tool - improve the UI a bit, add our communication board with questions, status
reports and responses!” [ADR 0306](0306-live-ticket-state-is-events-in-a-state-repository-written-by-the-tools.md)
already places messages and acknowledgements in the private status store.

## Decision

Questions, answers and replies extend the existing message event. Each response names its parent message. An answer
records its author and time and closes the question. Acknowledgements continue to record reading. A question remains
open until answered, and its recommended option comes first when the sender supplies options.

The page, the inbox and the terminal board read the same conversations. Open questions are shown before reports.
Session notes and broadcasts form the status report feed, with the newest first and the topic and sender on each
entry. Responses stay under their parent entries.

## Consequences

The status event writer remains the owner. Older ordinary messages are read as before. The page displays the
conversations, and the CLI writes questions and responses to the shared store.
