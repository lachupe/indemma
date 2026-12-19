import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def copy_status_tools(target: Path) -> None:
    target.mkdir(parents=True, exist_ok=True)
    for source in [*(ROOT / "tools").glob("status*.py"), ROOT / "tools/records.py"]:
        shutil.copy(source, target / source.name)
