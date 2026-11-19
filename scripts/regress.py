#!/usr/bin/env python3
"""Compile the checked-out sources, run the acceptance matrix and record provenance."""
import argparse
from provenance import revision
import gzip
import hashlib
import json
import re
import shutil
import shlex
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RTL = sorted(p.relative_to(ROOT) for p in (ROOT / "rtl").glob("*.v"))
CHECKER = Path("tb/fifo_check.sv")
TOP = Path("tb/tb_dual_fifo.sv")
PASS = "FIFO_REGRESSION_PASS errors=0"
# name, synchronizer stages, phase, seed, clock profile, groups, AF, AE
CASES = [
    ("nominal_coincident", 2, 0, 17, 0, 6000, 224, 32),
    ("nominal_near", 2, 1, 101, 0, 6000, 224, 32),
    ("nominal_offset", 2, 2, 2027, 0, 6000, 224, 32),
    ("nominal_s3", 3, 0, 17, 0, 6000, 224, 32),
    ("extreme_s2", 2, 0, 501, 1, 6000, 224, 32),
    ("extreme_s3", 3, 0, 501, 1, 6000, 224, 32),
    ("stress_s3", 3, 2, 737, 0, 30000, 224, 32),
    ("alternate_thresholds", 2, 2, 991, 0, 6000, 200, 24),
]


def version(command):
    output = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            text=True, check=True).stdout
    return output.splitlines()[0]


def run(command, logfile, expect=None):
    command = [str(part) for part in command]
    printed = shlex.join(command)
    print(printed, flush=True)
    try:
        result = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                text=True, timeout=180)
    except subprocess.TimeoutExpired as error:
        logfile.write_bytes((f"$ {printed}\nTIMEOUT\n").encode() + (error.stdout or b""))
        raise SystemExit(f"Timeout. See {logfile}") from error

    logfile.write_text(f"$ {printed}\n{result.stdout}", encoding="utf-8")
    if expect is None:
        ok = result.returncode == 0
    elif expect == PASS:
        ok = (result.returncode == 0 and result.stdout.count(PASS) == 1 and
              re.findall(r"^SCENARIO (6\.[1-6]) PASS", result.stdout, re.M) ==
              [f"6.{i}" for i in range(1, 7)] and
              result.stdout.count("\nCOVER ch=") == 2 and
              result.stdout.count("\nMIX ch=") == 2 and
              result.stdout.count("RESET_RESTART PASS") == 1 and
              "FAIL" not in result.stdout)
    else:
        ok = result.returncode != 0 and expect in result.stdout and PASS not in result.stdout
    if not ok:
        raise SystemExit(f"Unexpected result ({result.returncode}). See {logfile}")
    return result.stdout


def numeric_records(output, label):
    return [
        {key: int(value) for key, value in re.findall(r"(\w+)=(\d+)", line)}
        for line in output.splitlines() if line.startswith(f"{label} ")
    ]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=Path("build/regression"))
    parser.add_argument("--waves", type=Path, help="write a compressed nominal VCD to this directory")
    parser.add_argument("--case", choices=[case[0] for case in CASES])
    parser.add_argument("--compare", action="store_true", help="lockstep baseline with random stall bursts")
    args = parser.parse_args()
    out = args.out
    out.mkdir(parents=True, exist_ok=True)
    for stale in ("summary.json", "regression.log"):
        (out / stale).unlink(missing_ok=True)

    base = ["iverilog", "-g2012", "-Wall", "-Wno-timescale", "-s", "tb_dual_fifo"]
    base.append("tb/diag_check.sv")
    baseline_hashes = {}
    if args.compare:
        from reference import reference_sources
        generated, baseline_hashes = reference_sources(out)
        base.extend(["-DCOMPARE_BASE", str(generated), "tb/base_compare.sv"])
    run(["iverilog", "-g2001", "-Wall", "-s", "dual_async_fifo", "-t", "null", *RTL],
        out / "rtl_compile.log")
    metadata = {
        "git_commit": revision(),
        "iverilog": version(["iverilog", "-V"]),
        "vvp": version(["vvp", "-V"]),
        "sources_sha256": {str(p): hashlib.sha256(p.read_bytes()).hexdigest()
                           for p in [*RTL, CHECKER, TOP, Path("tb/diag_check.sv"), Path("tb/base_compare.sv"), Path("scripts/regress.py")]},
        "baseline_sha256": baseline_hashes,
        "cases": {},
    }
    (out / "provenance.json").write_text(json.dumps(metadata, indent=2) + "\n", encoding="utf-8")
    for name, stages, phase, seed, profile, groups, af, ae in CASES:
        if args.case and name != args.case:
            continue
        binary = out / f"{name}.vvp"
        run([*base, f"-Ptb_dual_fifo.STAGES={stages}", f"-Ptb_dual_fifo.AF={af}",
             f"-Ptb_dual_fifo.AE={ae}", "-o", binary, *RTL, CHECKER, TOP],
            out / f"{name}.compile.log")
        command = ["vvp", binary, f"+seed={seed}", f"+phase={phase}", f"+groups={groups}",
                   f"+profile={profile}"]
        if args.compare:
            command.append("+diag_bursts")
        vcd = out / f"{name}.vcd"
        dump = args.waves and name == "nominal_coincident"
        if dump:
            command.append(f"+wave={vcd}")
        output = run(command, out / f"{name}.log", PASS)
        if dump:
            args.waves.mkdir(parents=True, exist_ok=True)
            with vcd.open("rb") as source, (args.waves / f"{name}.vcd.gz").open("wb") as dest:
                with gzip.GzipFile(filename="", mode="wb", fileobj=dest, mtime=0) as archive:
                    shutil.copyfileobj(source, archive)
            vcd.unlink()
        metadata["cases"][name] = {
            "result": "PASS",
            **{label.lower(): numeric_records(output, label)
               for label in ("CONFIG", "MIX", "MODE", "THROUGHPUT", "PHASE", "COVER")},
        }

    if not args.case:
        source = CHECKER.read_text(encoding="utf-8")
        original = "expected_word = queue_mem[accepted_r % DEPTH];"
        replacement = original + "\n                if (CH == 0 && r_req && r_ready) expected_word ^= 32'h1;"
        if source.count(original) != 1:
            raise SystemExit("Negative control anchor did not match exactly once")
        mutant = out / "negative_checker.sv"
        mutant.write_text(source.replace(original, replacement), encoding="utf-8")
        binary = out / "negative_compare.vvp"
        run([*base, "-o", binary, *RTL, mutant, TOP], out / "negative_compare.compile.log")
        run(["vvp", binary, "+seed=17"], out / "negative_compare.log", "FAIL SCOREBOARD_DATA")
        mutant.unlink()
        core = Path("rtl/async_fifo.v")
        source = core.read_text(encoding="utf-8")
        original = "assign r_data = r_valid ? head : last_read;"
        replacement = "assign r_data = (r_valid || (r_active && reads != 0)) ? head : last_read;"
        if source.count(original) != 1:
            raise SystemExit("Negative RTL anchor did not match exactly once")
        mutant = out / "negative_hold.v"
        mutant.write_text(source.replace(original, replacement), encoding="utf-8")
        binary = out / "negative_hold.vvp"
        run([*base, "-o", binary, *[mutant if path == core else path for path in RTL], CHECKER, TOP],
            out / "negative_hold.compile.log")
        run(["vvp", binary, "+seed=17"], out / "negative_hold.log",
            "FAIL last accepted word not held")
        mutant.unlink()
        metadata["negative_control"] = "EXPECTED_FAIL: SCOREBOARD_DATA + LAST_WORD_HOLD"
    message = f"ACCEPTANCE PASS cases={len(metadata['cases'])} negative={metadata.get('negative_control', 'NOT RUN')}"
    (out / "summary.json").write_text(json.dumps(metadata, indent=2) + "\n", encoding="utf-8")
    (out / "regression.log").write_text(message + "\n", encoding="utf-8")
    print(message)


if __name__ == "__main__":
    import os
    os.chdir(ROOT)
    main()
