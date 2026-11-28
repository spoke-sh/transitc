"""Paths for compiler journeys that also import the separate native test tree."""
import os
from pathlib import Path

# Native fixtures resolve their own runner.paths.ROOT after selecting Transit.
ROOT = Path(__file__).resolve().parents[2]


def database_parent(default="/var/tmp"):
    return os.environ.get("TRANSITC_TEST_DATABASE_ROOT", default)
