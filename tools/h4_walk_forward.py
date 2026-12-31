#!/usr/bin/env python3
"""New-universe H4 research: no real account, no broker orders, no raw price redistribution."""
import argparse
import csv
import io
import json
import pathlib
import statistics
import subprocess
import urllib.parse
import urllib.request
from session_walk_forward import clean, write_csv, START_H1, START_D1, SPLIT, END

SYMBOLS={"GBPUSDX":"GBPUSD=X","USDJPYX":"JPY=X","SIF":"SI=F","NQF":"NQ=F","MSFT":"MSFT","LTCUSD":"LTC-USD"}
STRESS=.0005

def select(rows, period="train2025"):
    data=[r for r in rows if r["period"]==period and float(r["cost_per_side"])==STRESS]
    scores=[]
    rejection={}
    for name in sorted({r["candidate"] for r in data}):
        assets=[r for r in data if r["candidate"]==name]
        if len(assets)!=len(SYMBOLS) or {r["asset"] for r in assets}!=set(SYMBOLS):
            raise ValueError("incomplete universe")
        reasons=[]
        if any(int(r["trades"])<5 for r in assets): reasons.append("less_than_5_trades_in_one_or_more_assets")
        if sum(int(r["trades"]) for r in assets)<30: reasons.append("less_than_30_trades")
        if any(float(r["net_R"])<=0 for r in assets): reasons.append("nonpositive_asset")
        if any(float(r["max_realized_dd_R"])>12 for r in assets): reasons.append("asset_realized_dd_over_12R")
        if reasons:
            rejection[name]=reasons
        else:
            scores.append((statistics.median(float(r["net_R"])/int(r["trades"]) for r in assets),name))
    return (max(scores)[1] if scores else None), rejection

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--raw-dir",type=pathlib.Path,required=True)
    p.add_argument("--work-dir",type=pathlib.Path,required=True)
    p.add_argument("--output",type=pathlib.Path,required=True)
    p.add_argument("--binary",type=pathlib.Path,required=True)
    p.add_argument("--download",action="store_true")
    a=p.parse_args()
    for d in (a.raw_dir,a.work_dir,a.output):d.mkdir(parents=True,exist_ok=True)
    manifest,results=[],[]
    for asset,ticker in SYMBOLS.items():
        files=[]
        for interval,start,suffix in (("1h",START_H1,""),("1d",START_D1,"_D")):
            path=a.raw_dir/(asset+suffix+".json")
            if a.download:
                url="https://query1.finance.yahoo.com/v8/finance/chart/"+urllib.parse.quote(ticker,safe="")+"?"+urllib.parse.urlencode({"period1":start,"period2":END,"interval":interval,"includePrePost":"false"})
                with urllib.request.urlopen(urllib.request.Request(url,headers={"User-Agent":"Mozilla/5.0"}),timeout=60) as r:path.write_bytes(r.read())
            rows,info=clean(path.read_bytes(),ticker,interval,start,END)
            manifest.append(info)
            path=a.work_dir/(asset+suffix+".csv")
            with path.open("w",newline="") as f:
                w=csv.writer(f,lineterminator="\n");w.writerow(["time","open","high","low","close"]);w.writerows(rows)
            files.append(path)
        for period,start,end in (("train2025",START_H1,SPLIT),("holdout2026",SPLIT,END)):
            out=subprocess.check_output([str(a.binary.resolve()),*map(str,files),str(start),str(end)],text=True)
            for row in csv.DictReader(io.StringIO(out)):
                results.append({"asset":asset,"ticker":ticker,"period":period,**row})
    write_csv(a.output/"data_manifest.csv",manifest)
    write_csv(a.output/"candidate_results.csv",results)
    winner, rejected=select(results)
    _, holdout_rejected=select(results,"holdout2026")
    # Holdout candidates are diagnostics, never used to rank/replace the training pick.
    payload={"train_selection":winner,"train_rejection_reasons":rejected,
             "training_pick_passed_holdout":bool(winner and winner not in holdout_rejected),
             "holdout_used_for_selection":False,"promotion":"none",
             "reason":"Research only; new universe but retrospective, actual broker ticks and independent forward demo required."}
    (a.output/"selection.json").write_text(json.dumps(payload,indent=2)+"\n")
    print(json.dumps(payload,indent=2))
if __name__=="__main__":
    main()
