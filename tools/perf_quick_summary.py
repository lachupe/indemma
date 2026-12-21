#!/usr/bin/env python3
"""tools/perf_quick.sh's summary of a Godot log: Godot's --print-fps and --gpu-profile output, the second half of the run.

    tools/perf_quick_summary.py GODOT.LOG

--print-fps prints "Project FPS: N (M mspf)" once a second; --gpu-profile prints "GPU PROFILE (total N ms):" and a
tab-indented "-Pass: N ms" line per render pass, about once a second. The first half of the run (loading, the first
shaders) is left out of both.
"""
import argparse
import json
import re
import statistics
import sys


def fps_line(text: str) -> str:
    fps = [int(m.group(1)) for m in re.finditer(r"Project FPS: (\d+)", text)]
    if not fps:
        return "print-fps: no samples (the run ended before a second of frames, or nothing was drawn)"
    late = fps[len(fps) // 2:] or fps
    return f"print-fps: {len(fps)} samples; second half mean {statistics.mean(late):.1f}, min {min(late)}, max {max(late)}"


STAMP = re.compile(r"^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}) ")


def log_window(text: str, start: str = "", end: str = "") -> str:
    lines = []
    for line in text.splitlines():
        stamp = STAMP.match(line)
        if stamp:
            if (start and stamp[1] < start) or (end and stamp[1] >= end):
                continue
            lines.append(line[stamp.end():])
        elif not start and not end:
            lines.append(line)
    return "\n".join(lines)


def devices(text: str) -> list[str]:
    samples: dict[int, list[dict]] = {}
    for line in text.splitlines():
        if not line.startswith("GPU TELEMETRY {"):
            continue
        try:
            row = json.loads(line.removeprefix("GPU TELEMETRY "))
        except json.JSONDecodeError:
            continue
        if isinstance(row, dict) and type(row.get("index")) is int:
            samples.setdefault(row["index"], []).append(row)
    result = []
    for index, rows in sorted(samples.items()):
        fields = []
        for key in ("graphics_mhz", "memory_mhz", "utilization_pct", "power_w", "temperature_c", "vram_mib"):
            values = [row[key] for row in rows if type(row.get(key)) in (int, float)]
            if values:
                fields.append(f"{key}={statistics.mean(values):.1f}")
        result.append(f"GPU {index} ({len(rows)} readings, means) " + " ".join(fields))
    return result


def gpu_tables(text: str) -> list[dict[str, float]]:
    tables: list[dict[str, float]] = []
    current: dict[str, float] | None = None
    for line in text.splitlines():
        head = re.match(r"GPU PROFILE \(total ([0-9.]+)ms\)", line)
        if head:
            current = {"total": float(head.group(1))}
            tables.append(current)
            continue
        row = re.match(r"\t-(.+): ([0-9.]+)ms", line)
        if row and current is not None:
            current[row.group(1)] = float(row.group(2))
        elif not line.startswith("\t"):
            current = None
    return tables


def gpu_lines(text: str, top: int = 8, *, whole: bool = False) -> list[str]:
    tables = gpu_tables(text)
    selected = tables if whole else tables[len(tables) // 2:]
    period = "selection" if whole else "second half"
    late = [t for t in selected if t["total"] > 0]
    if not late:
        return ["gpu-profile: no tables (headless, or --no-gpu-profile)"]
    names = {k for t in late for k in t if k != "total"}
    means = {k: statistics.mean(t.get(k, 0.0) for t in late) for k in names}
    lines = [f"gpu-profile: {len(late)} tables in the {period}; total mean {statistics.mean(t['total'] for t in late):.2f} ms, "
             f"max {max(t['total'] for t in late):.2f} ms"]
    for name in sorted(means, key=lambda k: -means[k])[:top]:
        lines.append(f"gpu-profile:   {name:40} {means[name]:.3f} ms")
    return lines


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("log")
    parser.add_argument("--start", default="")
    parser.add_argument("--end", default="")
    args = parser.parse_args()
    with open(args.log, encoding="utf-8", errors="replace") as stream:
        raw = stream.read()
    text = log_window(raw, args.start, args.end)
    game = bool(args.start or args.end or re.search(r"^\d{4}-.*? GPU PROFILE ", raw, re.MULTILINE))
    if not game:
        print(fps_line(text))
    for line in gpu_lines(text, whole=game) + devices(text):
        print(line)
    return 0


if __name__ == "__main__":
    sys.exit(main())
