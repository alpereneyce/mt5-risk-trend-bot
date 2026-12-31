#!/usr/bin/env python3
"""Download fixed-range public Binance spot H4 bars; derive UTC D1 from six closed bars.
Read-only public GETs, no credentials. Do not use spot data as proof of CFD execution.
"""
import argparse
import csv
import datetime as dt
import hashlib
import json
import math
from pathlib import Path
import re
from concurrent.futures import ThreadPoolExecutor
import urllib.parse
import urllib.request

URL = "https://api.binance.com/api/v3/klines"
STEP = 14_400
DAY = 86_400

def timestamp(date):
    return int(dt.datetime.strptime(date, "%Y-%m-%d").replace(tzinfo=dt.timezone.utc).timestamp())

def get_page(symbol, start, end):
    query = urllib.parse.urlencode(dict(symbol=symbol, interval="4h", startTime=start*1000,
                                      endTime=end*1000-1, limit=1000))
    req = urllib.request.Request(URL+"?"+query, headers={"User-Agent":"RiskTrend-research/0.6"})
    with urllib.request.urlopen(req, timeout=45) as response:
        rows = json.load(response)
    if not isinstance(rows, list) or not rows:
        raise ValueError(f"{symbol}: no bars returned for {start}")
    return rows

def normalize(row, expected):
    if len(row)<7 or int(row[0]) != expected*1000 or int(row[6]) != (expected+STEP)*1000-1:
        raise ValueError(f"missing, duplicate, irregular or unclosed candle at {expected}")
    o,h,l,c = map(float,row[1:5])
    if not all(map(math.isfinite,(o,h,l,c))) or not 0<l<=min(o,c)<=max(o,c)<=h:
        raise ValueError(f"invalid OHLC at {expected}")
    return [expected,*row[1:5]]

def daily(rows):
    if len(rows)%6 or rows[0][0]%DAY:
        raise ValueError("need complete UTC days of H4 candles")
    result=[]
    for i in range(0,len(rows),6):
        block=rows[i:i+6]
        if any(b[0]!=block[0][0]+j*STEP for j,b in enumerate(block)):
            raise ValueError("incomplete daily block")
        result.append([block[0][0],block[0][1],max((b[2] for b in block),key=float),
                       min((b[3] for b in block),key=float),block[-1][4]])
    return result

def write(path, rows):
    with path.open("w",newline="",encoding="utf-8") as f:
        writer=csv.writer(f,lineterminator="\n")
        writer.writerow(["time","open","high","low","close"])
        writer.writerows(rows)
    return {"file":path.name,"rows":len(rows),"sha256":hashlib.sha256(path.read_bytes()).hexdigest(),
            "start_unix":rows[0][0],"last_open_unix":rows[-1][0]}

def download(symbol,start,end,output):
    if not re.fullmatch(r"[A-Z0-9]{4,25}",symbol):
        raise ValueError("invalid symbol")
    cursor=start
    rows=[]
    while cursor<end:
        for row in get_page(symbol,cursor,end):
            if cursor>=end:
                raise ValueError("unexpected bar outside requested interval")
            rows.append(normalize(row,cursor))
            cursor+=STEP
        print(f"{symbol}: {len(rows)} H4 bars",flush=True)
    return {"symbol":symbol,"h4":write(output/f"{symbol}_H4.csv",rows),
            "d1":write(output/f"{symbol}_D1.csv",daily(rows))}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--start",required=True)
    p.add_argument("--end",required=True,help="exclusive UTC date")
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--symbols",nargs="+",default=["BTCUSDT","ETHUSDT","SOLUSDT"])
    args=p.parse_args()
    start,end=timestamp(args.start),timestamp(args.end)
    today=timestamp(dt.datetime.now(dt.timezone.utc).date().isoformat())
    if start>=end or end>today or len(set(args.symbols))!=len(args.symbols):
        p.error("require unique symbols and a strictly past complete UTC range")
    args.output.mkdir(parents=True,exist_ok=True)
    with ThreadPoolExecutor(max_workers=3) as pool:
        results=list(pool.map(lambda s:download(s,start,end,args.output),args.symbols))
    manifest={"source":URL,"market":"Binance spot, USDT quote","start":args.start,"end_exclusive":args.end,
              "daily":"aggregated from six UTC H4 bars","series":results}
    (args.output/"manifest.json").write_text(json.dumps(manifest,indent=2)+"\n")
if __name__=="__main__":
    main()
