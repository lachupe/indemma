#!/usr/bin/env python3
"""tools/perf_quick.sh's summary of a Godot log: Godot's --print-fps and --gpu-profile output, the second half of the run.

    tools/perf_quick_summary.py GODOT.LOG

--print-fps prints "Project FPS: N (M mspf)" once a second; --gpu-profile prints "GPU PROFILE (total N ms):" and a
tab-indented "-Pass: N ms" line per render pass, about once a second. The first half of the run (loading, the first
shaders) is left out of both.
"""
import re
import statistics
import sys


def fps_line(text: str) -> str:
    fps = [int(m.group(1)) for m in re.finditer(r"Project FPS: (\d+)", text)]
    if not fps:
        return "print-fps: no samples (the run ended before a second of frames, or nothing was drawn)"
    late = fps[len(fps) // 2:] or fps
    return f"print-fps: {len(fps)} samples; second half mean {statistics.mean(late):.1f}, min {min(late)}, max {max(late)}"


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


def gpu_lines(text: str, top: int = 8) -> list[str]:
    tables = gpu_tables(text)
    late = [t for t in tables[len(tables) // 2:] if t["total"] > 0]
    if not late:
        return ["gpu-profile: no tables (headless, or --no-gpu-profile)"]
    names = {k for t in late for k in t if k != "total"}
    means = {k: statistics.mean(t.get(k, 0.0) for t in late) for k in names}
    lines = [f"gpu-profile: {len(late)} tables in the second half; total mean {statistics.mean(t['total'] for t in late):.2f} ms, "
             f"max {max(t['total'] for t in late):.2f} ms"]
    for name in sorted(means, key=lambda k: -means[k])[:top]:
        lines.append(f"gpu-profile:   {name:40} {means[name]:.3f} ms")
    return lines


def main() -> int:
    text = open(sys.argv[1], encoding="utf-8", errors="replace").read()
    print(fps_line(text))
    print("\n".join(gpu_lines(text)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
