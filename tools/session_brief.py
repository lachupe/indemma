import re
from pathlib import Path

import adr_index
import status_board
import task_index
import ticket_ids
import verification_routes as routes


def decisions(root: Path, ident: str, text: str, former: list[str] | tuple = ()) -> list[str]:
    folder = root / "docs/adr"
    index = (folder / "INDEX.md").read_text()
    entries = {m[1]: line for line in index.splitlines() if (m := adr_index.ENTRY.match(line))}
    archive = folder / "archive/README.md"
    if archive.is_file():
        for line in archive.read_text().splitlines():
            if match := adr_index.ENTRY.match(line):
                entries[match[1]] = line.split(" · current ", 1)[0].replace("](", "](archive/", 1)
    numbers = set(re.findall(r"\badr/(?:archive/)?(\d{4})-", text, re.I))
    for group in re.findall(r"\bADRs?[ .-]+(\d{4}\b(?:(?:,\s*(?:and\s+)?|\s+and\s+|/)\d{4}\b)*)", text, re.I):
        numbers.update(re.findall(r"\d{4}", group))
    for path in folder.rglob("[0-9][0-9][0-9][0-9]-*.md"):
        for line in path.read_text().splitlines():
            if line.startswith("## "):
                break
            if re.search(r"\bTickets?:", line, re.I) and {ident, *former}.intersection(status_board.TICKET.findall(line)):
                numbers.add(path.name[:4])
                break
    pending = list(numbers)
    while pending:
        for successor in adr_index.successors(entries.get(pending.pop(), "")):
            if successor not in numbers:
                numbers.add(successor)
                pending.append(successor)
    return [entries.get(n, f"ADR {n} missing from docs/adr/INDEX.md") for n in sorted(numbers)]


def topic_name(tracks: list[dict], query: str) -> str:
    names = [track["name"] for track in tracks] + ["coordinator", "pictures"]
    for name in names:
        if name.casefold() == query.casefold():
            return name
    raise ValueError(f"Unknown topic {query!r}. Run tools/status.py brief for names.")


def brief(root: Path, ident: str = "", topic: str = "", events: list[dict] | None = None) -> list[str]:
    goals = (root / status_board.GOALS).read_text()
    rows = task_index.load(root) if ident else []
    held = task_index.by_id(rows)
    ident, events = held.current(ident), held.events(events or [])
    tracks = status_board.tracks(goals, [])
    order = [t["name"] for t in tracks if t["level"] == "goal"]
    lines = ["Goal order in this checkout", *(f"  {n}. {name}" for n, name in enumerate(order, 1))]
    if not ident and not topic:
        topics = [t["name"] for t in tracks if t["level"] == "topic"]
        return lines + ["Topics — " + " · ".join(topics + ["coordinator", "pictures"]),
                        'Resume with tools/status.py brief ID or tools/status.py brief --topic="NAME"']
    handoffs = status_board.topic_handoffs(events)
    updates = status_board.topic_updates(events)
    if topic:
        topic = topic_name(tracks, topic)
        entry = handoffs.get(topic.casefold())
        lines.append(status_board.handoff_line(entry) if entry else f"{topic} — no handover on the board yet")
        update = updates.get(topic.casefold())
        if update and (not entry or update["at"] > entry["at"]):
            lines.append("Current report · " + status_board.handoff_line(update))
        if not ident:
            track = next((t for t in tracks if t["name"] == topic), {})
            ids = [r["id"] for r in track.get("tickets", [])]
            if ids:
                lines.append("Listed in docs/plan/goals.md — " + ", ".join(ids[:10]) + (" …" if len(ids) > 10 else ""))
            lines.append("Check tools/status.py inbox --brief and the current assignment. Use tools/status.py brief ID for the ticket.")
            return lines
    row = held.get(ident)
    if row is None:
        raise ValueError(f"{ident} not found in this checkout")
    text = (root / row["path"]).read_text()
    matches = [t["name"] for t in tracks if ident in held.all_current(ticket["id"] for ticket in t["tickets"])]
    bake = root / status_board.BAKE_TRACK
    if not matches and bake.exists() and ident in held.all_current(status_board.TICKET.findall(bake.read_text())):
        matches.append("bake track")
    if not matches and (track := task_index.explicit_track(row) or task_index.owner_track(row)):
        matches.append(track)
    tracked = {row["id"]: matches[0]} if matches else None
    details = [f"priority={row.get('priority', '')}", f"status={task_index.category(row, tracked)}"]
    details += [f"{key}={row[key]}" for key in ("stage", "blocked_on", "owner", "worktree", "branch", "stage_note") if row.get(key)]
    lines += [row["title"], row["path"], "Tracks — " + (", ".join(matches) or "no direct listing"), " · ".join(details)]
    if "verification" in row:
        issue = routes.readiness(root, row, text)
        if issue:
            lines.append(f"Refine · {issue} · tools/task_index.py route")
        else:
            lines.append(f"Acceptance · {row['topic_plan']}")
            lines.extend(f"  {k} · {v}" for k, v in routes.requirements(root, row, text).items())
    if not topic:
        for name in matches:
            if entry := handoffs.get(name.casefold()):
                lines.append(status_board.handoff_line(entry))
    headings = [(i, s) for i, s in enumerate(text.splitlines(), 1)
                if re.match(r"^## (?:Request|Goal|Acceptance|Validation|Decision|Answer|Handoff|Question|Outcome)", s, re.I)]
    if headings:
        lines.append(" · ".join(f"L{i} {s[3:80]}" for i, s in headings[:4] + headings[4:][-4:]))
    lines += ["Linked decisions in docs/adr (also search the index by area)", *decisions(root, ident, text, ticket_ids.former(row))]
    return lines
