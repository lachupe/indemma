"""The user's priority requests from the status page: one `priority` event per click, addressed to the ticket's owner.

The record is the only source of a ticket's priority. A request is pending while the record still carries the priority
it had when the user clicked (`from`); `tools/status.py priorities --apply` writes pending requests into the records
through `tools/task_index.py set ID --priority=PN`, and once that landing reaches main the record has moved and the mark
goes.
"""
import html

import status_accept
import status_messages

LEVELS = ("P0", "P1", "P2", "P3")


def e(text) -> str:
    return html.escape(str(text))


def latest(events: list[dict]) -> dict[str, dict]:
    found = {}
    for event in sorted(events, key=lambda one: one["at"]):
        if event["kind"] == "priority" and event.get("actor") == status_messages.USER and event.get("ticket"):
            found[event["ticket"]] = event
    return found


def pending(events: list[dict], current: dict[str, str]) -> dict[str, dict]:
    return {ident: event for ident, event in latest(events).items()
            if ident in current and current[ident] == event.get("from") and event.get("priority") != event.get("from")}


def words(ticket: str, wanted: str, was: str) -> str:
    if wanted == was:
        return f"The user withdraws the priority request on {ticket}: it stays {was}."
    return (f"The user sets {ticket} to {wanted} (the record says {was}): pick it up in that order. "
            f"`tools/status.py priorities --apply` writes it into the record on a branch; hand that over as records only.")


def request(data, records: list[dict], events: list[dict], write) -> tuple[int, str]:
    if not isinstance(data, dict):
        return 400, "unknown request"
    ticket, wanted = data.get("ticket"), data.get("priority")
    if not isinstance(ticket, str) or wanted not in LEVELS:
        return 400, "name a ticket and one of " + ", ".join(LEVELS)
    record = next((r for r in records if r["id"] == ticket), None)
    if record is None or record.get("priority") not in LEVELS:
        return 400, "unknown ticket"
    was = record["priority"]
    asked = pending(events, {ticket: was}).get(ticket)
    if wanted == was and not asked:
        return 400, f"{ticket} is already {was}"
    if asked and asked.get("priority") == wanted:
        return 200, f"{wanted} already asked"
    fields = {**status_messages.author(as_user=True), "id": status_messages.ident(), "ticket": ticket, "to": status_accept.owner_of_record(record),
              "about": ticket, "priority": wanted, "from": was, "text": words(ticket, wanted, was)}
    if not write("priority", fields):
        return 500, "the event could not be written"
    return 200, f"{wanted} asked, pending until the record says it" if wanted != was else f"back to {was}"


def control(ticket: dict, live: bool) -> str:
    ident, was = ticket.get("id", ""), ticket.get("priority") or "?"
    asked = ticket.get("asked_priority", "")
    if not live or was not in LEVELS:
        mark = f' <span class="asked" title="asked on the page, pending until the record says it">→ {e(asked)}</span>' if asked else ""
        return f'<b>{e(was)}</b>{mark}'
    buttons = "".join(
        f'<button type="button" data-prio="{level}" aria-pressed="{str(level == was).lower()}"'
        + (' class="asked" title="asked, pending until the record on main says it"' if level == asked else "")
        + f'>{level}</button>' for level in LEVELS)
    return f'<span class="prio" data-ticket="{e(ident)}" role="group" aria-label="priority of {e(ident)}">{buttons}</span>'


def annotate(records: list[dict], events: list[dict]) -> list[dict]:
    asked = pending(events, {r["id"]: r.get("priority", "") for r in records})
    return [{**r, "asked_priority": asked[r["id"]]["priority"]} if r["id"] in asked else r for r in records]


def to_apply(events: list[dict], rows: list[dict]) -> list[dict]:
    asked = pending(events, {r["id"]: r.get("priority", "") for r in rows})
    return [{"ticket": ident, "from": event["from"], "priority": event["priority"], "id": event.get("id", "")}
            for ident, event in sorted(asked.items())]


STYLE = """
.prio { display: inline-flex; gap: 1px; vertical-align: baseline; }
.prio button { font: .7rem ui-monospace, monospace; font-weight: 600; padding: 0 .22rem; border-radius: 3px; color: var(--muted);
  background: transparent; }
.prio button[aria-pressed="true"] { color: var(--surface); background: var(--muted); }
.prio button.asked, .asked { color: var(--urgent); background: var(--urgent-bg); border-color: var(--urgent); }
.prio button.asked::after { content: " pending"; font-weight: 500; }
"""
SCRIPT = """
document.addEventListener("click", async (ev) => {
  const button = ev.target.closest(".prio button[data-prio]");
  if (!button) return;
  ev.preventDefault(); ev.stopPropagation();
  const group = button.closest(".prio");
  group.querySelectorAll("button").forEach((b) => { b.disabled = true; });
  const sent = await boardFetch("/priority", { method: "POST", headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ token: token(), ticket: group.dataset.ticket, priority: button.dataset.prio }) })
    .finally(() => group.querySelectorAll("button").forEach((b) => { b.disabled = false; }));
  const said = await sent.text();
  if (!sent.ok) { group.title = said; return; }
  document.querySelectorAll(".prio").forEach((g) => { if (g.dataset.ticket !== group.dataset.ticket) return;
    g.querySelectorAll("button").forEach((b) => b.classList.toggle("asked", b === g.querySelector(`[data-prio="${button.dataset.prio}"]`)
      && b.getAttribute("aria-pressed") !== "true")); });
  again();
}, true);
"""
