"""Run D1-D9, negative controls and optional lockstep against the tagged source."""
import argparse
import gzip
import hashlib
import json
from pathlib import Path
import os
import shutil
from reference import reference_sources
from regress import ROOT, RTL, run, version
from provenance import revision

os.chdir(ROOT)
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--out", type=Path, default=Path("build/diagnostics"))
parser.add_argument("--compare", action="store_true")
args = parser.parse_args()
out = args.out
out.mkdir(exist_ok=True, parents=True)
(out/"summary.json").unlink(missing_ok=True)
sources = [Path("tb/tb_diag.sv"),Path("tb/diag_check.sv")]
compile_cmd = ["iverilog","-g2012","-Wall","-Wno-timescale","-s","tb_diag"]
base_hashes = {}
if args.compare:
    generated, base_hashes = reference_sources(out)
    sources += [generated,Path("tb/base_compare.sv")]
    compile_cmd += ["-DCOMPARE_BASE"]
summary = {"git_commit": revision(), "baseline_sha256": base_hashes,
           "iverilog": version(["iverilog","-V"]), "vvp": version(["vvp","-V"]),
           "sources_sha256": {str(p): hashlib.sha256(p.read_bytes()).hexdigest()
                              for p in [*RTL,*sources]}, "cases": {}}
for width, threshold in [(16,16),(4,1),(4,15),(4,0),(4,16)]:
    name = f"w{width}_t{threshold}"
    binary = out/(name+".vvp")
    cmd = [*compile_cmd,f"-Ptb_diag.W={width}",f"-Ptb_diag.T={threshold}",
           "-o",binary,*RTL,*sources]
    if threshold not in range(1, 1<<width):
        run(cmd,out/(name+".compile.log"),"INVALID_STALL_WIDTH_OR_THRESHOLD")
        summary["cases"][name]="EXPECTED_ELABORATION_FAIL"
        continue
    run(cmd,out/(name+".compile.log"))
    wave = out/(name+".vcd")
    cmd = ["vvp",binary]
    if width==16:
        cmd.append(f"+wave={wave}")
    output=run(cmd,out/(name+".log"))
    labels = [f"D{i} PASS" for i in (*range(1,9),11)] if width==16 else ["D9 PASS"]
    if not all(label in output for label in labels+["DIAG_PASS"]) or "FAIL" in output:
        raise SystemExit(f"Incomplete directed test {name}")
    summary["cases"][name]=labels
    if width==16:
        with wave.open("rb") as src,gzip.open(str(wave)+".gz","wb") as dst:
            shutil.copyfileobj(src,dst)
        wave.unlink()
diag=Path("rtl/fifo_bp_diag.v")
source=diag.read_text()
anchor="stall_len == STALL_TIMEOUT_THRESHOLD-1"
assert source.count(anchor)==1
mutant=out/"early_mutant.v"
mutant.write_text(source.replace(anchor,"stall_len == STALL_TIMEOUT_THRESHOLD-2"))
binary=out/"negative.vvp"
run([*compile_cmd,"-o",binary,*[mutant if p==diag else p for p in RTL],*sources],
    out/"negative.compile.log")
run(["vvp",binary],out/"negative.log","FAIL DIAG")
mutant.unlink()
summary["negative"]="EXPECTED_FAIL: EARLY_THRESHOLD"
(out/"summary.json").write_text(json.dumps(summary,indent=2)+"\n")
