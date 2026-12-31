#!/usr/bin/env python3
"""Chronological, pooled candidate selection on a prior year; test only the selected candidate.
No trading, no broker account, no performance promises.
"""
import argparse
import csv
import datetime as dt
import hashlib
import io
import json
from pathlib import Path
import statistics
import subprocess

BASELINE="baseline"
STRESS="0.0015"
BASE_COST="0.0005"

def epoch(date):
    return int(dt.datetime.fromisoformat(date).replace(tzinfo=dt.timezone.utc).timestamp())

def check_manifest(data):
    manifest=json.loads((data/"manifest.json").read_text())
    for s in manifest["series"]:
        for interval in ("h4","d1"):
            entry=s[interval]
            path=data/entry["file"]
            if path.resolve().parent!=data.resolve() or hashlib.sha256(path.read_bytes()).hexdigest()!=entry["sha256"]:
                raise ValueError("missing, altered or invalid data path: "+str(path))
    if len({s["symbol"] for s in manifest["series"]})!=len(manifest["series"]):
        raise ValueError("duplicate symbols")
    return manifest

def interval_rows(binary,data,manifest,start,end):
    output=[]
    for item in manifest["series"]:
        paths=[str(data/item[k]["file"]) for k in ("h4","d1")]
        cmd=[str(binary.resolve()),*paths,"14400",str(epoch(start)),str(epoch(end))]
        rows=list(csv.DictReader(io.StringIO(subprocess.check_output(cmd,text=True))))
        for row in rows:
            row["symbol"]=item["symbol"]
            output.append(row)
    return output

def aggregate(rows):
    return {"trades":sum(int(r["trades"]) for r in rows),
            "wins":sum(int(r["wins"]) for r in rows),
            "net_R":sum(float(r["net_R"]) for r in rows),
            "gross_win_R":sum(float(r["gross_win_R"]) for r in rows),
            "gross_loss_R":sum(float(r["gross_loss_R"]) for r in rows),
            "worst_symbol_dd_R":max(float(r["max_realized_dd_R"]) for r in rows)}

def choose(train,symbols):
    """Only prior-year stressed-cost results are passed to this function.
    No eligible candidate => no selected deployment; baseline remains a reference.
    Only technical candidates selected; tie goes to baseline then name.
    Minimum 30 closed total + >=5 per symbol; positive each; each DD <= 12R.
    Rank by median per-symbol average R, not pooled total or future results.
    """
    valid=[]
    for name in sorted({r["candidate"] for r in train}):
        if name=="ema_reference":
            continue
        rows=[r for r in train if r["candidate"]==name and r["cost_per_side"]==STRESS]
        if {r["symbol"] for r in rows}!=set(symbols) or len(rows)!=len(symbols):
            raise ValueError("incomplete candidate train results")
        if sum(int(r["trades"]) for r in rows)<30 or any(
            int(r["trades"])<5 or float(r["net_R"])<=0 or float(r["max_realized_dd_R"])>12 for r in rows
        ):
            continue
        score=statistics.median(float(r["net_R"])/int(r["trades"]) for r in rows)
        valid.append((score,name))
    valid.sort(key=lambda x:(-x[0],x[1]!=BASELINE,x[1]))
    return (valid[0][1],valid[0][0]) if valid else (None,None)

def write_csv(path,rows):
    if not rows:
        raise ValueError("empty results")
    with path.open("w",newline="",encoding="utf-8") as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]),lineterminator="\n")
        w.writeheader();w.writerows(rows)

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--binary",type=Path,required=True)
    p.add_argument("--data",type=Path,required=True)
    p.add_argument("--output",type=Path,required=True)
    args=p.parse_args()
    manifest=check_manifest(args.data)
    symbols=[s["symbol"] for s in manifest["series"]]
    if len(symbols)<2:
        p.error("require multiple symbols for pooled selection")
    args.output.mkdir(parents=True,exist_ok=True)
    # Fixed 2022 warm-up; 2023 trains 2024; 2024 trains 2025; 2025 trains to 30-Dec-2026.
    periods=[("2023-01-01","2024-01-01"),("2024-01-01","2025-01-01"),
             ("2025-01-01","2026-01-01"),("2026-01-01","2026-12-31")]
    rows_by_year={}
    # Evaluate strictly in order: select before loading test-year metrics.
    selections=[];all_rows=[]
    for i,(start,end) in enumerate(periods):
        year=start[:4]
        if i:
            previous=periods[i-1][0][:4]
            selected,score=choose(rows_by_year[previous],symbols)
        rows=interval_rows(args.binary,args.data,manifest,start,end)
        rows_by_year[year]=rows
        all_rows += [dict(year=year,**r) for r in rows]
        if i:
            for cost in (BASE_COST,STRESS):
                for kind,name in (("baseline",BASELINE),("ema_reference","ema_reference"),("selected",selected)):
                    if not name:
                        # This result means no trades, not a measured 0R alternative.
                        selections.append(dict(train=previous,test=year,kind="selected",candidate="NONE",
                                               cost_per_side=cost,train_score="",trades=0,wins=0,net_R=0,
                                               gross_win_R=0,gross_loss_R=0,worst_symbol_dd_R=0))
                        continue
                    group=[r for r in rows if r["candidate"]==name and r["cost_per_side"]==cost]
                    selections.append(dict(train=previous,test=year,kind=kind,candidate=name,cost_per_side=cost,
                                           train_score=score if kind=="selected" else "",**aggregate(group)))
    write_csv(args.output/"candidate_results.csv",all_rows)
    write_csv(args.output/"walk_forward.csv",selections)
    (args.output/"manifest.json").write_text(json.dumps(manifest,indent=2)+"\n")
    print("Walk-forward selections:")
    for r in selections:
        if r["cost_per_side"]==STRESS:
            print(f"{r['train']} -> {r['test']} {r['kind']:13} {r['candidate']:15} {r['trades']:3} trades {r['net_R']:+.3f} R")
if __name__=="__main__":
    main()
