// Non-trading diagnostic script. Never submits an order or changes risk configuration.
#property strict
#property version "1.010"
#property description "Read-only broker symbol/history/tick readiness for RiskTrend tester"
// A CopyRates call in a script can return only the currently downloaded portion.
// Retry the same dated request while the history loader builds its timeseries.
// Never submit orders; never continue sampling after a lost demo connection.
bool SafeDemoConnection()
{
   return TerminalInfoInteger(TERMINAL_CONNECTED)!=0 &&
          AccountInfoInteger(ACCOUNT_LOGIN)>0 &&
          AccountInfoInteger(ACCOUNT_TRADE_MODE)==ACCOUNT_TRADE_MODE_DEMO &&
          TerminalInfoInteger(TERMINAL_TRADE_ALLOWED)==0 && !IsStopped();
}
void OnStart()
{
   // Allow time for an explicitly supplied demo login to finish. This script never trades.
   for(int i=0;i<15 && !TerminalInfoInteger(TERMINAL_CONNECTED) && !IsStopped();i++) Sleep(1000);
   bool connected=(bool)TerminalInfoInteger(TERMINAL_CONNECTED);
   bool hasAccount=AccountInfoInteger(ACCOUNT_LOGIN)>0;
   bool demo=hasAccount && AccountInfoInteger(ACCOUNT_TRADE_MODE)==ACCOUNT_TRADE_MODE_DEMO;
   bool tradingAllowed=(bool)TerminalInfoInteger(TERMINAL_TRADE_ALLOWED);
   string symbol=_Symbol;
   bool exact=(symbol=="EURUSD" || symbol=="GBPUSD" || symbol=="XAUUSD" || symbol=="BTCUSD" ||
               symbol=="US500" || symbol=="XTIUSD" || symbol=="USOIL" || symbol=="SP500" || symbol=="USTEC");
   int d1=-1,h4Start=-1,h4End=-1,tickStart=-1,tickEnd=-1;
   int d1Err=0,h4StartErr=0,h4EndErr=0,tickStartErr=0,tickEndErr=0;
   bool selected=false,d1Sync=false,h4Sync=false,historyAttempted=false;
   long d1Cached=-1,h4Cached=-1,d1FirstDate=0,h4FirstDate=0,serverFirstDate=0;
   int historyRounds=0,d1Primed=-1,h4Primed=-1;
   if(exact && !tradingAllowed && (!hasAccount || demo))
   {
      selected=SymbolSelect(symbol,true);
      if(selected)
      {
         // These are metadata/cache observations even if the broker is disconnected.
         d1Sync=(bool)SeriesInfoInteger(symbol,PERIOD_D1,SERIES_SYNCHRONIZED);
         h4Sync=(bool)SeriesInfoInteger(symbol,PERIOD_H4,SERIES_SYNCHRONIZED);
         d1Cached=SeriesInfoInteger(symbol,PERIOD_D1,SERIES_BARS_COUNT);
         h4Cached=SeriesInfoInteger(symbol,PERIOD_H4,SERIES_BARS_COUNT);
      }
      if(selected && connected && demo)
      {
         historyAttempted=true;
         MqlRates rates[];
         MqlTick ticks[];
         // Warm the local timeframe caches; the actual dated sample gates below
         // remain unchanged. An initial partial return is never a pass.
         ulong deadline=GetTickCount64()+180000;
         for(int round=0;round<30 && GetTickCount64()<deadline && SafeDemoConnection();round++)
         {
            historyRounds++;
            if(d1<202 && GetTickCount64()<deadline && SafeDemoConnection())
               d1Primed=CopyRates(symbol,PERIOD_D1,0,1000,rates);
            if((h4Start<=0 || h4End<=0) && GetTickCount64()<deadline && SafeDemoConnection())
               h4Primed=CopyRates(symbol,PERIOD_H4,0,5000,rates);
            if(d1<202 && GetTickCount64()<deadline && SafeDemoConnection())
            {
               ResetLastError();
               d1=CopyRates(symbol,PERIOD_D1,D'2024.01.01 00:00',D'2024.12.31 23:59',rates);d1Err=GetLastError();
            }
            if(h4Start<=0 && GetTickCount64()<deadline && SafeDemoConnection())
            {
               ResetLastError();
               h4Start=CopyRates(symbol,PERIOD_H4,D'2025.01.02 00:00',D'2025.01.09 23:59',rates);h4StartErr=GetLastError();
            }
            if(h4End<=0 && GetTickCount64()<deadline && SafeDemoConnection())
            {
               ResetLastError();
               h4End=CopyRates(symbol,PERIOD_H4,D'2026.12.21 00:00',D'2026.12.29 23:59',rates);h4EndErr=GetLastError();
            }
            if(d1>=202 && h4Start>0 && h4End>0) break;
            if(GetTickCount64()<deadline && SafeDemoConnection()) Sleep(3000);
         }
         // Bounded one-minute samples, NOT proof of coverage over the entire test period.
         if(SafeDemoConnection())
         {
            ResetLastError();
            tickStart=CopyTicksRange(symbol,ticks,COPY_TICKS_ALL,(ulong)D'2025.01.08 12:00'*1000,(ulong)D'2025.01.08 12:01'*1000-1);tickStartErr=GetLastError();
         }
         if(SafeDemoConnection())
         {
            ResetLastError();
            tickEnd=CopyTicksRange(symbol,ticks,COPY_TICKS_ALL,(ulong)D'2026.12.23 12:00'*1000,(ulong)D'2026.12.23 12:01'*1000-1);tickEndErr=GetLastError();
         }
         // Observe cache state after the asynchronous download/rebuild, not before.
         d1Sync=(bool)SeriesInfoInteger(symbol,PERIOD_D1,SERIES_SYNCHRONIZED);
         h4Sync=(bool)SeriesInfoInteger(symbol,PERIOD_H4,SERIES_SYNCHRONIZED);
         d1Cached=SeriesInfoInteger(symbol,PERIOD_D1,SERIES_BARS_COUNT);
         h4Cached=SeriesInfoInteger(symbol,PERIOD_H4,SERIES_BARS_COUNT);
         d1FirstDate=SeriesInfoInteger(symbol,PERIOD_D1,SERIES_FIRSTDATE);
         h4FirstDate=SeriesInfoInteger(symbol,PERIOD_H4,SERIES_FIRSTDATE);
         serverFirstDate=SeriesInfoInteger(symbol,PERIOD_D1,SERIES_SERVER_FIRSTDATE);
      }
   }
   // Recheck safety/connection after every potentially blocking history call.
   connected=(bool)TerminalInfoInteger(TERMINAL_CONNECTED);
   hasAccount=AccountInfoInteger(ACCOUNT_LOGIN)>0;
   demo=hasAccount && AccountInfoInteger(ACCOUNT_TRADE_MODE)==ACCOUNT_TRADE_MODE_DEMO;
   tradingAllowed=(bool)TerminalInfoInteger(TERMINAL_TRADE_ALLOWED);
   int f=FileOpen("RiskTrend\\tester-readiness.json",FILE_WRITE|FILE_TXT|FILE_ANSI);
   if(f==INVALID_HANDLE) { Print("RiskTrend readiness output could not be opened");return; }
   string json=StringFormat("{\"schema\":4,\"chart_symbol\":\"%s\",\"connected\":%d,\"account_present\":%d,\"demo_account\":%d,\"live_trading_allowed\":%d,\"allowed_chart\":%d,\"symbol_selected\":%d,\"d1_cache_synchronized\":%d,\"h4_cache_synchronized\":%d,\"d1_cached_bars\":%I64d,\"h4_cached_bars\":%I64d,\"history_samples_attempted\":%d,\"d1_warmup_bars\":%d,\"d1_error\":%d,\"h4_start_sample_bars\":%d,\"h4_start_error\":%d,\"h4_end_sample_bars\":%d,\"h4_end_error\":%d,\"start_minute_ticks\":%d,\"start_ticks_error\":%d,\"end_minute_ticks\":%d,\"end_ticks_error\":%d,\"history_rounds\":%d,\"d1_prime_bars\":%d,\"h4_prime_bars\":%d,\"d1_first_date\":%I64d,\"h4_first_date\":%I64d,\"server_first_date\":%I64d}",
         exact?symbol:"",(int)connected,(int)hasAccount,(int)demo,(int)tradingAllowed,(int)exact,(int)selected,(int)d1Sync,(int)h4Sync,d1Cached,h4Cached,(int)historyAttempted,d1,d1Err,h4Start,h4StartErr,h4End,h4EndErr,tickStart,tickStartErr,tickEnd,tickEndErr,historyRounds,d1Primed,h4Primed,d1FirstDate,h4FirstDate,serverFirstDate);
   FileWriteString(f,json);FileClose(f);
}
