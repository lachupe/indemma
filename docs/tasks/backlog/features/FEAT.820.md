---
id: "FEAT.820"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The same word inside and outside speech is distinguishable without losing nested tags"}
topic_plan: "self"
fast_check: "Enumerate full XML vocabulary and unknown tags through tracker and frontend"
deep_check: "Repeated identical text, multiline chunks, Unicode, quiet replies, watch lines, truncation and reset through both transports"
---

# FEAT.820 — Verify XML coverage and carry exact tag ranges into line rules

## Goal and scope

User, 2026-12-27

> Lets just make sure we produce gmcp for everything in xml?

Keep the intermediate protocol and test every XML tag, nested and unknown elements. Preserve one tree per outer element. Provide unambiguous per-occurrence context to the line engine.

## Acceptance

- Check every tag with attributes and children from tracker to MMapper.Xml.Element. Document session wrappers, synthetic elements, suppressed private text and limits. Examine watch-room early return after tracker.take().
- Repeated text inside and outside speech must resolve to the right occurrence while streaming. Respect split chunks, multiline text, Unicode, ANSI, truncation, reset and unknown tags. Do not recover positions by searching strings.

## Validation

XmlElementTracker, FrontendMessagesXml, XmlStream and LineEngine. Exercise TestXmlElements, TestMumeCore and TestLineEngine. See checks above.

## Decisions and evidence

The current tree includes attributes, text, children and categories. Description spans and origin ranges do not locate arbitrary XML occurrences. [Measurements](https://github.com/Khazdul/webcockpit/blob/4032ca4e1eb74214618bce5b43ce81633968a09a/docs/stages/77-character-pane.md#L911)

## Handoff / resume

Source comparison and refinement, 2026-12-27.

## Evidence from refinement, 2026-12-27

Probe into the shared core based on b38058c. All 39 known names plus an unknown name passed tracker to serializer with a nested unknown child, attribute and repeated words. Feeding split bytes through MumeCore produced 39 of 40. Closing xml cleared the tree before take(). A watched object produced Terminal.Output and Log.Line only. Preserve the remote scope, including for old clients. Byte origins identify the chunk, not which repeated word was tagged.
