#!/usr/bin/env python3
"""Fail-closed, standard-library verifier of an English MT5 tester report.
No report contents or account identifiers are emitted; success is evidence of a
matched report, not a profitability verdict or proof of full real-tick coverage.
"""
import argparse
import hashlib
import json
import math
import re
from html.parser import HTMLParser
from pathlib import Path

class Tables(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.rows=[]; self.row=None; self.cell=None
    def handle_starttag(self, tag, attrs):
        if tag=="tr":
            self.row=[]
        elif tag in ("td","th") and self.row is not None:
            self.cell=[]
        elif tag=="br" and self.cell is not None:
            self.cell.append(" ")
    def handle_data(self, data):
        if self.cell is not None:self.cell.append(data)
    def handle_endtag(self, tag):
        if tag in ("td","th") and self.cell is not None and self.row is not None:
            self.row.append(" ".join("".join(self.cell).split()));self.cell=None
        elif tag=="tr" and self.row is not None:
            self.rows.append(self.row);self.row=None;self.cell=None

def numeric(value):
    v=re.sub(r"[\s,\u00a0]","",value)
    return int(v) if re.fullmatch(r"\d+",v) else None

# MT5 English report numeric fields only. No free-text cells are published.
MONEY_FIELDS = {
    "initial deposit": "initial_deposit_usd",
    "total net profit": "net_profit_usd",
    "gross profit": "gross_profit_usd",
    "gross loss": "gross_loss_usd",
    "profit factor": "profit_factor",
    "recovery factor": "recovery_factor",
    "sharpe ratio": "sharpe_ratio",
    "expected payoff": "expected_payoff_usd",
}
PERCENT_FIELDS = {
    "equity drawdown relative": "equity_drawdown_relative_pct",
    "balance drawdown relative": "balance_drawdown_relative_pct",
    "profit trades (% of total)": "win_rate_pct",
}
def decimal(value):
    # English decimal dot and optional thousands spaces/commas; reject arbitrary text.
    v=value.strip().replace("\u2212","-")
    if not re.fullmatch(r"[+-]?(?:\d+|\d{1,3}(?:[ ,]\d{3})+)(?:\.\d+)?",v):
        return None
    try:
        n=float(re.sub(r"[ ,]","",v))
        return n if math.isfinite(n) and abs(n)<=1e12 else None
    except (ValueError, OverflowError):
        return None

def percentage(value):
    # Exact full-cell numeric formats: "2.50% (250.00)" or "12 (25.00%)".
    formats = (r"([0-9]+(?:\.[0-9]+)?)\s*%(?:\s*\([+-]?[0-9 ,.]+\))?",
               r"[+-]?[0-9 ,.]+\s*\(([0-9]+(?:\.[0-9]+)?)\s*%\)")
    for fmt in formats:
        match=re.fullmatch(fmt,value.strip())
        if match:
            n=decimal(match.group(1))
            return n if n is not None and n>=0 else None
    return None

def performance(fields, trades):
    result={name:decimal(fields.get(label,"")) for label,name in MONEY_FIELDS.items()}
    result.update({name:percentage(fields.get(label,"")) for label,name in PERCENT_FIELDS.items()})
    deposit=result["initial_deposit_usd"]
    profit=result["net_profit_usd"]
    # This runner configures a USD 10,000 virtual deposit. Do not infer from
    # unrelated report values if the deposit is missing or different.
    result["return_pct"]=round(profit*100/deposit,4) if deposit==10000 and profit is not None else None
    if result["win_rate_pct"] is not None and result["win_rate_pct"]>100:
        result["win_rate_pct"]=None
    required=("initial_deposit_usd","net_profit_usd","gross_profit_usd","gross_loss_usd",
              "equity_drawdown_relative_pct","win_rate_pct","return_pct")
    return {"summary_available":all(result[k] is not None for k in required) and trades is not None and deposit==10000,
            "metrics":result, "sufficient_trade_sample":trades is not None and trades>=30,
            "interpretation":"descriptive_only_not_profitability_or_risk_limit_certification"}

def verify(path, symbol, from_date, to_date):
    raw=Path(path).read_bytes()
    encoded="utf-16" if raw.startswith((b"\xff\xfe",b"\xfe\xff")) else "utf-8-sig"
    parser=Tables()
    parser.feed(raw.decode(encoded,errors="replace"))
    fields={}
    for row in parser.rows:
        for i,cell in enumerate(row[:-1]):
            label=cell.rstrip(":").lower()
            if label in ("expert","symbol","period","history quality","bars","ticks","total trades","model") or label in MONEY_FIELDS or label in PERCENT_FIELDS:
                # MT5 report cells may have empty spacer cells.
                nxt=next((x for x in row[i+1:] if x),"")
                fields.setdefault(label,nxt)
    period=fields.get("period","")
    quality_match=re.search(r"\b(\d{1,3}(?:\.\d+)?)\s*%",fields.get("history quality",""))
    quality=float(quality_match.group(1)) if quality_match else None
    bars=numeric(fields.get("bars",""));ticks=numeric(fields.get("ticks",""));trades=numeric(fields.get("total trades",""))
    cells=" ".join(cell for row in parser.rows for cell in row)
    checks={
        "expert_matches":bool(re.fullmatch(r"(?:[^\\/]+[\\/])*RiskTrend(?:\.ex5)?",fields.get("expert",""),re.I)),
        "symbol_matches":fields.get("symbol")==symbol,
        "period_dates_match":bool(re.fullmatch(r"H4\s*\(\s*"+re.escape(from_date)+r"\s*[-–]\s*"+re.escape(to_date)+r"\s*\)",period)),
        "entries_input_enabled":bool(re.search(r"\bInpEnableEntries\s*=\s*true\b",cells,re.I)),
        "bars_positive":bars is not None and bars>0,
        "ticks_positive":ticks is not None and ticks>0,
        "trades_field_present":trades is not None,
        "history_quality_at_least_99pct":quality is not None and 99<=quality<=100,
    }
    return {"schema":1,"sha256":hashlib.sha256(raw).hexdigest(),"checks":checks,
            "matched_report":all(checks.values()),"history_quality_percent":quality,
            "bars":bars,"ticks":ticks,"total_trades":trades,"performance":performance(fields,trades),
            "report_explicit_real_tick_model":bool(re.search(r"every tick based on real ticks",fields.get("model",""),re.I))}
def main():
    p=argparse.ArgumentParser()
    p.add_argument("report");p.add_argument("--symbol",default="EURUSD");p.add_argument("--from-date",default="2025.01.01");p.add_argument("--to-date",default="2026.12.30")
    a=p.parse_args()
    print(json.dumps(verify(a.report,a.symbol,a.from_date,a.to_date),sort_keys=True))
if __name__=="__main__":main()
