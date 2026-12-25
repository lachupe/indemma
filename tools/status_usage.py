"""Local token accounting for the board. Read counters only on demand."""
import collections
import datetime as dt
import html
import json
import re
from pathlib import Path

import agent_cost
import agent_efficiency
import status_providers
import status_store as store


def roster(events, day):
    sessions = {}
    landed = collections.defaultdict(set)
    for event in events:
        key = event.get("session", "")
        if not key.startswith("coordinator-"):
            continue
        if event["kind"] == "session":
            sessions.setdefault(key, event)
        if event["kind"] == "landed" and event.get("landed"):
            landed[key].add(event["landed"][:10])
    return [(e, landed[key]) for key, e in sessions.items() if store.moment(e["at"]).astimezone().date() == day]


def codex(day, home, wanted):
    found = {}
    for path in (home / "sessions" / day.strftime("%Y/%m/%d")).glob("*.jsonl"):
        try:
            with path.open("rb") as stream:
                meta = json.loads(stream.readline())["payload"]
                ident = meta["id"]
                if ident in found or not store.ours(meta["cwd"]):
                    continue
                if ident not in wanted and meta.get("agent_role") != "indemma-reviewer":
                    continue
                start = dt.datetime.fromisoformat(meta["timestamp"])
                found[ident] = (start, None)
                usage, _ = agent_efficiency.measure(stream, start.timestamp(), float("inf"), ())
                if usage["tokens"]:
                    cached = usage["cached_input"]
                    found[ident] = (start, (usage["input"] - cached, cached, usage["output"]))
        except (OSError, ValueError, KeyError, TypeError):
            continue
    return found


def claude(folder, ident):
    if not re.fullmatch(r"[a-f0-9-]{36}", ident):
        return None
    try:
        requests = agent_cost.read_transcript(folder / (ident + ".jsonl"))[0]
    except (OSError, ValueError, TypeError, AttributeError):
        return None
    if requests:
        return (sum(r["input"] + r["write"] for r in requests),
                sum(r["cache_read"] for r in requests), sum(r["output"] for r in requests))


def collect(day, events, home, checkout, accounts=None):
    runs = roster(events, day)
    counters = codex(day, home / ".codex", {event.get("harness_session") for event, _ in runs})
    rows = []
    for event, landed in runs:
        provider = event.get("harness", "Unknown")
        ident = event.get("harness_session") or ""
        usage = None
        if provider == "codex":
            usage = counters.pop(ident, (None, None))[1]
        elif provider in ("prclaude", "claude"):
            profile = ".claudepr" if provider == "prclaude" else ".claude"
            usage = claude(home / profile / "projects" / agent_cost.project_slug(checkout), ident)
        rows.append((store.moment(event["at"]), status_providers.account_name(accounts or {}, provider),
                     event["session"].removeprefix("coordinator-"), usage, landed))
    for ident, (at, usage) in counters.items():
        rows.append((at, status_providers.account_name(accounts or {}, "codex"), ident[:12], usage, None))
    return sorted(rows, reverse=True, key=lambda row: row[0])


def external(day, folder):
    for path in sorted(folder.glob(day.strftime("%Y%m%d-") + "*/manifest.json")):
        try:
            data = json.loads(path.read_text())
            prompt = path.with_name("prompt.md")
            if not prompt.exists():
                continue
            result = path.with_name("ingested.md")
            yield (path.parent.name, ", ".join(data["targets"]), round(len(prompt.read_text()) / 4),
                   round(len(result.read_text()) / 4) if result.exists() else "Pending")
        except (OSError, ValueError, KeyError, TypeError):
            continue


def table(head, rows):
    def cells(values, tag):
        return "".join(f"<{tag}>{v:,}</{tag}>" if isinstance(v, int) else
                       f"<{tag}>{html.escape(str(v))}</{tag}>" for v in values)
    body = "".join(f'<tr>{cells(values, "td")}</tr>' for values in rows)
    if not body:
        return '<p class="dim">No runs recorded for this day.</p>'
    return (f'<div class="table-wrap"><table><thead><tr>{cells(head, "th")}</tr></thead>'
            f'<tbody>{body}</tbody></table></div>')


def render(day, rows, estimates, style, tabs=""):
    groups = collections.defaultdict(list)
    details = []
    tokens = reviews = missing = no_landing = 0
    deliveries = set()
    for at, provider, run, usage, landed in rows:
        role = "Review" if landed is None else "Coordinator"
        group = groups[(role, provider)]
        if usage is None:
            missing += 1
            figures = ("—", "—", "—", "Unavailable")
        else:
            fresh, cached, output = usage
            cost = fresh + output
            figures = (*usage, cost)
            group.append(figures)
            if landed is None:
                reviews += cost
            else:
                tokens += cost
                deliveries.update(landed)
                no_landing += int(not landed)
        result = "—" if landed is None else ", ".join(sorted(landed)) or "No landing recorded"
        details.append((at.astimezone().strftime("%H:%M:%S"), role, provider, run, *figures, result))
    totals = []
    for (role, provider), items in sorted(groups.items()):
        sums = tuple(map(sum, zip(*items, strict=True)))
        totals.append((role, provider, len(items), *(sums or ("—",) * 4),
                       round(sums[-1] / len(items)) if items else "—"))
    cards = [(tokens, "Coordinator tokens"), (reviews, "Reviewer tokens"), (len(deliveries), "Landings"),
             (round(tokens / len(deliveries)) if deliveries else "—", "Tokens per landing"),
             (no_landing, "Runs without landing"), (missing, "Missing counters")]
    tiles = ""
    for value, label in cards:
        amount = format(value, ",") if isinstance(value, int) else value
        tiles += f'<div class="tile"><b>{amount}</b><span>{label}</span></div>'
    columns = ("New input", "Cache reads", "Output", "New + output")
    return f"""<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>Token usage · Indemma</title><style>{style}
main section {{ margin:1rem 0 }} td {{ font-variant-numeric:tabular-nums;white-space:nowrap }}
.tiles {{grid-template-columns:repeat(auto-fit,minmax(10rem,1fr))}} .heading form {{display:flex;gap:.5rem}}
</style><header><div class="shell"><div class="heading"><div><a href="/" data-back>← Back to the board</a><h1>Token usage</h1></div>
<form><input aria-label="Local day" type="date" name="day" value="{day}" required><button>Show day</button></form>
</div>{tabs}</div></header><main class="shell">
<section><h2>{day:%A, %d %B %Y} · Local sessions</h2>
<p>Totals include new input, cache writes and output. Cache reads are shown separately. Billing and quota depend on the provider.</p>
<div class="tiles">{tiles}</div>
<p class="dim">Measured coordinator tokens divided by distinct landed commits from those runs. A run can advance work without landing a commit.</p></section>
<section><h2>Daily usage by provider</h2>
{table(("Role", "Provider", "Measured", *columns, "Mean per run"), totals)}
<p class="dim">Runs are grouped by local start date. Active runs show usage so far. Reviews cover dedicated Codex reviewers only.
Inline reviews stay with the parent run. Missing counters are excluded from totals.</p></section>
<section><h2>External reviews · Estimates</h2>
<p class="dim">Prepared prompts and imported replies at about four characters per token. Excluded from measured totals.</p>
{table(("Review", "Target", "Prompt ≈", "Reply ≈"), estimates)}</section>
<section><h2>Individual runs</h2>
{table(("Start", "Role", "Provider", "Run", *columns, "Landed commits"), details)}</section></main>
<script>document.querySelector("[data-back]").addEventListener("click", (ev) => {{
  let hash = ""; try {{ hash = (JSON.parse(sessionStorage.getItem("indemma-status-view")) || {{}}).hash || ""; }} catch {{}}
  ev.preventDefault(); location.href = "/" + hash;
}});</script></html>"""


def page(day, style, tabs=""):
    import status_dispatch
    import status_workers

    checkout = status_dispatch.read(status_dispatch.folder() / "config.json").get("root") or store.ROOT
    accounts = status_dispatch.read(status_workers.folder() / "state.json")
    rows = collect(day, store.read_events(), Path.home(), checkout, accounts)
    return render(day, rows, external(day, store.storage() / "reports/ext-review"), style, tabs)
