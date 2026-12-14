"""Report imports from every process, without changing collection or scheduling."""
import hashlib
import importlib.metadata
import json
import os
from pathlib import Path
import sys
import zipfile

import pytest
import _pytest.nodes
import xdist

LOG = Path("/tmp/replay-imports.jsonl")


def pytest_sessionstart(session):
    config = session.config
    role = getattr(config, "workerinput", {}).get("workerid")
    if role is None:
        role = "controller" if config.option.dist == "loadgroup" else "acceptance"
    dist = importlib.metadata.distribution("pytest")
    digest = json.loads(dist.read_text("direct_url.json"))["archive_info"]["hashes"]["sha256"]
    with Path("/inputs/change.whl").open("rb") as stream:
        if hashlib.file_digest(stream, "sha256").hexdigest() != digest:
            raise RuntimeError("pytest wheel mismatch")
    with zipfile.ZipFile("/inputs/change.whl") as wheel:
        for module in (pytest, _pytest.nodes):
            path = Path(module.__file__)
            if path.read_bytes() != wheel.read(path.relative_to(dist.locate_file("")).as_posix()):
                raise RuntimeError(f"unmatched import {path}")
    with LOG.open("a") as stream:
        print(json.dumps(dict(role=role, pid=os.getpid(), python=sys.executable,
                              version=sys.version.split()[0], sha256=digest,
                              pytest=pytest.__version__, path=pytest.__file__,
                              nodes=_pytest.nodes.__file__, xdist=xdist.__version__,
                              plugin=xdist.__file__)), file=stream)


def pytest_sessionfinish(session):
    if not hasattr(session.config, "workerinput") and session.config.option.dist == "no":
        for line in LOG.read_text().splitlines():
            print("REPLAY_IMPORT", line)
