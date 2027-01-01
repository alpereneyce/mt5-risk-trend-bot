// Non-trading diagnostic script. Never submits an order or changes risk configuration.
#property strict
#property version "1.000"
#property description "Read-only broker symbol/history/tick readiness for RiskTrend tester"
void OnStart()
{
   // Write the same fixed schema even when the demo account is absent.
   bool connected=(bool)TerminalInfoInteger(TERMINAL_CONNECTED);
   bool hasAccount=AccountInfoInteger(ACCOUNT_LOGIN)>0;
   bool demo=hasAccount && AccountInfoInteger(ACCOUNT_TRADE_MODE)==ACCOUNT_TRADE_MODE_DEMO;
   bool tradingAllowed=(bool)TerminalInfoInteger(TERMINAL_TRADE_ALLOWED);
   string symbol=_Symbol;
   bool exact=(symbol=="EURUSD");
   int d1=-1,h4Start=-1,h4End=-1,tickStart=-1,tickEnd=-1;
   int d1Err=0,h4StartErr=0,h4EndErr=0,tickStartErr=0,tickEndErr=0;
   bool selected=false;
   if(connected && demo && exact && !tradingAllowed)
   {
      selected=SymbolSelect(symbol,true);
      if(selected)
      {
         MqlRates rates[];
         MqlTick ticks[];
         ResetLastError();
         d1=CopyRates(symbol,PERIOD_D1,D'2024.01.01 00:00',D'2024.12.31 23:59',rates);d1Err=GetLastError();
         ResetLastError();
         h4Start=CopyRates(symbol,PERIOD_H4,D'2025.01.02 00:00',D'2025.01.09 23:59',rates);h4StartErr=GetLastError();
         ResetLastError();
         h4End=CopyRates(symbol,PERIOD_H4,D'2026.12.21 00:00',D'2026.12.29 23:59',rates);h4EndErr=GetLastError();
         // Bounded one-minute samples, NOT proof of coverage over the entire test period.
         ResetLastError();
         tickStart=CopyTicksRange(symbol,ticks,COPY_TICKS_ALL,(ulong)D'2025.01.08 12:00'*1000,(ulong)D'2025.01.08 12:01'*1000-1);tickStartErr=GetLastError();
         ResetLastError();
         tickEnd=CopyTicksRange(symbol,ticks,COPY_TICKS_ALL,(ulong)D'2026.12.23 12:00'*1000,(ulong)D'2026.12.23 12:01'*1000-1);tickEndErr=GetLastError();
      }
   }
   int f=FileOpen("RiskTrend\\tester-readiness.json",FILE_WRITE|FILE_TXT|FILE_ANSI);
   if(f==INVALID_HANDLE) { Print("RiskTrend readiness output could not be opened");return; }
   string json=StringFormat("{\"schema\":1,\"connected\":%d,\"account_present\":%d,\"demo_account\":%d,\"live_trading_allowed\":%d,\"eurusd_chart\":%d,\"symbol_selected\":%d,\"d1_warmup_bars\":%d,\"d1_error\":%d,\"h4_start_sample_bars\":%d,\"h4_start_error\":%d,\"h4_end_sample_bars\":%d,\"h4_end_error\":%d,\"start_minute_ticks\":%d,\"start_ticks_error\":%d,\"end_minute_ticks\":%d,\"end_ticks_error\":%d}",
         (int)connected,(int)hasAccount,(int)demo,(int)tradingAllowed,(int)exact,(int)selected,d1,d1Err,h4Start,h4StartErr,h4End,h4EndErr,tickStart,tickStartErr,tickEnd,tickEndErr);
   FileWriteString(f,json);FileClose(f);
}
