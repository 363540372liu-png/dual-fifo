#!/usr/bin/env python3
"""Synthesize default and three-stage FIFO variants, with optional Liberty mapping and STA."""
import argparse
from provenance import revision
import collections
import hashlib
import json
import os
from pathlib import Path
import re
import shlex
import subprocess

ROOT = Path(__file__).resolve().parents[1]
TOP = "dual_async_fifo"


def execute(command, log, env=None):
    command = [str(arg) for arg in command]
    command_line = shlex.join(command)
    print(command_line, flush=True)
    with log.open("w", encoding="utf-8") as stream:
        stream.write(f"$ {command_line}\n")
        stream.flush()
        result = subprocess.run(command, stdout=stream, stderr=subprocess.STDOUT,
                                timeout=240, env=env)
    output = log.read_text(encoding="utf-8")
    if result.returncode or any(line.lstrip().startswith("Error:") for line in output.splitlines()):
        raise SystemExit(f"Tool failed. See {log}")
    return output


def quoted(path):
    return json.dumps(str(path), ensure_ascii=False)


def module(path):
    return json.loads(path.read_text(encoding="utf-8"))["modules"][TOP]


def signed_int(raw):
    return int(raw, 2)


def generic_resources(design):
    counts = collections.Counter(cell["type"] for cell in design["cells"].values())
    mem = [{"name": name, "width": signed_int(cell["parameters"]["WIDTH"]),
            "depth": signed_int(cell["parameters"]["SIZE"])}
           for name, cell in design["cells"].items() if cell["type"] == "$mem_v2"]
    if sorted((m["width"], m["depth"]) for m in mem) != [(32, 256), (32, 256)]:
        raise SystemExit("Synthesis did not infer two independent 32 x 256 RAMs")
    ff = sum(signed_int(cell["parameters"]["WIDTH"]) for cell in design["cells"].values()
             if "dff" in cell["type"])
    return {"memory_instances": mem, "memory_bits": sum(m["width"]*m["depth"] for m in mem),
            "control_ff_bits": ff, "rtl_cell_types": dict(sorted(counts.items())),
            "combinational_word_cells": sum(n for t, n in counts.items()
                                            if "dff" not in t and t != "$mem_v2")}


def buffer_nangate_resets(source, target):
    """Branch each local reset onto non-inverting buffers after technology mapping."""
    netlist = json.loads(source.read_text(encoding="utf-8"))
    modules = netlist["modules"]
    if "BUF_X2" not in modules:
        raise SystemExit("Nangate reset buffer BUF_X2 is missing from the loaded Liberty")
    design = modules[TOP]
    nets, cells = design["netnames"], design["cells"]
    next_bit = 1 + max(bit for net in nets.values() for bit in net["bits"] if isinstance(bit, int))
    buffer_count = 0
    for side in ("w", "r"):
        for ch, root in enumerate(design["ports"][f"{side}_active"]["bits"]):
            sinks = [(cell, pin) for cell in cells.values() for pin in ("RN", "SN")
                     if cell["connections"].get(pin) == [root]]
            if len(sinks) <= 16:
                raise SystemExit(f"Unexpected reset load count for {side}{ch}: {len(sinks)}")
            for start in range(0, len(sinks), 16):
                name = f"reset_tree_{side}{ch}_{start//16}"
                nets[name + "_leaf"] = {"hide_name": 0, "bits": [next_bit], "attributes": {}}
                cells[name] = {"hide_name": 0, "type": "BUF_X2", "parameters": {},
                               "attributes": {}, "port_directions": {"A": "input", "Z": "output"},
                               "connections": {"A": [root], "Z": [next_bit]}}
                for cell, pin in sinks[start:start+16]:
                    cell["connections"][pin] = [next_bit]
                next_bit += 1
                buffer_count += 1
    target.write_text(json.dumps(netlist), encoding="utf-8")
    return buffer_count


def cdc_constraints(design, path, stages):
    output_drivers = {}
    for name, cell in design["cells"].items():
        for port, bits in cell["connections"].items():
            if cell["port_directions"][port] == "output":
                output_drivers.update((bit, name) for bit in bits if isinstance(bit, int))

    def flop_cells(signal, width):
        bits = design["netnames"][signal]["bits"]
        cells = sorted({output_drivers[bit] for bit in bits})
        if len(cells) != width:
            raise SystemExit(f"Unexpected mapped width for {signal}: {cells}")
        return "{" + " ".join(cells) + "}"

    commands = ["# Bound data transport latency using the named mapped endpoints.", """
proc fifo_cells {names} {
    set cells [get_cells $names]
    if {[llength $cells] != [llength $names]} {error "Missing mapped CDC cells: $names"}
    return $cells
}"""]
    for ch, wp, rp in ((0, 10, 6), (1, 14, 4)):
        prefix = f"channel[{ch}].fifo."
        for side, src, budget in (("write", "r", min(wp, rp)-0.2),
                                  ("read", "w", min(wp, rp)-0.2)):
            index = f"{ch},{side}"
            sync = f"{prefix}into_{side}.sync"
            commands.extend([
                f"set gray_tx({index}) {flop_cells(prefix + src + 'gray', 9)}",
                f"set gray_rx({index}) {flop_cells(sync + '[0].gray_stage', 9)}",
                f"set gray_second({index}) {flop_cells(sync + '[1].gray_stage', 9)}",
                f"set_max_delay -ignore_clock_latency -from [fifo_cells $gray_tx({index})] "
                f"-to [fifo_cells $gray_rx({index})] {budget}",
            ])
        for side in ("r", "w"):
            net = prefix + side + "_reset.release_pipe"
            first, second = [output_drivers[b] for b in design["netnames"][net]["bits"]]
            pins = design["cells"][first]["connections"]
            if (pins["D"] != ["1"] or pins["CK"] != [design["ports"][side+"clk"]["bits"][ch]]
                    or design["cells"][second]["connections"]["D"] != pins["Q"]):
                raise SystemExit("Reset synchronizer connectivity mismatch: " + net)
            commands.append(f'puts "RESET_ENDPOINT clk={side}{ch} source=1 pin={first}/D net={net} next={second}/D"')
        if "diag_status" in design["ports"]:
            diag = f"channel[{ch}].diagnostic."
            for name, width in (("stall_len",16), ("stall_max",16), ("timeout_seen",1),
                                ("first_timeout_rd_count",32), ("first_timeout_occupancy",9)):
                commands.append(f"set diag({ch},{name}) {flop_cells(diag+name,width)}")
            for name,width in (("reads",32), ("synced_wgray",9), ("rbin",9)):
                commands.append(f"set diag({ch},{name}) {flop_cells(prefix+name,width)}")
        data_first_visible = 2 * rp - 0.4  # conservative across both stage counts
        commands.extend([
            f"set last_read({ch}) {flop_cells(prefix + 'last_read', 32)}",
            f"set read_address({ch}) {flop_cells(prefix + 'rbin', 9)}",
            f"set_max_delay -ignore_clock_latency -from [get_clocks w{ch}] "
            f"-to [fifo_cells $last_read({ch})] {data_first_visible}",
            f"set_max_delay -ignore_clock_latency -from [get_clocks w{ch}] "
            f"-to [fifo_ports r_data {32*ch} {32*ch+31}] {data_first_visible}",
            f'puts "CDC endpoints ch={ch} Gray launch/capture=9x2 sync_stages={stages} saved_read_bits=32"',
        ])
    path.write_text("\n".join(commands) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=Path("build/ppa"))
    parser.add_argument("--work", type=Path, default=Path("build/netlists"))
    parser.add_argument("--lib", type=Path)
    parser.add_argument("--abc-constraints", type=Path,
                        help="ABC driving-cell and load file for buffered mapping")
    parser.add_argument("--nangate-reset-buffers", action="store_true",
                        help="branch local reset nets onto Nangate BUF_X2 cells, max 16 reset pins per branch")
    parser.add_argument("--sta")
    parser.add_argument("--port-load", type=float, default=5.0,
                        help="output capacitance in Liberty units (default: 5 fF for Nangate)")
    args = parser.parse_args()
    if args.sta and not args.lib:
        parser.error("--sta requires --lib")
    if (args.abc_constraints or args.nangate_reset_buffers) and not args.lib:
        parser.error("mapping constraints and reset buffering require --lib")
    args.out.mkdir(parents=True, exist_ok=True)
    args.work.mkdir(parents=True, exist_ok=True)
    (args.out / "summary.json").unlink(missing_ok=True)
    rtl = sorted(Path("rtl").glob("*.v"))
    tool = subprocess.check_output(["yosys", "-V"], text=True).strip()
    commit = revision()
    results = {"git_commit": commit, "yosys": tool,
               "rtl_sha256": {str(p): hashlib.sha256(p.read_bytes()).hexdigest() for p in rtl},
               "sta_status": "NOT RUN", "configurations": {}}
    if args.lib:
        results["liberty"] = {"file": args.lib.name, "sha256": hashlib.sha256(args.lib.read_bytes()).hexdigest()}
    if args.abc_constraints:
        results["abc_constraints"] = str(args.abc_constraints)
    if args.sta:
        results["opensta"] = subprocess.check_output([args.sta, "-version"], text=True).strip()
        results["output_load_lib_units"] = args.port_load

    for stages in (2, 3):
        name = f"s{stages}"
        design_json = args.work / f"{name}_generic.json"
        gate_json = args.work / f"{name}_mapped.json"
        netlist = args.work / f"{name}_mapped.v"
        cdc = args.out / f"{name}_cdc.tcl"
        read = f"read_verilog {' '.join(map(str, rtl))}\nchparam -set SYNC_STAGES {stages} {TOP}"
        generic_script = args.out / f"{name}_generic.ys"
        generic_script.write_text(
            f"{read}\nhierarchy -check -top {TOP}\nproc\nopt\nmemory_collect\ncheck -assert\nstat\n"
            f"flatten\nwrite_json {quoted(design_json)}\n", encoding="utf-8")
        execute(["yosys", "-Q", "-s", generic_script], args.out / f"{name}_generic.log")
        data = generic_resources(module(design_json))
        if args.lib:
            lib = quoted(args.lib)
            abc_options = f" -constr {quoted(args.abc_constraints)}" if args.abc_constraints else ""
            first_json = args.work / f"{name}_before_reset_buffers.json" if args.nangate_reset_buffers else gate_json
            write_gate = "" if args.nangate_reset_buffers else f"write_verilog -noattr -noexpr -simple-lhs {quoted(netlist)}\n"
            mapping = args.out / f"{name}_mapped.ys"
            mapping.write_text(
                f"read_liberty -lib {lib}\n{read}\nsynth -top {TOP} -flatten\n"
                f"dfflibmap -liberty {lib}\nabc -liberty {lib}{abc_options}\nclean\ncheck -assert\nstat -liberty {lib}\n"
                f"rename -enumerate -pattern mapped_%\n"
                f"{write_gate}write_json {quoted(first_json)}\n",
                encoding="utf-8")
            report = execute(["yosys", "-Q", "-s", mapping], args.out / f"{name}_mapped.log")
            if args.nangate_reset_buffers:
                data["reset_tree_buffers"] = buffer_nangate_resets(first_json, gate_json)
                finish = args.out / f"{name}_reset_buffers.ys"
                finish.write_text(
                    f"read_json {quoted(gate_json)}\nhierarchy -check -top {TOP}\ncheck -assert\n"
                    f"stat -liberty {lib}\nwrite_verilog -noattr -noexpr -simple-lhs {quoted(netlist)}\n",
                    encoding="utf-8")
                report = execute(["yosys", "-Q", "-s", finish], args.out / f"{name}_reset_buffers.log")
            mapped = module(gate_json)
            data["mapped_cell_count"] = len(mapped["cells"])
            types = collections.Counter(cell["type"] for cell in mapped["cells"].values())
            data["mapped_ff"] = sum(n for t,n in types.items() if t.startswith("DFF"))
            data["mapped_comb"] = sum(types.values()) - data["mapped_ff"]
            area = re.search(r"Chip area for module .*?:\s*([0-9.]+)", report)
            if area:
                data["mapped_liberty_area"] = float(area.group(1))
            if args.sta:
                cdc_constraints(mapped, cdc, stages)
                env = {**os.environ, "FIFO_LIB": str(args.lib), "FIFO_NETLIST": str(netlist),
                       "FIFO_CDC": str(cdc), "FIFO_PORT_LOAD": str(args.port_load)}
                report = execute([args.sta, "-exit", "-no_init", "scripts/timing.tcl"],
                                 args.out / f"{name}_sta.log", env=env)
                if "STA_DONE" not in report:
                    raise SystemExit("OpenSTA did not finish reports")
        results["configurations"][name] = data
    if args.sta:
        results["sta_status"] = "COMPLETE (inspect reported slack)"
    (args.out / "summary.json").write_text(json.dumps(results, indent=2) + "\n", encoding="utf-8")
    print(f"Reports: {args.out}/summary.json")


if __name__ == "__main__":
    os.chdir(ROOT)
    main()
