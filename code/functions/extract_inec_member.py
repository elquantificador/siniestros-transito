"""Copy the single data table from an INEC ZIP to a stable local filename."""

import os
import sys
import tempfile
import zipfile
from pathlib import Path


archive = Path(sys.argv[1])
destination = Path(sys.argv[2])
extension = sys.argv[3].lower()

if destination.exists():
    sys.exit(0)

with zipfile.ZipFile(archive) as source:
    members = [
        member for member in source.infolist()
        if not member.is_dir() and member.filename.lower().endswith(extension)
    ]
    if len(members) != 1:
        raise ValueError(
            f"Expected one {extension} file in {archive}, found {len(members)}"
        )

    destination.parent.mkdir(parents=True, exist_ok=True)
    descriptor, temporary_name = tempfile.mkstemp(
        prefix="inec_extract_", dir=destination.parent
    )
    try:
        with os.fdopen(descriptor, "wb") as target, source.open(members[0]) as original:
            while block := original.read(1024 * 1024):
                target.write(block)
        os.replace(temporary_name, destination)
    finally:
        if os.path.exists(temporary_name):
            os.unlink(temporary_name)
