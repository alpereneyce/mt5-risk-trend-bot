#!/usr/bin/env python3
"""Summarize sanitized native test evidence, never raw HTML/journals or synthetic fixtures.

The result is descriptive; no investment, market-selection, or profitability verdict.
Only reports with independent real-tick model evidence and verified scope are compared.
"""
import argparse
import json
import math
import re
import zipfile
from pathlib import Path

SYMBOLS = {"EURUSD", "GBPUSD", "XAUUSD", "BTCUSD", "US500", "XTIUSD",
           "USOIL", "SP500", "USTEC", "ETHUSD", "BTCUSDT", "BTCUSDm", "WTI", "XBRUSD"}


def finite(value):
    return type(value) in (int, float) and math.isfinite(value)


def eligible(status):
    launch = status.get("launch") or {}
    evidence = launch.get("evidence") or {}
    categories = evidence.get("categories") or {}
    report = status.get("report_validation") or {}
    return (
        status.get("symbol") in SYMBOLS and status.get("period") == "H4"
        and status.get("model") == 4 and status.get("report_exists") is True
        and status.get("report_verified") is True and launch.get("exit_code") == 0
        and categories.get("generated_tick_fallback_seen") is False
        and categories.get("log_evidence_incomplete") is False
        and report.get("matched_report") is True and report.get("model_confirmed") is True
        and isinstance(report.get("sha256"), str)
        and bool(re.fullmatch(r"[0-9a-f]{64}", report["sha256"], re.I))
        and finite(report.get("history_quality_percent"))
        and 99 <= report["history_quality_percent"] <= 100
        and (report.get("performance") or {}).get("summary_available") is True
        and all(v is True for v in (status.get("readiness_checks") or {}).values())
        and bool(status.get("readiness_checks"))
    )


def row(status):
    symbol = status.get("symbol")
    if symbol not in SYMBOLS:
        raise ValueError("Unexpected market identity")
    dates = (status.get("from", ""), status.get("to", ""))
    if not all(isinstance(d, str) and re.fullmatch(r"\d{4}\.\d{2}\.\d{2}", d) for d in dates):
        raise ValueError("Unexpected date identity")
    report = status.get("report_validation") or {}
    if not eligible(status):
        return (symbol, *dates, "Not verified", *("—",) * 6)
    metrics = report["performance"]["metrics"]
    vals = [report.get("total_trades"), report.get("history_quality_percent"),
            metrics.get("net_profit_usd"), metrics.get("return_pct"),
            metrics.get("equity_drawdown_relative_pct"), metrics.get("profit_factor")]
    formats = (".0f", ".2f", ".2f", ".4f", ".2f", ".2f")
    parts = [format(v, fmt) if finite(v) else "—" for v, fmt in zip(vals, formats)]
    return (symbol, *dates, "Verified", *parts)


def load(path):
    if path.suffix.lower() == ".zip":
        with zipfile.ZipFile(path) as z:
            item = z.getinfo("status.json")
            if item.file_size > 4_000_000:
                raise ValueError("Oversized status evidence")
            return json.loads(z.read(item).decode("utf-8-sig"))
    if path.stat().st_size > 4_000_000:
        raise ValueError("Oversized status evidence")
    return json.loads(path.read_text(encoding="utf-8-sig"))


def summarize(statuses):
    keys = ("Symbol", "From", "To", "Data/report", "Simulated trades", "History quality %",
            "Net USD (virtual)", "Return %", "Equity DD %", "Profit factor")
    lines = ["| " + " | ".join(keys) + " |", "| " + " | ".join(["---"] * len(keys)) + " |"]
    seen = set()
    for status in statuses:
        result = row(status)
        key = result[:3]
        if key in seen:
            raise ValueError("Duplicate symbol/window; choose one run explicitly")
        seen.add(key)
        lines.append("| " + " | ".join(result) + " |")
    lines += ["", "Only verified reports with measured performance are compared. No live orders.",
              "Separate simulated deposits; never add these returns as portfolio performance."]
    return "\n".join(lines)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("evidence", type=Path, nargs="+")
    args = p.parse_args()
    print(summarize([load(x) for x in args.evidence]))


if __name__ == "__main__":
    main()
