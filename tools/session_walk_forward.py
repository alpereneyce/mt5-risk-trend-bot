#!/usr/bin/env python3
"""Session-aware experiments; fetch or parse Yahoo chart responses, never ship raw prices."""
import argparse
import csv
import hashlib
import io
import json
import math
import pathlib
import statistics
import subprocess
import urllib.parse
import urllib.request

SYMBOLS = {"EURUSDX": "EURUSD=X", "GCF": "GC=F", "ESF": "ES=F", "AAPL": "AAPL"}
START_H1, START_D1, SPLIT, END = 1735689600, 1640995200, 1767225600, 1798675200

def clean(raw, ticker, interval, start, end):
    result = json.loads(raw)["chart"]["result"][0]
    if result["meta"]["symbol"] != ticker or result["meta"]["dataGranularity"] != interval:
        raise ValueError("provider symbol/interval mismatch")
    ts = result["timestamp"]
    q = result["indicators"]["quote"][0]
    if any(len(q[k]) != len(ts) for k in ("open", "high", "low", "close")):
        raise ValueError("inconsistent arrays")
    if any(a >= b for a, b in zip(ts, ts[1:])):
        raise ValueError("unordered/duplicate provider timestamps")
    rows, nulls, outside, invalid = [], 0, 0, 0
    for i, t in enumerate(ts):
        if not start <= t < end or (interval == "1h" and t + 3600 > end):
            outside += 1
            continue
        o, h, l, c = (q[k][i] for k in ("open", "high", "low", "close"))
        if any(v is None for v in (o, h, l, c)):
            nulls += 1
            continue
        if not all(math.isfinite(v) for v in (o, h, l, c)) or not (0 < l <= min(o, c) <= max(o, c) <= h):
            invalid += 1
            continue
        rows.append((t, o, h, l, c))
    if not rows:
        raise ValueError("empty history")
    gaps = [b[0]-a[0] for a,b in zip(rows, rows[1:])]
    return rows, {"ticker": ticker, "interval": interval, "raw_sha256": hashlib.sha256(raw).hexdigest(),
                  "provider_rows": len(ts), "valid_rows": len(rows), "null_rows": nulls,
                  "outside_rows": outside, "invalid_ohlc_rows": invalid, "first_utc_unix": rows[0][0], "last_utc_unix": rows[-1][0],
                  "gaps_over_4h": sum(v > 14400 for v in gaps) if interval == "1h" else None}

def select(rows):
    # Only prior-year stress-cost outcomes are consulted for selection.
    train = [r for r in rows if r["period"] == "train2025" and float(r["cost_per_side"]) == .0015]
    candidates = sorted({r["candidate"] for r in train})
    scores = []
    for name in candidates:
        assets = [r for r in train if r["candidate"] == name]
        if len(assets) != len(SYMBOLS) or {r["asset"] for r in assets} != set(SYMBOLS):
            raise ValueError("missing or duplicate asset results")
        if any(int(r["trades"]) < 5 or float(r["net_R"]) <= 0 or float(r["max_realized_dd_R"]) > 12 for r in assets):
            continue
        if sum(int(r["trades"]) for r in assets) < 30:
            continue
        scores.append((statistics.median(float(r["net_R"])/int(r["trades"]) for r in assets), name))
    return max(scores)[1] if scores else None

def write_csv(path, rows):
    with path.open("w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
        w.writeheader()
        w.writerows(rows)

def main():
    p = argparse.ArgumentParser()
    p.add_argument("--raw-dir", type=pathlib.Path, required=True)
    p.add_argument("--work-dir", type=pathlib.Path, required=True)
    p.add_argument("--output", type=pathlib.Path, required=True)
    p.add_argument("--binary", type=pathlib.Path, required=True)
    p.add_argument("--download", action="store_true", help="Fetch new provider snapshot (may differ from published research).")
    args = p.parse_args()
    for d in (args.raw_dir, args.work_dir, args.output):
        d.mkdir(parents=True, exist_ok=True)
    manifest, results = [], []
    for asset, ticker in SYMBOLS.items():
        files = []
        for interval, start, suffix in (("1h", START_H1, ""), ("1d", START_D1, "_D")):
            path = args.raw_dir / (asset + suffix + ".json")
            if args.download:
                url = "https://query1.finance.yahoo.com/v8/finance/chart/" + urllib.parse.quote(ticker, safe="") + "?" + urllib.parse.urlencode({"period1":start,"period2":END,"interval":interval,"includePrePost":"false"})
                req = urllib.request.Request(url, headers={"User-Agent":"Mozilla/5.0"})
                with urllib.request.urlopen(req, timeout=60) as r:
                    path.write_bytes(r.read())
            rows, info = clean(path.read_bytes(), ticker, interval, start, END)
            manifest.append(info)
            csvpath = args.work_dir / (asset + suffix + ".csv")
            with csvpath.open("w", newline="") as f:
                w = csv.writer(f, lineterminator="\n")
                w.writerow(["time","open","high","low","close"])
                w.writerows(rows)
            files.append(csvpath)
        for period, start, end in (("train2025", START_H1, SPLIT), ("holdout2026", SPLIT, END)):
            out = subprocess.check_output([str(args.binary.resolve()), *map(str, files), str(start), str(end)], text=True)
            for row in csv.DictReader(io.StringIO(out)):
                results.append({"asset": asset, "ticker": ticker, "period": period, **row})
    write_csv(args.output / "candidate_results.csv", results)
    write_csv(args.output / "data_manifest.csv", manifest)
    winner = select(results)
    (args.output / "selection.json").write_text(json.dumps({"selection_train_2025":winner, "holdout_used_for_selection":False,
        "promotion":"none", "reason":"Offline OHLC only; native broker and independent forward demo validation required."}, indent=2)+"\n")
    print("2025 selection:", winner, "| no production promotion")
if __name__ == "__main__":
    main()
