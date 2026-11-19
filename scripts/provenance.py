"""Identify this source tree, including a git archive extracted inside another repo."""
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]

def revision():
    if (ROOT / ".git").exists():
        return subprocess.check_output(["git", "-C", str(ROOT), "rev-parse", "HEAD"], text=True).strip()
    marker = ROOT / "ARCHIVE_REVISION"
    value = marker.read_text().strip() if marker.exists() else ""
    return value if len(value) == 40 else "unversioned (see source hashes)"
