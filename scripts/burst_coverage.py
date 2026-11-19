"""Measure effective read stalls in the randomized 6.2 window from a nominal VCD."""
import argparse
import gzip
import json
from pathlib import Path
import re

parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument("directory",type=Path,help="output of --compare --case nominal_coincident with --waves in the same directory")
args=parser.parse_args()
log=(args.directory/"nominal_coincident.log").read_text()
start,end=[int(re.search(rf"SCENARIO 6\.{n} PASS t_ps=(\d+)",log)[1]) for n in (1,2)]
fields={"rclk","r_bp","read_status"}
names={}
before={}
changes={}
t=0
length=[0,0]
coverage=[dict(short_segments=0,long_segments=0,longest=0,low_water_stall_edges=0,
               high_water_stall_edges=0,simultaneous_stall_edges=0) for _ in length]

def record_group():
    if start <= t < end:
        clk=before["rclk"]
        rising=(~clk) & changes.get("rclk",clk)
        for ch,bins in enumerate(coverage):
            if not rising & (1<<ch):
                continue
            bp=before["r_bp"]
            if bp & (1<<ch):
                length[ch]+=1
                bins["longest"]=max(bins["longest"],length[ch])
                level=(before["read_status"]>>(140*ch+3)) & 511
                bins["low_water_stall_edges"]+=level<=32
                bins["high_water_stall_edges"]+=level>=224
                bins["simultaneous_stall_edges"]+=bp==3
            elif length[ch]:
                bins["short_segments" if length[ch]<16 else "long_segments"]+=1
                length[ch]=0
    before.update(changes)
    changes.clear()

with gzip.open(args.directory/"nominal_coincident.vcd.gz","rt") as wave:
    for line in wave:
        if line.startswith("$var"):
            parts=line.split()
            if parts[4] in fields:
                names[parts[3]]=parts[4]
        elif line.startswith("#"):
            record_group()
            t=int(line[1:])
            if t>end:
                break
        elif line.startswith("b"):
            value,ident=line[1:].split()
            if ident in names and set(value)<=set("01"):
                changes[names[ident]]=int(value,2)
for bins in coverage:
    if not all(bins.values()):
        raise SystemExit(f"Unhit random coverage: {bins}")
print(json.dumps({"window_ps":[start,end],"channels":coverage},indent=2))
