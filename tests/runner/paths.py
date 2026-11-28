"""Repository coordinates shared by test drivers, independent of their depth."""
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TESTS = ROOT / "tests"


def database_parent(default="/var/tmp"):
    """Parent of fresh installed Transit databases for this qualification run."""
    return os.environ.get("TRANSITC_TEST_DATABASE_ROOT", default)
