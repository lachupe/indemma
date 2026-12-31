import json
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent


def differences(expected, found):
    return sorted(name for name in expected.keys() | found.keys() if expected.get(name) != found.get(name))


def output(*command):
    try:
        done = subprocess.run(command, capture_output=True, text=True, timeout=30)
    except (OSError, subprocess.TimeoutExpired):
        return ""
    return done.stdout if done.returncode == 0 else ""


def processor():
    lines = Path("/proc/cpuinfo").read_text().splitlines()
    found = {line.split(":")[0].strip(): line.split(":", 1)[1].strip() for line in lines if ":" in line}
    return found.get("model name", "unknown"), set(found.get("flags", "").split())


def sandbox():
    command = ("bwrap", "--ro-bind", "/", "/", "--proc", "/proc", "--dev", "/dev", "--tmpfs", "/dev/shm",
               "--overlay-src", str(HERE), "--tmp-overlay", str(HERE), "--", "echo", "yes")
    return output(*command).strip() == "yes"


def main():
    name = (HERE / "name").read_text().strip() if (HERE / "name").exists() else "no image"
    model, flags = processor()
    cards = [line.split("=")[1].strip() for line in output("vulkaninfo", "--summary").splitlines() if "deviceName" in line]
    print("image: %s" % name)
    print("processor: %s" % model)
    print("graphics (Vulkan): %s" % (", ".join(cards) or "none"))
    print("sealed bake steps (bwrap): %s" % ("possible" if sandbox() else "not possible here"))
    if not {"avx2", "fma"} <= flags:
        print("numbers: NOT CHECKED, the processor lacks AVX2 or FMA")
        return 1
    import fingerprint
    moved = differences(json.loads((HERE / "fingerprint.json").read_text()), fingerprint.fingerprint())
    print("numbers: %s" % ("DIFFERENT: " + " ".join(moved) if moved else "the same as in the image's record"))
    return 1 if moved else 0


if __name__ == "__main__":
    sys.exit(main())
