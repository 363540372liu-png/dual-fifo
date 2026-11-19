"""Make a namespace-isolated simulator copy of every frozen baseline RTL module."""
import hashlib
from pathlib import Path
import re
import tarfile

ARCHIVE = Path("reference/fifo-base-v1.0-rtl.tar.gz")

def reference_sources(out):
    with tarfile.open(ARCHIVE) as archive:
        files = {m.name: archive.extractfile(m).read() for m in archive
                 if m.isfile() and m.name.endswith(".v")}
    hashes = {name: hashlib.sha256(data).hexdigest() for name, data in files.items()}
    joined = "\n".join(data.decode() for data in files.values())
    modules = re.findall(r"^module (\w+)", joined, re.M)
    generated = out / "base_modules.sv"
    generated.write_text(re.sub(r"\b(" + "|".join(modules) + r")\b", r"base_\1", joined))
    return generated, hashes
