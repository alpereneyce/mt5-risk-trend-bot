// RiskTrend v0.8 — DEMO + Strategy Tester only. Educational prototype.
#property version "1.080" // Compiler metadata; project release v0.8
#property strict
#property description "Multi-symbol demo trend-following EA. No real account trading."
#include <Trade/Trade.mqh>
#include "RiskMath.mqh"
#include "TechnicalMath.mqh"
#include "CandleMath.mqh"

input group "01 | Market and strategy"
input string          InpSymbols="";          // CSV broker symbols; blank = chart symbol
input ENUM_TIMEFRAMES InpTF=PERIOD_H4;
input RTStrategy      InpStrategy=RT_STRATEGY_TECHNICAL;
input int             InpFastEMA=20;
input int             InpSlowEMA=50;
input int             InpTrendEMA=200;
input int             InpRSIPeriod=14;
input int             InpATRPeriod=14;
input RTEntryMode     InpEntryMode=RT_ENTRY_BOTH;
input double          InpRSIBuyMin=52.0;
input double          InpRSIBuyMax=70.0;
input double          InpRSISellMin=30.0;
input double          InpRSISellMax=48.0;
input bool            InpAllowLong=true;
input bool            InpAllowShort=true;

input group "02 | Technical structure (experimental)"
input ENUM_TIMEFRAMES InpContextTF=PERIOD_D1;
input int             InpTechFastMA=50;
input int             InpTechSlowMA=200;
input int             InpLookback=80;
input int             InpPivotWing=2;
input double          InpLevelToleranceATR=0.25;
input double          InpPatternDepthATR=1.0;
input bool            InpGoldenCross=true;
input bool            InpMAPullback=true;
input bool            InpLevelBreakRetest=true;
input bool            InpTrendlineBreak=true;
input bool            InpDoublePattern=true;
input bool            InpCupHandle=false; // Experimental geometric proxy, opt-in
input bool            InpHeadShoulders=false; // Experimental, opt-in
input bool            InpTriangles=false;     // Experimental, opt-in
input RTCandleMode    InpCandleMode=RT_CANDLE_OFF;
input bool            InpRSIDivergence=true;
input bool            InpRequireDivergence=false;
input double          InpMinRSIDifference=3.0;
input int             InpDivergenceMaxAge=16;
input int             InpMinConfirmations=1; // Higher-timeframe trend and RSI mandatory regardless
input bool            InpUseWeeklyRSI=false; // Optional guard, not universal BTC threshold
input double          InpWeeklyBuyFloor=37.0;
input double          InpWeeklySellCeiling=63.0;
input string          InpReferenceSymbol=""; // Optional broker reference, e.g. BTC for altcoins
input string          InpMacroSymbol1=""; // Exact broker symbol, not a TradingView ticker
input RTMacroMode     InpMacroMode1=RT_MACRO_OFF;
input string          InpMacroSymbol2="";
input RTMacroMode     InpMacroMode2=RT_MACRO_OFF;
input string          InpMacroSymbol3="";
input RTMacroMode     InpMacroMode3=RT_MACRO_OFF;
input bool            InpStructureStop=true;
input double          InpStructureBufferATR=0.25;
input double          InpMaximumStopATR=4.0;

input group "03 | Risk controls (demo examples)"
input bool            InpEnableEntries=false; // Must explicitly enable demo entries
input double          InpRiskPct=0.50;
input double          InpPortfolioPct=1.50;
input double          InpDailyLossPct=2.00;
input double          InpDrawdownPct=8.00;
input int             InpMaxPositions=2;
input double          InpMaxLot=1.0;
input double          InpMaxFreeMarginPct=20.0;
input double          InpCostBufferPct=10.0; // Estimate, not guarantee
input double          InpStopATR=2.0;
input double          InpRewardRisk=2.0;
input double          InpMaxSpreadATR=0.15;  // Spread / ATR
input uint            InpDeviationPoints=10;
input int             InpMaxTickAgeSec=120;
input int             InpMaxSignalDelaySec=300;

input group "04 | Position management"
input bool            InpTrailing=true;
input double          InpTrailStartATR=1.5;
input double          InpTrailATR=2.0;
input ulong           InpMagic=26012001;

struct Market
{
   string symbol;
   int fast,slow,trend,rsi,atr;
   int contextFast,contextSlow,weeklyRSI;
   datetime lastBar;
   string status,analysis;
};
Market markets[];
CTrade trade;
int referenceFast=INVALID_HANDLE, referenceSlow=INVALID_HANDLE;
string referenceSymbol="";
struct RTMacroRef { string symbol; int fast,slow; RTMacroMode mode; };
RTMacroRef macroRefs[3];
bool tester=false, ownsLock=false, ready=false, fatal=false;
long login=0;
string server="", prefix="", lockName="";
int dayId=0, dailyLocked=0;
double dayStart=0, peak=0;
bool peakLocked=false, entryLocked=false;
string guard="Initializing", lastTrade="None";
datetime heartbeatLastAttempt=0;
const string heartbeatPath="RiskTrend\\heartbeat.csv";

bool DemoAllowed()
{
   return MQLInfoInteger(MQL_TESTER)!=0 ||
          AccountInfoInteger(ACCOUNT_TRADE_MODE)==ACCOUNT_TRADE_MODE_DEMO;
}
bool SameAccount()
{
   return DemoAllowed() && (tester ||
     (AccountInfoInteger(ACCOUNT_LOGIN)==login && AccountInfoString(ACCOUNT_SERVER)==server));
}
bool TradeAllowed()
{
   return SameAccount() && MQLInfoInteger(MQL_TRADE_ALLOWED) &&
          AccountInfoInteger(ACCOUNT_TRADE_ALLOWED) &&
          AccountInfoInteger(ACCOUNT_TRADE_EXPERT) &&
          (tester || (TerminalInfoInteger(TERMINAL_CONNECTED) &&
                      TerminalInfoInteger(TERMINAL_TRADE_ALLOWED)));
}
bool Good(const double v) { return MathIsValidNumber(v) && v!=EMPTY_VALUE; }
uint ServerHash(const string value)
{
   uint h=2166136261;
   for(int i=0;i<StringLen(value);i++) h=(h^(uint)StringGetCharacter(value,i))*16777619;
   return h;
}
datetime Now() { return tester?TimeCurrent():TimeTradeServer(); }
int DateId(const datetime now)
{
   MqlDateTime d;
   if(now<=0 || !TimeToStruct(now,d)) return 0;
   return d.year*10000+d.mon*100+d.day;
}
bool SetState(const string suffix,const double value)
{
   if(tester) return true;
   if(GlobalVariableSet(prefix+suffix,value)==0)
   {
      Print("Risk state write failed: ",suffix," ",GetLastError());
      fatal=true; return false;
   }
   return true;
}
bool LoadState()
{
   if(tester) return true;
   string keys[6]={"day","start","peak","daylock","peaklock","entrylock"};
   int count=0;
   for(int i=0;i<6;i++) if(GlobalVariableCheck(prefix+keys[i])) count++;
   if(count==0) return true;
   if(count!=6) { Print("Incomplete risk state; refusing entry."); return false; }
   double values[6];
   for(int i=0;i<6;i++)
      if(!GlobalVariableGet(prefix+keys[i],values[i]) || !Good(values[i])) return false;
   dayId=(int)values[0]; dayStart=values[1]; peak=values[2];
   dailyLocked=(int)values[3]; peakLocked=(values[4]!=0); entryLocked=(values[5]!=0);
   return dayId>0 && dayStart>0 && peak>0 && (dailyLocked==0 || dailyLocked==dayId) &&
          (values[4]==0 || values[4]==1) && (values[5]==0 || values[5]==1);
}
bool DailyState(const double eq)
{
   int today=DateId(Now());
   if(today<=0 || !Good(eq) || eq<=0) return false;
   bool changed=false;
   if(dayId==0)
   {
      dayId=today; dayStart=eq; peak=eq; dailyLocked=0; peakLocked=false; entryLocked=false;
      if(!SetState("start",dayStart) || !SetState("peak",peak) ||
         !SetState("daylock",0) || !SetState("peaklock",0) || !SetState("entrylock",0) || !SetState("day",dayId)) return false;
      changed=true;
   }
   else if(today<dayId) return false; // server date regression: no new entries
   else if(today!=dayId)
   {
      dayStart=eq; dayId=today; dailyLocked=0;
      if(!SetState("start",dayStart) || !SetState("daylock",0) || !SetState("day",dayId)) return false;
      changed=true;
   }
   if(eq>peak)
   {
      peak=eq;
      if(!SetState("peak",peak)) return false;
      changed=true;
   }
   if(dailyLocked!=dayId && RTLimitReached(eq,dayStart,InpDailyLossPct))
   {
      dailyLocked=dayId;
      if(!SetState("daylock",dailyLocked)) return false;
      Print("Daily equity lock activated."); changed=true;
   }
   if(!peakLocked && RTLimitReached(eq,peak,InpDrawdownPct))
   {
      peakLocked=true;
      if(!SetState("peaklock",1)) return false;
      Print("Peak drawdown lock activated."); changed=true;
   }
   if(changed && !tester) GlobalVariablesFlush();
   return !fatal;
}
void TechnicalSettings(RTTechnicalSettings &p)
{
   p.lookback=InpLookback; p.wing=InpPivotWing; p.divAge=InpDivergenceMaxAge;
   p.minConfirmations=InpMinConfirmations; p.toleranceATR=InpLevelToleranceATR;
   p.minDepthATR=InpPatternDepthATR; p.minRSIDifference=InpMinRSIDifference;
   p.golden=InpGoldenCross; p.reclaim=InpMAPullback; p.levels=InpLevelBreakRetest;
   p.trendlines=InpTrendlineBreak; p.doublePattern=InpDoublePattern; p.cup=InpCupHandle;
   p.divergence=InpRSIDivergence; p.requireDivergence=InpRequireDivergence;
   p.headShoulders=InpHeadShoulders; p.triangles=InpTriangles;
}
bool ValidTechnicalInputs()
{
   if(InpStrategy==RT_STRATEGY_EMA) return true;
   if(InpStrategy!=RT_STRATEGY_TECHNICAL) return false;
   RTTechnicalSettings p; TechnicalSettings(p);
   return RTValidTechnical(p) && RTValidCandleMode(InpCandleMode) &&
          RTValidMacroMode(InpMacroMode1) && RTValidMacroMode(InpMacroMode2) &&
          RTValidMacroMode(InpMacroMode3) && InpTechFastMA>=2 && InpTechSlowMA>InpTechFastMA &&
          InpTechSlowMA<=2000 && PeriodSeconds(InpContextTF)>PeriodSeconds(InpTF) &&
          Good(InpWeeklyBuyFloor) && Good(InpWeeklySellCeiling) &&
          InpWeeklyBuyFloor>=0 && InpWeeklyBuyFloor<=50 && InpWeeklySellCeiling>=50 &&
          InpWeeklySellCeiling<=100 && Good(InpStructureBufferATR) &&
          InpStructureBufferATR>=0 && InpStructureBufferATR<=2 &&
          Good(InpMaximumStopATR) && InpMaximumStopATR>=InpStopATR && InpMaximumStopATR<=20;
}
bool ValidInputs()
{
   // Reject non-finite values even for parameters with no explicit upper cap.
   if(!Good(InpRiskPct) || !Good(InpPortfolioPct) || !Good(InpDailyLossPct) ||
      !Good(InpDrawdownPct) || !Good(InpMaxLot) || !Good(InpMaxFreeMarginPct) ||
      !Good(InpCostBufferPct) || !Good(InpStopATR) || !Good(InpRewardRisk) ||
      !Good(InpMaxSpreadATR) || !Good(InpTrailStartATR) || !Good(InpTrailATR) ||
      !Good(InpRSIBuyMin) || !Good(InpRSIBuyMax) || !Good(InpRSISellMin) ||
      !Good(InpRSISellMax)) return false;
   return ValidTechnicalInputs() && InpFastEMA>=2 && InpSlowEMA>InpFastEMA && InpTrendEMA>InpSlowEMA &&
     InpTrendEMA<=2000 && InpRSIPeriod>=2 && InpRSIPeriod<=2000 &&
     InpATRPeriod>=2 && InpATRPeriod<=2000 && (InpAllowLong || InpAllowShort) &&
     RTValidSignalSettings(InpEntryMode,InpRSIBuyMin,InpRSIBuyMax,InpRSISellMin,InpRSISellMax) &&
     InpRiskPct>0 && InpRiskPct<=1 && InpPortfolioPct>=InpRiskPct && InpPortfolioPct<=3 &&
     InpDailyLossPct>=InpRiskPct && InpDailyLossPct<=5 &&
     InpDrawdownPct>=InpDailyLossPct && InpDrawdownPct<=15 &&
     InpMaxPositions>=1 && InpMaxPositions<=5 && InpMaxLot>0 &&
     InpMaxFreeMarginPct>0 && InpMaxFreeMarginPct<=50 &&
     InpCostBufferPct>=0 && InpCostBufferPct<=100 &&
     InpStopATR>0 && InpRewardRisk>=1 && InpMaxSpreadATR>0 && InpMaxSpreadATR<=0.5 &&
     InpTrailStartATR>0 && InpTrailATR>0 && InpMaxTickAgeSec>0 &&
     InpMaxSignalDelaySec>0 && InpMagic>0 && PeriodSeconds(InpTF)>0;
}
int FindMarket(const string symbol)
{
   for(int i=0;i<ArraySize(markets);i++) if(markets[i].symbol==symbol) return i;
   return -1;
}
bool AddMarket(const string s)
{
   if(FindMarket(s)>=0) return true;
   if(!SymbolSelect(s,true)) { Print("Unknown/unavailable symbol: ",s); return false; }
   int i=ArraySize(markets);
   if(ArrayResize(markets,i+1)!=i+1) return false;
   markets[i].symbol=s;
   markets[i].fast=INVALID_HANDLE; markets[i].slow=INVALID_HANDLE; markets[i].trend=INVALID_HANDLE;
   markets[i].rsi=INVALID_HANDLE; markets[i].atr=INVALID_HANDLE;
   markets[i].contextFast=INVALID_HANDLE; markets[i].contextSlow=INVALID_HANDLE; markets[i].weeklyRSI=INVALID_HANDLE;
   if(InpStrategy==RT_STRATEGY_TECHNICAL)
   {
      markets[i].fast=iMA(s,InpTF,InpTechFastMA,0,MODE_SMA,PRICE_CLOSE);
      markets[i].slow=iMA(s,InpTF,InpTechSlowMA,0,MODE_SMA,PRICE_CLOSE);
      markets[i].contextFast=iMA(s,InpContextTF,InpTechFastMA,0,MODE_SMA,PRICE_CLOSE);
      markets[i].contextSlow=iMA(s,InpContextTF,InpTechSlowMA,0,MODE_SMA,PRICE_CLOSE);
      if(InpUseWeeklyRSI) markets[i].weeklyRSI=iRSI(s,PERIOD_W1,InpRSIPeriod,PRICE_CLOSE);
   }
   else
   {
      markets[i].fast=iMA(s,InpTF,InpFastEMA,0,MODE_EMA,PRICE_CLOSE);
      markets[i].slow=iMA(s,InpTF,InpSlowEMA,0,MODE_EMA,PRICE_CLOSE);
      markets[i].trend=iMA(s,InpTF,InpTrendEMA,0,MODE_EMA,PRICE_CLOSE);
   }
   markets[i].rsi=iRSI(s,InpTF,InpRSIPeriod,PRICE_CLOSE);
   markets[i].atr=iATR(s,InpTF,InpATRPeriod);
   markets[i].lastBar=0; markets[i].status="Warming up"; markets[i].analysis="";
   return markets[i].fast!=INVALID_HANDLE && markets[i].slow!=INVALID_HANDLE &&
     markets[i].rsi!=INVALID_HANDLE && markets[i].atr!=INVALID_HANDLE &&
     ((InpStrategy==RT_STRATEGY_EMA && markets[i].trend!=INVALID_HANDLE) ||
      (InpStrategy==RT_STRATEGY_TECHNICAL && markets[i].contextFast!=INVALID_HANDLE &&
       markets[i].contextSlow!=INVALID_HANDLE && (!InpUseWeeklyRSI || markets[i].weeklyRSI!=INVALID_HANDLE)));
}
void ResetMacroRefs()
{
   for(int k=0;k<3;k++)
   {
      macroRefs[k].symbol=""; macroRefs[k].mode=RT_MACRO_OFF;
      macroRefs[k].fast=INVALID_HANDLE; macroRefs[k].slow=INVALID_HANDLE;
   }
}
bool AddMacroRef(const int i,string s,const RTMacroMode mode)
{
   if(mode==RT_MACRO_OFF) return true;
   StringTrimLeft(s); StringTrimRight(s);
   if(s=="" || !SymbolSelect(s,true)) { Print("Macro symbol unavailable: ",s); return false; }
   for(int k=0;k<i;k++) if(macroRefs[k].mode!=RT_MACRO_OFF && macroRefs[k].symbol==s)
   { Print("Duplicate macro symbol: ",s); return false; }
   macroRefs[i].symbol=s; macroRefs[i].mode=mode;
   macroRefs[i].fast=iMA(s,InpContextTF,InpTechFastMA,0,MODE_SMA,PRICE_CLOSE);
   macroRefs[i].slow=iMA(s,InpContextTF,InpTechSlowMA,0,MODE_SMA,PRICE_CLOSE);
   return macroRefs[i].fast!=INVALID_HANDLE && macroRefs[i].slow!=INVALID_HANDLE;
}
int OnInit()
{
   heartbeatLastAttempt=0;
   ResetMacroRefs();
   tester=MQLInfoInteger(MQL_TESTER)!=0;
   if(!DemoAllowed()) { Print("DEMO ONLY: real and contest accounts refused."); return INIT_FAILED; }
   if(!ValidInputs()) { Print("Invalid inputs."); return INIT_PARAMETERS_INCORRECT; }
   login=AccountInfoInteger(ACCOUNT_LOGIN); server=AccountInfoString(ACCOUNT_SERVER);
   prefix=StringFormat("RT01.%I64d.%u.",login,ServerHash(server));
   lockName=prefix+"instance";
   if(!tester)
   {
      if(!GlobalVariableCheck(lockName) && !GlobalVariableTemp(lockName)) return INIT_FAILED;
      if(!GlobalVariableSetOnCondition(lockName,1,0))
      { Print("One RiskTrend instance per account/terminal."); return INIT_FAILED; }
      ownsLock=true;
      if(!LoadState()) return INIT_FAILED;
   }
   string list=InpSymbols; StringTrimLeft(list); StringTrimRight(list);
   if(list=="") list=_Symbol;
   string names[];
   int n=StringSplit(list,',',names);
   if(n<1 || n>12) { Print("Use 1-12 comma-separated symbols."); return INIT_PARAMETERS_INCORRECT; }
   for(int i=0;i<n;i++)
   {
      StringTrimLeft(names[i]); StringTrimRight(names[i]);
      if(names[i]=="" || !AddMarket(names[i])) return INIT_FAILED;
   }
   referenceSymbol="";
   if(InpStrategy==RT_STRATEGY_TECHNICAL)
   {
      referenceSymbol=InpReferenceSymbol; StringTrimLeft(referenceSymbol); StringTrimRight(referenceSymbol);
      if(referenceSymbol!="")
      {
         if(!SymbolSelect(referenceSymbol,true)) { Print("Reference symbol unavailable."); return INIT_FAILED; }
         referenceFast=iMA(referenceSymbol,InpContextTF,InpTechFastMA,0,MODE_SMA,PRICE_CLOSE);
         referenceSlow=iMA(referenceSymbol,InpContextTF,InpTechSlowMA,0,MODE_SMA,PRICE_CLOSE);
         if(referenceFast==INVALID_HANDLE || referenceSlow==INVALID_HANDLE) return INIT_FAILED;
      }
   }
   if(InpStrategy==RT_STRATEGY_TECHNICAL &&
      (!AddMacroRef(0,InpMacroSymbol1,InpMacroMode1) ||
       !AddMacroRef(1,InpMacroSymbol2,InpMacroMode2) ||
       !AddMacroRef(2,InpMacroSymbol3,InpMacroMode3))) return INIT_FAILED;
   trade.SetExpertMagicNumber(InpMagic);
   trade.SetDeviationInPoints(InpDeviationPoints);
   trade.SetAsyncMode(false);
   if(!tester && !EventSetTimer(1)) return INIT_FAILED;
   ready=true;
   Print("RiskTrend DEMO ready; Entries=",InpEnableEntries," symbols=",ArraySize(markets));
   return INIT_SUCCEEDED;
}
void OnDeinit(const int reason)
{
   EventKillTimer();
   for(int i=0;i<ArraySize(markets);i++)
   {
      if(markets[i].fast!=INVALID_HANDLE) IndicatorRelease(markets[i].fast);
      if(markets[i].slow!=INVALID_HANDLE) IndicatorRelease(markets[i].slow);
      if(markets[i].trend!=INVALID_HANDLE) IndicatorRelease(markets[i].trend);
      if(markets[i].rsi!=INVALID_HANDLE) IndicatorRelease(markets[i].rsi);
      if(markets[i].atr!=INVALID_HANDLE) IndicatorRelease(markets[i].atr);
      if(markets[i].contextFast!=INVALID_HANDLE) IndicatorRelease(markets[i].contextFast);
      if(markets[i].contextSlow!=INVALID_HANDLE) IndicatorRelease(markets[i].contextSlow);
      if(markets[i].weeklyRSI!=INVALID_HANDLE) IndicatorRelease(markets[i].weeklyRSI);
   }
   if(referenceFast!=INVALID_HANDLE) IndicatorRelease(referenceFast);
   if(referenceSlow!=INVALID_HANDLE) IndicatorRelease(referenceSlow);
   referenceFast=INVALID_HANDLE; referenceSlow=INVALID_HANDLE; referenceSymbol="";
   for(int k=0;k<3;k++)
   {
      if(macroRefs[k].fast!=INVALID_HANDLE) IndicatorRelease(macroRefs[k].fast);
      if(macroRefs[k].slow!=INVALID_HANDLE) IndicatorRelease(macroRefs[k].slow);
   }
   ResetMacroRefs();
   if(ownsLock)
   {
      if(!tester) FileDelete(heartbeatPath);
      GlobalVariableSetOnCondition(lockName,0,1);
   }
   ready=false; Comment("");
}
bool Buffer(const int handle,const int shift,double &value)
{
   double b[1];
   if(BarsCalculated(handle)<shift+1 || CopyBuffer(handle,0,shift,1,b)!=1) return false;
   value=b[0]; return Good(value);
}
bool FreshTick(const string s,MqlTick &tick)
{
   if(!SymbolInfoTick(s,tick) || tick.bid<=0 || tick.ask<tick.bid ||
      !Good(tick.ask) || !Good(tick.bid) || tick.time<=0) return false;
   datetime now=Now();
   return now>=tick.time && now-tick.time<=InpMaxTickAgeSec;
}
double GridPrice(const string s,const double v,const bool up)
{
   double size=SymbolInfoDouble(s,SYMBOL_TRADE_TICK_SIZE);
   if(size<=0 || !Good(v)) return 0;
   double units=v/size;
   double p=(up?MathCeil(units-1e-9):MathFloor(units+1e-9))*size;
   return NormalizeDouble(p,(int)SymbolInfoInteger(s,SYMBOL_DIGITS));
}
double StopGap(const string s)
{
   double pt=SymbolInfoDouble(s,SYMBOL_POINT), ts=SymbolInfoDouble(s,SYMBOL_TRADE_TICK_SIZE);
   if(pt<=0 || ts<=0) return 0;
   long stops=SymbolInfoInteger(s,SYMBOL_TRADE_STOPS_LEVEL);
   long freeze=SymbolInfoInteger(s,SYMBOL_TRADE_FREEZE_LEVEL);
   return RTMax((double)stops,(double)freeze)*pt+2*ts;
}
bool Accepted()
{
   uint r=trade.ResultRetcode();
   return r==TRADE_RETCODE_DONE || r==TRADE_RETCODE_DONE_PARTIAL || r==TRADE_RETCODE_PLACED;
}
void TradeLog(const string action,const string s,const bool callOk)
{
   lastTrade=StringFormat("%s %s | %u %s",action,s,trade.ResultRetcode(),trade.ResultRetcodeDescription());
   Print(lastTrade," call=",callOk);
}
// Refuse account interference and count worst additional loss from current executable quote to SL.
bool PortfolioRisk(const string target,int &count,double &risk,string &why)
{
   count=0; risk=0;
   if(OrdersTotal()>0) { why="Pending order exists"; return false; }
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      ulong ticket=PositionGetTicket(i);
      if(ticket==0 || !PositionSelectByTicket(ticket)) { why="Position read failed"; return false; }
      string s=PositionGetString(POSITION_SYMBOL);
      if((ulong)PositionGetInteger(POSITION_MAGIC)!=InpMagic || FindMarket(s)<0)
      { why="Foreign/unmanaged position"; return false; }
      if(s==target) { why="Already positioned"; return false; }
      double sl=PositionGetDouble(POSITION_SL), vol=PositionGetDouble(POSITION_VOLUME);
      MqlTick t;
      if(sl<=0 || vol<=0 || !FreshTick(s,t)) { why="Unknown position risk"; return false; }
      bool buy=PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY;
      double p=0;
      if((buy && sl>=t.bid) || (!buy && sl<=t.ask))
      { why="Position at stop; wait"; return false; }
      if(!OrderCalcProfit(buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL,s,vol,buy?t.bid:t.ask,sl,p) || !Good(p))
      { why="Open risk calculation failed"; return false; }
      risk+=RTMax(0,-p)*(1+InpCostBufferPct/100.0); count++;
   }
   if(count>=InpMaxPositions) { why="Max positions"; return false; }
   return true;
}
bool SideAllowed(const string s,const bool buy)
{
   long mode=SymbolInfoInteger(s,SYMBOL_TRADE_MODE);
   long orders=SymbolInfoInteger(s,SYMBOL_ORDER_MODE);
   return (mode==SYMBOL_TRADE_MODE_FULL ||
       (buy && mode==SYMBOL_TRADE_MODE_LONGONLY) || (!buy && mode==SYMBOL_TRADE_MODE_SHORTONLY)) &&
       (orders & SYMBOL_ORDER_MARKET)!=0 && (orders & SYMBOL_ORDER_SL)!=0 && (orders & SYMBOL_ORDER_TP)!=0;
}
// Durable write-ahead latch: if the terminal disconnects or the broker
// response is ambiguous, there is no blind repeat on another symbol or restart.
bool SetEntryLock(const bool locked)
{
   if(!SetState("entrylock",locked?1:0)) { entryLocked=true; return false; }
   entryLocked=locked;
   if(!tester) GlobalVariablesFlush();
   return true;
}
bool ProtectedPositionVisible(const string s,const double budget)
{
   for(int j=PositionsTotal()-1;j>=0;j--)
   {
      ulong ticket=PositionGetTicket(j);
      if(ticket!=0 && PositionSelectByTicket(ticket) &&
         PositionGetString(POSITION_SYMBOL)==s && (ulong)PositionGetInteger(POSITION_MAGIC)==InpMagic)
      {
         double sl=PositionGetDouble(POSITION_SL),tp=PositionGetDouble(POSITION_TP);
         double volume=PositionGetDouble(POSITION_VOLUME),open=PositionGetDouble(POSITION_PRICE_OPEN);
         bool buy=PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY;
         double result=0;
         if(!Good(sl) || !Good(tp) || !Good(volume) || !Good(open) ||
            sl<=0 || tp<=0 || volume<=0 || open<=0 ||
            (buy && (sl>=open || tp<=open)) || (!buy && (sl<=open || tp>=open))) return false;
         return OrderCalcProfit(buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL,s,volume,open,sl,result) &&
                Good(result) && result<0 && -result*(1+InpCostBufferPct/100.0)<=budget+1e-8;
      }
   }
   return false;
}
void Enter(const int i,const int signal,const double atr,const double structuralStop=0)
{
   string s=markets[i].symbol;
   bool buy=signal>0;
   if(!InpEnableEntries || !TradeAllowed() || fatal || entryLocked || !SameAccount()) { markets[i].status="Entries disabled"; return; }
   if(!DailyState(AccountInfoDouble(ACCOUNT_EQUITY)) || dailyLocked==dayId || peakLocked)
   { markets[i].status="Equity lock"; return; }
   if(!SideAllowed(s,buy)) { markets[i].status="Order mode blocked"; return; }
   int count; double existing; string why="";
   if(!PortfolioRisk(s,count,existing,why)) { markets[i].status=why; return; }
   MqlTick t;
   if(!FreshTick(s,t) || atr<=0) { markets[i].status="No fresh quote"; return; }
   if((t.ask-t.bid)/atr>InpMaxSpreadATR) { markets[i].status="High spread"; return; }
   double gap=StopGap(s);
   if(gap<=0) { markets[i].status="Bad stop grid"; return; }
   double entry=buy?t.ask:t.bid;
   double rawStop=buy?RTMin(entry-InpStopATR*atr,t.bid-gap):RTMax(entry+InpStopATR*atr,t.ask+gap);
   if(InpStrategy==RT_STRATEGY_TECHNICAL && InpStructureStop)
   {
      if(!Good(structuralStop) || structuralStop<=0 || (buy?structuralStop>=t.bid:structuralStop<=t.ask))
      { markets[i].status="No valid structure stop"; return; }
      rawStop=buy?RTMin(rawStop,structuralStop):RTMax(rawStop,structuralStop);
   }
   double sl=GridPrice(s,rawStop,!buy);
   double dist=MathAbs(entry-sl);
   if(InpStrategy==RT_STRATEGY_TECHNICAL && dist>InpMaximumStopATR*atr)
   { markets[i].status="Stop distance above ATR cap"; return; }
   double tp=GridPrice(s,buy?RTMax(entry+InpRewardRisk*dist,t.bid+gap):
                             RTMin(entry-InpRewardRisk*dist,t.ask-gap),buy);
   if(sl<=0 || tp<=0 || dist<=0 || (buy&&(sl>=t.bid||tp<=t.ask)) ||
      (!buy&&(sl<=t.ask||tp>=t.bid))) { markets[i].status="Invalid stops"; return; }
   ENUM_ORDER_TYPE type=buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL;
   double equity=AccountInfoDouble(ACCOUNT_EQUITY);
   double budget=RTLossBudget(equity,InpRiskPct,InpPortfolioPct,existing,dayStart,
                             InpDailyLossPct,peak,InpDrawdownPct);
   double minLot=SymbolInfoDouble(s,SYMBOL_VOLUME_MIN);
   double maxLot=RTMin(SymbolInfoDouble(s,SYMBOL_VOLUME_MAX),InpMaxLot);
   double limit=SymbolInfoDouble(s,SYMBOL_VOLUME_LIMIT);
   if(limit>0) maxLot=RTMin(maxLot,limit);
   double step=SymbolInfoDouble(s,SYMBOL_VOLUME_STEP), estimate=0;
   double slipped=entry+(buy?1:-1)*(double)InpDeviationPoints*SymbolInfoDouble(s,SYMBOL_POINT);
   double worst=GridPrice(s,slipped,buy);
   if(budget<=0 || minLot<=0 || maxLot<minLot || worst<=0 ||
      !OrderCalcProfit(type,s,minLot,worst,sl,estimate) || !Good(estimate) || estimate>=0)
   { markets[i].status="No safe risk budget"; return; }
   double perLot=-estimate/minLot*(1+InpCostBufferPct/100.0);
   double volume=NormalizeDouble(RTVolumeFloor(budget/perLot,minLot,maxLot,step),8);
   if(volume<minLot) { markets[i].status="Min lot too risky"; return; }
   double actual=0,margin=0,freeMargin=AccountInfoDouble(ACCOUNT_MARGIN_FREE);
   if(!Good(freeMargin) || freeMargin<=0 ||
      !OrderCalcProfit(type,s,volume,worst,sl,actual) || !Good(actual) || actual>=0 ||
      -actual*(1+InpCostBufferPct/100.0)>budget+1e-8 ||
      !OrderCalcMargin(type,s,volume,worst,margin) || !Good(margin) || margin<0 ||
      margin>freeMargin*InpMaxFreeMarginPct/100.0)
   { markets[i].status="Risk/margin check failed"; return; }
   // Broker-specific filling mode; refuse to send if durable state is unavailable.
   if(!trade.SetTypeFillingBySymbol(s)) { markets[i].status="Unsupported fill mode"; return; }
   if(!TradeAllowed() || !SetEntryLock(true)) return;
   if(!TradeAllowed()) { SetEntryLock(false); return; } // no request was sent
   bool ok=buy?trade.Buy(volume,s,entry,sl,tp,"RT DEMO"):
               trade.Sell(volume,s,entry,sl,tp,"RT DEMO");
   TradeLog(buy?"BUY":"SELL",s,ok);
   uint result=trade.ResultRetcode();
   if(ok && (result==TRADE_RETCODE_DONE || result==TRADE_RETCODE_DONE_PARTIAL) &&
      ProtectedPositionVisible(s,budget))
   {
      markets[i].status=SetEntryLock(false)?"Position confirmed with SL/TP":"State fault";
   }
   else if(result==TRADE_RETCODE_REJECT)
   {
      markets[i].status=SetEntryLock(false)?"Order refused":"State fault";
   }
   else
   {
      // Includes timeout, connection failure, PLACED, and accepted-but-not-visible.
      // Keep persistent lock; only a new, separate demo experiment should resume.
      fatal=true;
      markets[i].status="Unresolved request; entry lock";
      Print("RiskTrend: unresolved trade response. Inspect demo History/Journal and do not retry.");
   }
}
void ManagePositions()
{
   if(!TradeAllowed()) return;
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      ulong ticket=PositionGetTicket(i);
      if(ticket==0 || !PositionSelectByTicket(ticket) ||
         (ulong)PositionGetInteger(POSITION_MAGIC)!=InpMagic) continue;
      string s=PositionGetString(POSITION_SYMBOL);
      int index=FindMarket(s);
      if(index<0) continue;
      double sl=PositionGetDouble(POSITION_SL),tp=PositionGetDouble(POSITION_TP);
      if(sl<=0 || tp<=0)
      {
         // Unexpected unprotected bot position: refuse new entries and attempt exit.
         fatal=true;
         if(trade.SetTypeFillingBySymbol(s) && TradeAllowed())
         {
            bool ok=trade.PositionClose(ticket,InpDeviationPoints);
            TradeLog("UNPROTECTED EXIT",s,ok);
         }
         continue;
      }
      if(!InpTrailing) continue;
      double atr=0, open=PositionGetDouble(POSITION_PRICE_OPEN);
      MqlTick t;
      if(!Buffer(markets[index].atr,1,atr) || atr<=0 || !FreshTick(s,t)) continue;
      bool buy=PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY;
      double gap=StopGap(s), grid=SymbolInfoDouble(s,SYMBOL_TRADE_TICK_SIZE);
      if(gap<=0 || grid<=0) continue;
      if(buy && t.bid-open<InpTrailStartATR*atr) continue;
      if(!buy && open-t.ask<InpTrailStartATR*atr) continue;
      double candidate=GridPrice(s,buy?RTMin(t.bid-InpTrailATR*atr,t.bid-gap):
                            RTMax(t.ask+InpTrailATR*atr,t.ask+gap),!buy);
      if(candidate<=0) continue;
      if((buy && (candidate<sl+grid*0.99 || candidate>=tp)) ||
         (!buy && (candidate>sl-grid*0.99 || candidate<=tp))) continue;
      // Never loosen the existing stop; check server result.
      if(!TradeAllowed()) return;
      bool ok=trade.PositionModify(ticket,candidate,tp);
      if(!ok || !Accepted()) TradeLog("TRAIL FAILED",s,ok);
   }
}
bool ContextRegime(const string s,const int fastHandle,const int slowHandle,const datetime entryBar,int &regime)
{
   datetime contextBar=iTime(s,InpContextTF,0);
   double fast=0,slow=0,close=iClose(s,InpContextTF,1);
   if(contextBar<=0 || contextBar>entryBar || entryBar-contextBar>2*PeriodSeconds(InpContextTF) ||
      Bars(s,InpContextTF)<InpTechSlowMA+2 || !Good(close) || close<=0 ||
      !Buffer(fastHandle,1,fast) || !Buffer(slowHandle,1,slow) || fast<=0 || slow<=0 ||
      iTime(s,InpContextTF,0)!=contextBar) return false;
   regime=RTRegime(close,fast,slow);
   return true;
}
void ScanTechnical(const int i,const datetime bar,const bool allow)
{
   string s=markets[i].symbol;
   markets[i].analysis="";
   RTTechnicalSettings p; TechnicalSettings(p);
   int warmup=InpTechSlowMA;
   if(InpRSIPeriod+InpLookback>warmup) warmup=InpRSIPeriod+InpLookback;
   if(InpATRPeriod>warmup) warmup=InpATRPeriod;
   double ma1=0,ma2=0,slow1=0,slow2=0,atr=0;
   int context=0,reference=0;
   if(Bars(s,InpTF)<warmup+3 || !Buffer(markets[i].fast,1,ma1) ||
      !Buffer(markets[i].fast,2,ma2) || !Buffer(markets[i].slow,1,slow1) ||
      !Buffer(markets[i].slow,2,slow2) || !Buffer(markets[i].atr,1,atr) || atr<=0 ||
      ma1<=0 || ma2<=0 || slow1<=0 || slow2<=0 ||
      !ContextRegime(s,markets[i].contextFast,markets[i].contextSlow,bar,context))
   { markets[i].status="Technical data not ready"; return; }
   if(referenceSymbol!="" &&
      !ContextRegime(referenceSymbol,referenceFast,referenceSlow,bar,reference))
   { markets[i].status="Reference data not ready"; return; }
   int macroRegimes[3]={0,0,0};
   for(int k=0;k<3;k++)
      if(macroRefs[k].mode!=RT_MACRO_OFF &&
         !ContextRegime(macroRefs[k].symbol,macroRefs[k].fast,macroRefs[k].slow,bar,macroRegimes[k]))
      { markets[i].status="Macro data not ready: "+macroRefs[k].symbol; return; }
   double weekly=50;
   if(InpUseWeeklyRSI)
   {
      datetime week=iTime(s,PERIOD_W1,0);
      if(week<=0 || week>bar || bar-week>2*PeriodSeconds(PERIOD_W1) ||
         Bars(s,PERIOD_W1)<InpRSIPeriod+2 || !Buffer(markets[i].weeklyRSI,1,weekly) ||
         weekly<0 || weekly>100 || iTime(s,PERIOD_W1,0)!=week)
      { markets[i].status="Weekly RSI not ready"; return; }
   }
   RTWindow w; w.count=InpLookback;
   for(int k=0;k<w.count;k++)
   {
      int shift=k+1; // Only closed candles. Pivot confirmation never sees candle 0.
      w.bars[k].high=iHigh(s,InpTF,shift); w.bars[k].low=iLow(s,InpTF,shift);
      w.bars[k].close=iClose(s,InpTF,shift);
      if(!Good(w.bars[k].high) || !Good(w.bars[k].low) || !Good(w.bars[k].close) ||
         w.bars[k].low<=0 || w.bars[k].high<w.bars[k].low ||
         w.bars[k].close<w.bars[k].low || w.bars[k].close>w.bars[k].high ||
         !Buffer(markets[i].rsi,shift,w.bars[k].rsi) || w.bars[k].rsi<0 || w.bars[k].rsi>100)
      { markets[i].status="Technical candles not ready"; return; }
   }
   RTFiveCandles candleWindow={};
   if(InpCandleMode!=RT_CANDLE_OFF)
   {
      for(int k=0;k<5;k++)
      {
         candleWindow.b[k].open=iOpen(s,InpTF,k+1);
         candleWindow.b[k].high=w.bars[k].high; candleWindow.b[k].low=w.bars[k].low;
         candleWindow.b[k].close=w.bars[k].close;
         if(!Good(candleWindow.b[k].open) || !RTValidOHLC(candleWindow.b[k]))
         { markets[i].status="Candle open data not ready"; return; }
      }
   }
   if(iTime(s,InpTF,0)!=bar) return;
   markets[i].lastBar=bar;
   RTTechnicalResult result;
   RTTechnicalSignal(w,p,ma1,ma2,slow1,slow2,atr,context,
                     InpRSIBuyMin,InpRSIBuyMax,InpRSISellMin,InpRSISellMax,result);
   markets[i].analysis=StringFormat("Context %d | B:%d S:%d | RSI %.1f | div %d/%d",
       context,result.buyFlags,result.sellFlags,w.bars[0].rsi,(int)result.bullDiv,(int)result.bearDiv);
   int signal=result.signal;
   if(signal!=0)
   {
      for(int k=0;k<3;k++)
         if(!RTMacroPass(macroRefs[k].mode,signal,macroRegimes[k]))
         { markets[i].status="Macro trend veto: "+macroRefs[k].symbol; return; }
      if(InpCandleMode!=RT_CANDLE_OFF && !RTCandlePass(candleWindow,InpCandleMode,signal))
      { markets[i].status="Candle confirmation veto"; return; }
   }
   if(signal!=0 && referenceSymbol!="" && reference!=signal)
   { markets[i].status="Reference trend veto"; return; }
   if(signal!=0 && InpUseWeeklyRSI &&
      ((signal>0 && weekly<InpWeeklyBuyFloor) || (signal<0 && weekly>InpWeeklySellCeiling)))
   { markets[i].status="Weekly RSI veto"; return; }
   if((signal>0 && !InpAllowLong) || (signal<0 && !InpAllowShort)) signal=0;
   if(signal==0) { markets[i].status=StringFormat("No technical entry | B:%d S:%d D:%d/%d",
         result.buyFlags,result.sellFlags,(int)result.bullDiv,(int)result.bearDiv); return; }
   int flags=signal>0?result.buyFlags:result.sellFlags;
   Print("TECH ",s," flags=",flags," context=",context," divergence=",signal>0?result.bullDiv:result.bearDiv);
   if(!allow) { markets[i].status="Signal; guard blocked"; return; }
   double anchor=signal>0?result.support:result.resistance;
   double stop=anchor>0?anchor+(signal>0?-1:1)*InpStructureBufferATR*atr:0;
   Enter(i,signal,atr,stop);
}
void Scan(const int i,const bool allow)
{
   string s=markets[i].symbol;
   datetime bar=iTime(s,InpTF,0);
   if(bar<=0) { markets[i].status="Waiting for bars"; return; }
   if(markets[i].lastBar==0) { markets[i].lastBar=bar; markets[i].status="Waiting for next bar"; return; }
   if(bar<=markets[i].lastBar) return;
   if(Now()-bar>InpMaxSignalDelaySec)
   { markets[i].lastBar=bar; markets[i].status="Late bar skipped"; return; }
   if(InpStrategy==RT_STRATEGY_TECHNICAL) { ScanTechnical(i,bar,allow); return; }
   double f1=0,f2=0,s1=0,s2=0,trend=0,rsi=0,atr=0;
   double close=iClose(s,InpTF,1), previousClose=iClose(s,InpTF,2);
   int warmup=InpTrendEMA;
   if(InpRSIPeriod>warmup) warmup=InpRSIPeriod;
   if(InpATRPeriod>warmup) warmup=InpATRPeriod;
   if(Bars(s,InpTF)<warmup+3 || !Good(close) || close<=0 ||
      !Good(previousClose) || previousClose<=0 ||
      !Buffer(markets[i].fast,1,f1) || !Buffer(markets[i].fast,2,f2) ||
      !Buffer(markets[i].slow,1,s1) || !Buffer(markets[i].slow,2,s2) ||
      !Buffer(markets[i].trend,1,trend) || !Buffer(markets[i].rsi,1,rsi) ||
      !Buffer(markets[i].atr,1,atr) || atr<=0) { markets[i].status="Indicators not ready"; return; }
   // Verify all reads still refer to the same closed candles.
   if(iTime(s,InpTF,0)!=bar) return;
   markets[i].lastBar=bar;
   int signal=RTTrendSignal(f1,f2,s1,s2,close,previousClose,trend,rsi,
                            InpEntryMode,InpRSIBuyMin,InpRSIBuyMax,InpRSISellMin,InpRSISellMax);
   if((signal>0 && !InpAllowLong) || (signal<0 && !InpAllowShort)) signal=0;
   if(signal==0) { markets[i].status="No trend entry"; return; }
   if(!allow) { markets[i].status="Signal; guard blocked"; return; }
   Enter(i,signal,atr);
}
void Panel(const double eq)
{
   if(tester && !MQLInfoInteger(MQL_VISUAL_MODE)) return;
   string panel="RiskTrend 0.8 | DEMO ONLY\n"+
     "Status: "+guard+" | Entries: "+(InpEnableEntries?"ON":"OFF")+"\n"+
     StringFormat("Equity %.2f | Day start %.2f | Peak %.2f\n",eq,dayStart,peak)+
     StringFormat("Daily DD %.2f%% / %.2f%% | Peak DD %.2f%% / %.2f%%\n",
       dayStart>0?RTMax(0,(dayStart-eq)/dayStart*100):0,InpDailyLossPct,
       peak>0?RTMax(0,(peak-eq)/peak*100):0,InpDrawdownPct)+
     "Last: "+lastTrade+"\n";
   for(int i=0;i<ArraySize(markets);i++)
   {
      panel+=markets[i].symbol+" | "+markets[i].status+"\n";
      if(markets[i].analysis!="") panel+="  "+markets[i].analysis+"\n";
   }
   Comment(panel);
}
// Demo-only local telemetry. Never contains account ID, server, equity, trade or credentials.
void WriteHeartbeat(const bool stateOk)
{
   if(tester || !ready || !ownsLock || !SameAccount()) return;
   datetime now=TimeGMT();
   if(now<=0 || (heartbeatLastAttempt>0 && now>=heartbeatLastAttempt && now-heartbeatLastAttempt<30)) return;
   heartbeatLastAttempt=now; // throttle even on I/O failure; never change trading permissions
   int file=FileOpen(heartbeatPath,FILE_WRITE|FILE_CSV|FILE_ANSI|FILE_SHARE_READ,',');
   if(file==INVALID_HANDLE) { Print("RiskTrend heartbeat write unavailable"); return; }
   uint header=FileWrite(file,"schema","utc_unix","connected","entries_enabled","state_ok","guard");
   uint row=FileWrite(file,1,(long)now,(int)TerminalInfoInteger(TERMINAL_CONNECTED),
                     (int)InpEnableEntries,(int)stateOk,guard);
   FileClose(file);
   if(header==0 || row==0) Print("RiskTrend heartbeat incomplete");
}
void Cycle()
{
   if(!ready || !SameAccount()) return;
   double equity=AccountInfoDouble(ACCOUNT_EQUITY);
   bool stateOk=(tester || TerminalInfoInteger(TERMINAL_CONNECTED)) && DailyState(equity);
   ManagePositions();
   if(fatal || !stateOk) guard="FAULT / STATE UNAVAILABLE";
   else if(entryLocked) guard="ENTRY LOCK";
   else if(peakLocked) guard="PEAK LOCK";
   else if(dailyLocked==dayId) guard="DAILY LOCK";
   else if(!InpEnableEntries) guard="MONITOR ONLY";
   else if(!TradeAllowed()) guard="TRADING NOT ALLOWED";
   else guard="SCAN";
   bool allow=guard=="SCAN";
   for(int i=0;i<ArraySize(markets);i++) Scan(i,allow);
   if(entryLocked) guard="ENTRY LOCK";
   else if(fatal) guard="FAULT / STATE UNAVAILABLE";
   Panel(equity);
   WriteHeartbeat(stateOk && !fatal);
}
void OnTimer() { if(!tester) Cycle(); }
void OnTick() { if(tester) Cycle(); }
