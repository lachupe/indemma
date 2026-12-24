"""A machine's card (FEAT.741): its slots with what runs in each, a line for a bake and for a package, what runs without a
slot, and what waits for what. Read from the snapshot's `runs` (tools/status_run_records.py); the text board and the page both show
these rows."""
import status_board
import status_run_records

FREE = "free"


def minutes(seconds: int) -> str:
    return status_board.span(seconds / 3600)


def describe(run: dict, tickets, names: dict[str, str]) -> list[str]:
    session = run.get("session", "")
    return [status_run_records.title(run, not run.get("kind")), status_board.few(tickets(run.get("branches", []))) if run.get("branches") else "",
            names.get(session) or session[:8]]


def badge(run: dict) -> str:
    return status_run_records.label(status_run_records.run_kind(run))


def command(run: dict) -> str:
    return run.get("command", "") if badge(run) == "Other" else ""


def slot_text(run: dict, slot: dict, tickets, names: dict[str, str]) -> str:
    memory = f"{slot['gb']} GB" if "gb" in slot else f"{slot['charged_gb']:g} GB reserved" if slot.get("charged_gb") else ""
    return " · ".join(filter(None, [*describe(run, tickets, names), command(run), slot["what"], minutes(slot["seconds"]) if "seconds" in slot else "", memory]))


def run_text(run: dict, tickets, names: dict[str, str]) -> str:
    part = run.get("part")
    now = f"now: {part['kind']}, {minutes(part['seconds'])}" if part else ""
    waited = run.get("child_wait")
    child = f"waiting for {waited['for']}, {minutes(waited['wait_seconds'])}" if waited else ""
    return " · ".join(filter(None, [*describe(run, tickets, names), command(run), run.get("what", ""), minutes(run["seconds"]), now, child]))


def slot_rows(folder: dict, runs: list[dict], tickets, names: dict[str, str]) -> list[dict]:
    inside = {slot["slot"]: (run, slot) for run in runs for slot in run.get("slots", []) if slot["folder"] == folder["name"]}
    rows = []
    for number in sorted({*range(folder["limit"] or 0), *folder["held"]}):
        text = slot_text(*inside[number], tickets, names) if number in inside else FREE
        row = {"head": f"{folder['name']} slot {number + 1}".strip(), "text": text, "state": "slot" if number in inside else FREE}
        rows.append({**row, "badge": badge(inside[number][0])} if number in inside else row)
    return rows


def waiting_rows(runs: list[dict], tickets, names: dict[str, str]) -> list[dict]:
    rows, nameless = [], [run for run in runs if not run["kind"]]
    for run in sorted((run for run in runs if run["kind"]), key=lambda one: -one["wait_seconds"]):
        text = " · ".join(filter(None, describe(run, tickets, names)))
        text = f"{text} · for {run['for']} · {minutes(run['wait_seconds'])}"
        rows.append({"head": "waiting", "badge": badge(run), "text": text, "state": "waiting"})
    if nameless:
        longest = minutes(max(run["wait_seconds"] for run in nameless))
        rows.append({"head": "waiting", "badge": badge({}), "text": f"{len(nameless)} {status_run_records.title({})} · for a slot · longest {longest}", "state": "waiting"})
    return rows


def card(board: dict, machine: dict) -> list[dict]:
    if "runs" not in machine:
        reason = machine.get("runs_error") or "the machine's status tool is older than the list of runs"
        return [{"head": "runs", "text": f"not reported: {reason}", "state": "note"}]
    found = status_board.slices(board["events"])
    names = {event["session"]: event["name"] for event in board["events"] if event.get("session") and event.get("name")}
    names.update({one["id"]: one["name"] for one in machine.get("sessions", []) if one.get("id") and one.get("name")})

    def tickets(branches: list[str]) -> list[str]:
        return status_board.branch_tickets(board, found, branches)

    runs = machine["runs"]
    waiting = [run for run in runs if "for" in run]
    running = [run for run in runs if "for" not in run]
    rows = [row for folder in (machine.get("slots") or {}).get("folders", []) for row in slot_rows(folder, runs, tickets, names)]
    own = [run for run in running if run["kind"] in status_run_records.OWN_LINE]
    rows += [{"head": "running", "badge": badge(run), "text": run_text(run, tickets, names), "state": "own"} for run in own]
    if machine.get("package") and not any(run["kind"] == "package" for run in runs):
        text = machine["package"].partition(" runs")[0]
        rows.append({"head": "running", "badge": status_run_records.label("package"), "text": text, "state": "own"})
    outside = [godot for godot in machine.get("godots", []) if isinstance(godot, dict) and not godot.get("in_slot")]
    for kind in sorted({godot.get("kind", "") for godot in outside}):
        same = [godot for godot in outside if godot.get("kind", "") == kind]
        total = sum(float(godot.get("gb", 0.0)) for godot in same)
        text = f"{status_board.plural(len(same), 'Godot')}, {total:.1f} GB"
        rows.append({"head": "outside the slots", "badge": status_run_records.label(kind), "text": text, "state": "outside"})
    rows += [{"head": "no slot", "badge": badge(run), "text": run_text(run, tickets, names), "state": "running"} for run in running
             if run["kind"] and not run.get("slots") and run not in own]
    return rows + waiting_rows(waiting, tickets, names)


def summary(machine: dict) -> str:
    folders = machine.get("slots", {}).get("folders", [])
    said = [f"{len(one['held'])} of {one['limit'] or '?'} {one['name']} slots taken".replace("  ", " ") for one in folders]
    waits = sum("for" in run for run in machine.get("runs", []))
    return ", ".join([*said, *([f"{waits} waiting"] if waits else [])])


def lines(board: dict, machine: dict) -> list[str]:
    rows = card(board, machine)
    wide = max((len(row["head"]) for row in rows), default=0)
    head = summary(machine)
    said = [f"      {row['head']:{wide}}  " + " · ".join(filter(None, [row.get("badge", ""), row["text"]])) for row in rows]
    return ([f"    {head}"] if head else []) + said
