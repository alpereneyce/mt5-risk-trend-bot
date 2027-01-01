#!/usr/bin/env python3
"""Assess sampled monitor-only coverage, never certify uninterrupted execution or trading."""
import argparse
import datetime as dt
import json
from pathlib import Path


def assess(rows, minimum_hours=168, max_gap_minutes=10):
    times = []
    unhealthy = 0
    for row in rows:
        ts = dt.datetime.fromisoformat(row["timestamp_utc"].replace("Z", "+00:00"))
        if ts.tzinfo is None or ts.utcoffset() != dt.timedelta(0):
            raise ValueError("Expected explicit UTC timestamp")
        times.append(ts)
        report = row.get("ea_self_report") or {}
        healthy = (
            row.get("status") == "demo_monitor_only"
            and row.get("process_count") == 1 and row.get("heartbeat_fresh") is True
            and report.get("connected") is True and report.get("state_ok") is True
            and report.get("entries_enabled") is False and report.get("guard") == "MONITOR ONLY"
        )
        unhealthy += not healthy
    gaps = [(b-a).total_seconds() for a,b in zip(times,times[1:])]
    strictly_ordered = all(g>0 for g in gaps)
    max_gap = max(gaps, default=0)
    hours = (times[-1]-times[0]).total_seconds()/3600 if len(times)>1 else 0
    verified = bool(len(times)>1 and strictly_ordered and hours>=minimum_hours and
                    max_gap<=max_gap_minutes*60 and unhealthy==0)
    return {"status":"verified_sampled_monitor_window" if verified else "incomplete_or_unhealthy_sampled_window",
            "verified_sampled_monitor_window":verified,"observations":len(times),
            "duration_hours":round(hours,3),"maximum_gap_minutes":round(max_gap/60,3),
            "unhealthy_observations":unhealthy,"chronological":strictly_ordered,
            "required_hours":minimum_hours,"allowed_gap_minutes":max_gap_minutes,
            "scope":"local_self_reports_only_no_continuous_or_order_execution_certificate"}


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("history",type=Path)
    p.add_argument("--minimum-hours",type=int,default=168)
    p.add_argument("--max-gap-minutes",type=int,default=10)
    a=p.parse_args()
    if not 1<=a.minimum_hours<=8760 or not 1<=a.max_gap_minutes<=60:
        p.error("Hours must be 1–8760 and max gap 1–60 minutes")
    with a.history.open(encoding="utf-8-sig") as f:
        result=assess((json.loads(line.lstrip("\ufeff")) for line in f if line.strip()),
                      a.minimum_hours,a.max_gap_minutes)
    print(json.dumps(result,indent=2))
    raise SystemExit(0 if result["verified_sampled_monitor_window"] else 2)


if __name__=="__main__":
    main()
