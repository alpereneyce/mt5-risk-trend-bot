"""Structural checks only — not a substitute for MetaEditor or broker tests."""
from pathlib import Path
import re

root = Path(__file__).resolve().parents[1]
source = (root / "MQL5/Experts/RiskTrend/RiskTrend.mq5").read_text()
checks = {
    "technical default": r"InpStrategy\s*=\s*RT_STRATEGY_TECHNICAL",
    "higher timeframe filter": r"PeriodSeconds\(InpContextTF\)>PeriodSeconds\(InpTF\)",
    "closed technical candle": r"int shift=k\+1",
    "context timestamp guard": r"contextBar>entryBar",
    "structure stop still sized": r"rawStop=buy\?RTMin\(rawStop,structuralStop\).*?OrderCalcProfit",
    "technical uses entry guard": r"ScanTechnical.*?if\(!allow\).*?Enter\(i,signal,atr,stop\)",
    "daily SMA context": r"iMA\(s,InpContextTF,InpTechFastMA,0,MODE_SMA,PRICE_CLOSE\)",
    "optional macro data fails closed": r'!ContextRegime\(macroRefs\[k\].symbol.*?Macro data not ready',
    "optional macro direction gate": r'!RTMacroPass\(macroRefs\[k\].mode,signal,macroRegimes\[k\]\)',
    "candle confirmation only closed bars": r'iOpen\(s,InpTF,k\+1\)',
    "candle confirmation gate": r'!RTCandlePass\(candleWindow,InpCandleMode,signal\)',
    "default entries disabled": r"InpEnableEntries\s*=\s*false",
    "demo account guard": r"ACCOUNT_TRADE_MODE\)\s*==\s*ACCOUNT_TRADE_MODE_DEMO",
    "real-account initialization refusal": r"if\(!DemoAllowed\(\)\).*?return INIT_FAILED",
    "entry permission checked": r"if\(!InpEnableEntries\s*\|\|\s*!TradeAllowed\(\)",
    "stop attached to buy": r"trade\.Buy\(volume,s,entry,sl,tp,",
    "stop attached to sell": r"trade\.Sell\(volume,s,entry,sl,tp,",
    "loss estimate in account currency": r"OrderCalcProfit\(type,s,volume,worst,sl,actual\)",
    "margin checked": r"OrderCalcMargin\(type,s,volume,worst,margin\)",
    "singleton lock": r"GlobalVariableSetOnCondition\(lockName,1,0\)",
    "peak lock persistence": r'SetState\("peaklock",1\)',
    "day lock persistence": r'SetState\("daylock",dailyLocked\)',
    "bars use closed candle": r"iClose\(s,InpTF,1\)",
    "previous closed candle": r"iClose\(s,InpTF,2\)",
    "signal settings validated": r"RTValidSignalSettings\(InpEntryMode,InpRSIBuyMin,InpRSIBuyMax,InpRSISellMin,InpRSISellMax\)",
    "both directions checked": r"signal>0 && !InpAllowLong.*?signal<0 && !InpAllowShort",
    "server return code checked": r"trade\.ResultRetcode\(\)",
    "position ticket for modifications": r"trade\.PositionModify\(ticket,candidate,tp\)",
    "pending order guard": r"if\(OrdersTotal\(\)>0\)",
    "durable write-ahead entry lock": r"SetEntryLock\(true\).*?trade\.Buy",
    "entry lock persisted": r'SetState\("entrylock",locked\?1:0\)',
    "post-fill risk validation": r"ProtectedPositionVisible\(s,budget\)",
    "margin valid": r"!Good\(freeMargin\) \|\| freeMargin<=0",
}
for name, pattern in checks.items():
    assert re.search(pattern, source, re.DOTALL), name
print(f"PASS: {len(checks)} structural source checks (not MQL5 compilation).")

# Pine structural guard checks only; NOT Pine Editor compilation.
pine=(root / "TradingView/RiskTrend_Analysis.pine").read_text()
pine_checks={
    "Pine v6 indicator": r"(?m)^//@version=6\nindicator\(",
    "strict higher timeframe": r"timeframe\.in_seconds\(contextTF\)\s*<=\s*timeframe\.in_seconds\(\)",
    "confirmed context expressions": r"request\.security\(ticker, contextTF, \[close\[1\], ta\.sma\(close, fastLen\)\[1\], ta\.sma\(close, slowLen\)\[1\], time_close\[1\]\], lookahead=barmerge\.lookahead_on",
    "confirmed long": r"buy = barstate\.isconfirmed",
    "confirmed short": r"sell = barstate\.isconfirmed",
    "pivot previous confirmation": r"hadH = not na\(ph\[1\]\).*?hadL = not na\(pl\[1\]\)",
}
for name,pattern in pine_checks.items():
    assert re.search(pattern,pine,re.DOTALL), name
assert not re.search(r"\bstrategy\.(entry|order|exit|close)\(",pine), "indicator must not place strategy orders"
print(f"PASS: {len(pine_checks)+1} Pine structural checks (not Pine compilation).")
