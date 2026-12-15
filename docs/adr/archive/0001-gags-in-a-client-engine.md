# Gags run in a small client-side C++ engine; MMapper's Log ranking stays for now

Status: superseded by [0156](../0156-an-action-may-send-to-mume.md) and [0213](../0213-one-line-engine-recognise-the-player-s-rules-destinations.md)

The user wants Gags (Line rules that keep lines out of the Log) to apply instantly, be fully
configurable per user, and take load off MMapper, which may later run as a shared backend service.
MMapper already ranks every line with 1738 default rules (spec section 37) and has a click-to-rule
editor, so moving Gags into the client is surprising without this record.

Decision:

- Gags are matched in mume3d by a small C++ GDExtension (`native/`, godot-cpp), with a GDScript
  twin as the test reference and fallback where the library does not load (the web export today).
- MMapper keeps parsing (tags, prompt detection) and, for now, its own ranking; client Gags apply on
  top of the Log it sends. Moving all Line rules into the client is a later step.
- Every rule compiles to one regex string as its stored internal form. The matcher behind it is an
  index (exact lines in a hash set, placeholder rules bucketed by their first literal word, true
  regexes on Godot's PCRE2 `RegEx`). The engine's surface stays narrow: add rule, remove rule,
  match line.

Considered:

- Keep Gags in MMapper (already built, per-user rule file): rejected for load on a future shared
  MMapper service and for the round trip on every rule change.
- Hyperscan / Vectorscan or RE2::Set: matching cost independent of rule count, but a heavy build and
  a full database rebuild on every added rule; not needed at a few hundred lines per second. The
  regex stored form keeps a later switch possible (no captures or backreferences there; fine for
  Gags).
- Mudlet's trigger engine: GPL is acceptable but the code is built on Qt and Lua; its ideas (rule
  groups, hit counts, colour conditions) are taken instead.
- Rust (godot-rust): a second toolchain for no gain now; the narrow surface keeps a later port cheap.
