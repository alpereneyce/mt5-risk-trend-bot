#ifndef RISK_TREND_MATH_MQH
#define RISK_TREND_MATH_MQH
// Pure functions, also exercised by the portable C++ test harness.
double RTMin(const double a,const double b) { return a<b?a:b; }
double RTMax(const double a,const double b) { return a>b?a:b; }

double RTLossBudget(const double equity,const double riskPct,
                    const double portfolioPct,const double existingRisk,
                    const double dayBaseline,const double dayPct,
                    const double peakBaseline,const double drawdownPct)
{
   if(equity<=0 || dayBaseline<=0 || peakBaseline<=0 || existingRisk<0) return 0;
   double amount=equity*riskPct/100.0;
   amount=RTMin(amount,equity*portfolioPct/100.0-existingRisk);
   amount=RTMin(amount,equity-dayBaseline*(1.0-dayPct/100.0)-existingRisk);
   amount=RTMin(amount,equity-peakBaseline*(1.0-drawdownPct/100.0)-existingRisk);
   return RTMax(0.0,amount);
}

double RTVolumeFloor(const double raw,const double minLot,
                     const double maxLot,const double step)
{
   if(minLot<=0 || maxLot<minLot || step<=0 || raw<minLot) return 0;
   double limit=RTMin(raw,maxLot);
   double result=minLot+MathFloor((limit-minLot)/step+1e-9)*step;
   // Never round above the original budget.
   if(result>limit+1e-9) result-=step;
   if(result<minLot-1e-9) return 0;
   return result;
}

bool RTLimitReached(const double equity,const double baseline,const double pct)
{
   return baseline>0 && equity<=baseline*(1.0-pct/100.0)+1e-8;
}

// Select an entry trigger while retaining the long-term trend and RSI filters.
enum RTEntryMode
{
   RT_ENTRY_CROSSOVER=0,  // Fresh fast/slow EMA crossover (v0.2 behaviour)
   RT_ENTRY_PULLBACK=1,   // Price reclaims the fast EMA in an established trend
   RT_ENTRY_BOTH=2        // Either entry trigger
};

bool RTValidSignalSettings(const RTEntryMode mode,const double buyMin,const double buyMax,
                           const double sellMin,const double sellMax)
{
   return (mode==RT_ENTRY_CROSSOVER || mode==RT_ENTRY_PULLBACK || mode==RT_ENTRY_BOTH) &&
          buyMin>=0 && buyMin<=buyMax && buyMax<=100 &&
          sellMin>=0 && sellMin<=sellMax && sellMax<=100 && sellMax<buyMin;
}

int RTTrendSignal(const double fast1,const double fast2,
                  const double slow1,const double slow2,
                  const double close1,const double close2,const double trend1,const double rsi1,
                  const RTEntryMode mode,const double buyMin,const double buyMax,
                  const double sellMin,const double sellMax)
{
   if(!RTValidSignalSettings(mode,buyMin,buyMax,sellMin,sellMax)) return 0;
   bool cross=(mode!=RT_ENTRY_PULLBACK);
   bool pullback=(mode!=RT_ENTRY_CROSSOVER);
   bool buyCross=cross && fast2<=slow2 && fast1>slow1;
   bool sellCross=cross && fast2>=slow2 && fast1<slow1;
   bool buyReclaim=pullback && fast2>slow2 && fast1>slow1 && close2<=fast2 && close1>fast1;
   bool sellReclaim=pullback && fast2<slow2 && fast1<slow1 && close2>=fast2 && close1<fast1;
   if((buyCross || buyReclaim) && close1>trend1 && rsi1>=buyMin && rsi1<=buyMax) return 1;
   if((sellCross || sellReclaim) && close1<trend1 && rsi1>=sellMin && rsi1<=sellMax) return -1;
   return 0;
}
#endif
