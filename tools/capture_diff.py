#!/usr/bin/env python3
"""Compares two sets of off-screen captures picture by picture (TODO P.1, docs/current/world-streaming.md, "Batching").

    tools/capture_diff.py A_DIR B_DIR [--noise=NOISE_DIR | --tolerance=PCT] [--threshold=8]

For each PNG in both A_DIR and B_DIR, by name: the mean absolute difference per channel (0-255), the share of pixels
that differ by more than --threshold in any channel, and the largest difference. With --noise, NOISE_DIR is a second
run of A's code: the line also gives A against NOISE_DIR, the run-to-run noise, and says "within noise" when B differs
from A by no more than the noise does (the share of differing pixels at most 1.5 times the noise's, plus 0.05%: the
user's tolerance of 2026-10-02 is "within the run-to-run noise of two runs of main"). Exit 1 when a picture is beyond
the noise, or (without --noise) when any pixel differs over the threshold.

With --tolerance=PCT (FEAT.381), for captures taken at a fixed step (--fixed-fps, as the capture scripts run them): a
picture passes when at most PCT % of its pixels differ over the threshold. Two runs of one view on one commit differ
in 0.1-0.6 % of pixels over 8 (arch, 2026-11-27: water 0.12, land 0.16, town 0.6), so 1 is the usual tolerance and a
before/after check needs no second run of main.
"""
import argparse
import os
import sys

import numpy
from PIL import Image


def load(path):
    return numpy.asarray(Image.open(path).convert("RGB"), dtype=numpy.int16)


def compare(a, b, threshold):
    if a.shape != b.shape:
        return None
    d = numpy.abs(a - b)
    worst = d.max(axis=2)
    return {"mean": float(d.mean()), "share": float((worst > threshold).mean() * 100.0), "max": int(worst.max())}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("a")
    parser.add_argument("b")
    parser.add_argument("--noise", default="")
    parser.add_argument("--threshold", type=int, default=8)
    parser.add_argument("--tolerance", type=float, default=-1.0)
    args = parser.parse_args()
    names = sorted(n for n in os.listdir(args.a) if n.endswith(".png") and os.path.exists(os.path.join(args.b, n)))
    if not names:
        print("capture_diff: no picture in both")
        return 1
    bad = 0
    for name in names:
        a = load(os.path.join(args.a, name))
        got = compare(a, load(os.path.join(args.b, name)), args.threshold)
        if got is None:
            print("%-24s sizes differ" % name)
            bad += 1
            continue
        line = "%-24s mean %.3f, %.3f%% pixels over %d, max %d" % (name, got["mean"], got["share"], args.threshold, got["max"])
        noise_path = os.path.join(args.noise, name) if args.noise else ""
        if noise_path and os.path.exists(noise_path):
            noise = compare(a, load(noise_path), args.threshold)
            within = noise is not None and got["share"] <= noise["share"] * 1.5 + 0.05
            line += "; noise mean %.3f, %.3f%% -> %s" % (noise["mean"], noise["share"], "within noise" if within else "BEYOND NOISE")
            bad += 0 if within else 1
        elif args.tolerance >= 0.0:
            within = got["share"] <= args.tolerance
            line += " -> %s" % ("within tolerance" if within else "BEYOND TOLERANCE")
            bad += 0 if within else 1
        else:
            bad += 1 if got["share"] > 0.0 else 0
        print(line)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
