import argparse
import concurrent.futures
import contextlib
import datetime
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import threading
import time
import uuid
from pathlib import Path
from zoneinfo import ZoneInfo

import agent_types
from status_service import IDENTITY_KEYS

LABELS = {"codex": "Codex", "claude": "Claude", "prclaude": "prclaude", "antigravity": "Antigravity"}
MODELS = {"codex": "gpt-6.3-astra", "claude": "sonnet", "prclaude": "sonnet", "antigravity": "gemini-4-neon-medium"}
COORDINATOR_MODELS = {"codex": "gpt-6.2-sol", "claude": "sonnet", "prclaude": "sonnet", "antigravity": "gemini-helium-medium"}
TIERS = {"standard": MODELS, "coordinator": COORDINATOR_MODELS,
         "check": {**COORDINATOR_MODELS, "claude": "haiku", "prclaude": "haiku"}}
ROLES = ("workers", "coordinator")
CLAUDE_LIKE = ("claude", "prclaude")
EFFORTS = ("low", "medium", "high", "xhigh", "max")
INTERVAL = 600
WINDOWS = {300: "5h", 10080: "weekly"}
STALE = 30 * 60


def reading(windows: list, at: float) -> dict:
    result = {}
    for value in windows:
        if not isinstance(value, dict):
            continue
        minutes = value.get("window_minutes")
        used = value.get("used_percent")
        reset = value.get("resets_at")
        if (type(minutes) is int and minutes in WINDOWS and type(used) in (float, int)
                and 0 <= used <= 100 and type(reset) is int and 0 < reset < 2**34):
            result[WINDOWS[minutes]] = {"used": used, "reset": reset, "at": int(at)}
    return result


def valid_names(names):
    return isinstance(names, dict) and set(names) == set(LABELS) and all(
        isinstance(value, str) and value == value.strip() and 1 <= len(value) <= 32 and value.isprintable()
        and (value.casefold() == key or value.casefold() not in LABELS)
        for key, value in names.items()) and len({v.casefold() for v in names.values()}) == len(names)


def account_name(data, key):
    return data.get("nicknames", LABELS).get(key, key)


def preferences(data):
    return data.get("routing", {"workers": ["codex", "claude"] if data["settings"]["claude"] else ["codex"],
                                "coordinator": ["codex"]})


def valid(routes):
    return isinstance(routes, dict) and set(routes) == set(ROLES) and all(
        isinstance(row, list) and all(isinstance(n, str) and n in LABELS for n in row)
        and len(set(row)) == len(row) for row in routes.values()) and bool(routes["coordinator"])


def environment(name, env):
    env = dict(env)
    if name in ("claude", "prclaude"):
        env["CLAUDE_CONFIG_DIR"] = str(Path.home() / (".claudepr" if name == "prclaude" else ".claude"))
        for key in ("ANTHROPIC_API_KEY", "ANTHROPIC_AUTH_TOKEN", "CLAUDE_CODE_OAUTH_TOKEN", "ANTHROPIC_BASE_URL"):
            env.pop(key, None)
    return env


def claude_windows(result, now):
    if result.get("num_turns") != 0 or result.get("is_error"):
        return {}
    samples = []
    for line in result["result"].splitlines():
        match = re.fullmatch(r"Current (session|week \(all models\)): (\d+)% used · resets (.+) \(([^()]+)\)", line.strip())
        if not match:
            continue
        period, used, stamp, zone = match.groups()
        tz = ZoneInfo(zone)
        local = datetime.datetime.fromtimestamp(now, tz)
        for fmt in ("%b %d, %I:%M%p", "%b %d, %I%p", "%I:%M%p", "%I%p"):
            try:
                reset = datetime.datetime.strptime(f"{local.year} {stamp}", "%Y " + fmt).replace(tzinfo=tz)
            except ValueError:
                continue
            if "%d" not in fmt:
                reset = reset.replace(month=local.month, day=local.day)
                if reset <= local:
                    reset += datetime.timedelta(days=1)
            elif reset < local and local.month == 12 and reset.month == 1:
                reset = reset.replace(year=local.year+1)
            minutes = 300 if period == "session" else 10080
            if 0 < (reset - local).total_seconds() <= minutes * 60 + 120:
                samples.append(dict(window_minutes=minutes, used_percent=int(used), resets_at=int(reset.timestamp())))
            break
    return reading(samples, now)


def agy_groups(result, now):
    groups = {}
    for group in result["command"]["data"]["groups"]:
        windows = []
        for bucket in group["buckets"]:
            if bucket.get("disabled"):
                continue
            prefix = bucket["id"].split("-")[0]
            fraction = bucket["remaining_fraction"]
            if prefix not in ("gemini", "3p") or type(fraction) not in (int, float) or not 0 <= fraction <= 1:
                continue
            reset = datetime.datetime.fromisoformat(bucket["reset_time"]).timestamp()
            windows.append(dict(window_minutes={"weekly": 10080, "5h": 300}[bucket["window"]],
                                used_percent=round(100*(1-fraction), 2), resets_at=int(reset)))
        if windows:
            groups[prefix] = reading(windows, now)
    return groups


def codex_windows():
    with subprocess.Popen(["codex", "app-server"], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                          stderr=subprocess.DEVNULL, text=True) as proc:
        timer = threading.Timer(18, proc.kill)
        timer.start()
        try:
            for request in (dict(id=1, method="initialize", params={"clientInfo": {"name": "indemma", "version": "1"}}),
                            dict(method="initialized"), dict(id=2, method="account/rateLimits/read", params={})):
                print(json.dumps(request), file=proc.stdin, flush=True)
                if "id" not in request:
                    continue
                for line in proc.stdout:
                    reply = json.loads(line)
                    if reply.get("id") == request["id"]:
                        break
                else:
                    return {}
            limits = reply["result"]["rateLimits"]
            return reading([dict(window_minutes=w["windowDurationMins"], used_percent=w["usedPercent"],
                                 resets_at=w["resetsAt"]) for w in
                            (limits.get("primary"), limits.get("secondary")) if w], time.time())
        finally:
            timer.cancel()
            proc.kill()


def probe(name):
    exe = {"prclaude": "claude", "antigravity": "agy"}.get(name, name)
    result = dict(installed=bool(shutil.which(exe)), windows={})
    if not result["installed"]:
        return result
    with contextlib.suppress(OSError, ValueError, TypeError, AttributeError, KeyError, OverflowError, subprocess.SubprocessError):
        if name == "codex":
            result["windows"] = codex_windows()
        else:
            args = ["agy", "usage", "--json"] if name == "antigravity" else [
                "claude", "--safe-mode", "-p", "--tools", "", "--no-session-persistence", "--output-format", "json",
                "--max-turns", "1", "/usage"]
            done = subprocess.run(args, stdin=subprocess.DEVNULL, capture_output=True, timeout=30, check=True,
                                  env=environment(name, os.environ))
            raw = json.loads(done.stdout)
            if name == "antigravity":
                groups = agy_groups(raw, time.time())
                result["groups"] = groups
                candidates = {key: windows for key, windows in groups.items() if "weekly" in windows
                              and all(w["reset"] > time.time() for w in windows.values())}
                if candidates:
                    group = min(candidates, key=lambda g: max(w["used"] for w in candidates[g].values()))
                    result.update(group=group, windows=candidates[group])
            else:
                result["windows"] = claude_windows(raw, time.time())
    return result


def scan():
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        return dict(zip(LABELS, pool.map(probe, LABELS)))


def available(name, provider, reserve, now, running=0):
    windows = provider.get("windows", {})
    if not provider.get("installed"):
        return "CLI not installed"
    if "weekly" not in windows:
        return "Usage unknown"
    if any(not (-60 <= now - w["at"] <= STALE and now < w["reset"]
                and 0 <= w["used"] <= 100) for w in windows.values()):
        return "Refresh needed"
    margin = 100 - max(w["used"] for w in windows.values()) - reserve
    if margin <= 0:
        return "At or below reserve"
    if running and margin < 20:
        return "One active run allowed"
    return ""


MAX_PARALLEL = 10
WORKER_LIMITS = {"parallel": 2, "starts": None, "topics": None, "reserve": None}
WINDOW = 5 * 3600


def valid_allowances(rows):
    return isinstance(rows, dict) and set(rows) == set(LABELS) and all(
        isinstance(row, dict) and set(row) == set(WORKER_LIMITS) and all(
            (value is None and WORKER_LIMITS[key] is None) or
            (type(value) is int and 0 <= value <= {"parallel": MAX_PARALLEL, "reserve": 100}.get(key, 999))
            for key, value in row.items()) for row in rows.values())


def worker_usage(data, name, now):
    recent = [j for j in data["jobs"] if j.get("provider") == name and
              j.get("started") is not None and j["started"] > now - WINDOW]
    return len(recent), {j["topic"] for j in recent}


def worker_status(data, name, provider, now, count, topic=None):
    row = data.get("allowances", {}).get(name, WORKER_LIMITS)
    if count >= row["parallel"]:
        return "Parallel limit reached" if row["parallel"] else "Paused"
    starts, topics = worker_usage(data, name, now)
    if row["starts"] is not None and starts >= row["starts"]:
        return "Session limit reached"
    if row["topics"] is not None and (not row["topics"] or
            topic is not None and topic not in topics and len(topics) >= row["topics"]):
        return "Topic limit reached"
    if any(j.get("provider") == name and j.get("failed") and now - j["finished"] < 900 for j in data["jobs"]):
        return "Cooling down after failure"
    reserve = data["settings"]["reserve"] if row["reserve"] is None else row["reserve"]
    return available(name, provider, reserve, now, count)


def choose(data, role, capacity, now, active=(), topic=None):
    options = []
    for name in preferences(data)[role]:
        count = sum(j["provider"] == name for j in active)
        if role == "workers":
            if worker_status(data, name, capacity.get(name, {}), now, count, topic):
                continue
        elif available(name, capacity.get(name, {}), data["settings"]["reserve"], now, count):
            continue
        if "routing" in data or role != "workers":
            return name
        used = max(w["used"] for w in capacity[name]["windows"].values())
        options.append((100 - used - 10 * count, name == "codex", name))
    return max(options)[2] if options else None


def model(name, provider, tier="standard"):
    if name == "antigravity" and provider.get("group") == "3p":
        return "claude-sonnet-5-5-medium"
    return TIERS[tier][name]


def worker_environment(provider, session, name, env, ticket=None):
    drop = set(IDENTITY_KEYS) | {"INDEMMA_COORDINATOR_RUN", "INDEMMA_TICKET", "SCRATCH", "TMPDIR"}
    env = {key: value for key, value in env.items() if key not in drop}
    env = environment(provider, env)
    env.update(INDEMMA_SESSION_ID=session, INDEMMA_SESSION_NAME=name, INDEMMA_HARNESS=provider, INDEMMA_WAKE="adapter")
    if ticket:
        env["INDEMMA_TICKET"] = ticket
    return env


def prompted(provider, argv, prompt):
    if provider == "antigravity":
        return [*argv, f"--print={prompt}"], None
    return argv, prompt


def alternate_command(provider, selected_model, prompt, coordinator=False):
    if provider == "antigravity":
        argv = ["agy", "--model", selected_model, "--mode", "auto" if coordinator else "accept-edits",
                "--output-format", "text" if coordinator else "stream-json",
                "--print-timeout", "18m" if coordinator else "29m"]
        if coordinator:
            argv += ["--effort", "medium"]
        return prompted(provider, argv, prompt)
    if provider not in ("claude", "prclaude"):
        raise ValueError("Unsupported profile")
    base = ["claude", "-p", "--model", selected_model]
    if coordinator:
        return base + ["--effort", "low", "--permission-mode", "auto", "--output-format", "text"], prompt
    return base + ["--permission-mode", "auto", "--output-format", "stream-json", "--verbose",
                   "--tools", "Bash,Read,Glob,Grep,Edit,Write", "--strict-mcp-config", "--disallowedTools=mcp__*"], prompt


def typed_command(provider, kind, selected_model, prompt, *, agent=None, effort=""):
    agent = agent or agent_types.named(kind)
    if provider == "codex":
        return ["codex", "exec", "--sandbox", agent_types.sandbox(agent), "-c", 'approval_policy="never"',
                "-c", f"developer_instructions={agent_types.quoted(agent.card)}",
                "-c", f"model_auto_compact_token_limit={agent.compact}",
                "-c", f"web_search={agent_types.quoted('live' if 'web' in agent.tools else 'disabled')}",
                "--model", selected_model, "--json", "-"], prompt
    if provider == "antigravity":
        return prompted(provider, ["agy", "--agent", agent.name, "--model", selected_model, "--mode", agent_types.agy_mode(agent),
                                   "--output-format", "stream-json", "--print-timeout", "29m"], prompt)
    if provider not in ("claude", "prclaude"):
        raise ValueError("Unsupported profile")
    return ["claude", "-p", "--agent", agent.name, "--model", selected_model, *(["--effort", effort] if effort else []),
            "--permission-mode", "auto",
            "--output-format", "stream-json", "--verbose", "--strict-mcp-config", "--disallowedTools=mcp__*"], prompt


def start(provider, kind, ident, files=(), task="", dry_run=False, selected_model="", effort=""):
    import context_pack
    if kind not in context_pack.types():
        print(f"status_providers: unknown type {kind!r}; types: {', '.join(context_pack.types())}", file=sys.stderr)
        return 2
    agent = context_pack.worker(kind, ident)
    prompt = context_pack.pack(kind, ident, list(files) or context_pack.named_files(ident), task, agent=agent)
    if effort and provider not in CLAUDE_LIKE:
        print(f"status_providers: --effort is for {' and '.join(CLAUDE_LIKE)}", file=sys.stderr)
        return 2
    argv, stdin = typed_command(provider, kind, selected_model or model(provider, {}, agent.tier), prompt, agent=agent, effort=effort)
    if dry_run:
        print(shlex.join(argv))
        sys.stdout.write(stdin or "")
        return 0
    if kind == "reviewer":
        import status_store
        status_store.emit("review", {"ticket": ident, "phase": "asked", "provider": provider}, root=Path(__file__).resolve().parent.parent)
    env = worker_environment(
        provider,
        f"worker-{kind}-{ident}-{uuid.uuid4().hex[:8]}",
        f"{LABELS[provider]} {kind} {ident}",
        os.environ,
        ticket=ident,
    )
    return subprocess.run(argv, input=stdin, text=True, env=env).returncode


def main(argv=None):
    parser = argparse.ArgumentParser(description="Start a typed worker (ADR 0412, FEAT.656) on any provider: "
                                                 "the context pack as its prompt, the type's limits in that provider's form.")
    sub = parser.add_subparsers(dest="command", required=True)
    begin = sub.add_parser("start")
    begin.add_argument("provider", choices=list(LABELS))
    begin.add_argument("kind")
    begin.add_argument("ident")
    begin.add_argument("--files", default="")
    begin.add_argument("--task", default="")
    begin.add_argument("--model", default="", help="this start's model in place of the type's tier, e.g. opus")
    begin.add_argument("--effort", default="", choices=("", *EFFORTS))
    begin.add_argument("--dry-run", action="store_true")
    args = parser.parse_args(argv)
    return start(args.provider, args.kind, args.ident, [f for f in args.files.split(",") if f], args.task, args.dry_run,
                 args.model, args.effort)


if __name__ == "__main__":
    sys.exit(main())
