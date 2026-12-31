#ifndef RISK_TREND_MATH_MQH
#define RISK_TREND_MATH_MQH
// Pure functions, also exercised by the portable C++ test harness.
double RTMin(const double a,const double b) { return a<b?a:b; }
double RTMax(const double a,const double b) { return a>b?a:b; }

double RTLossBudget(const double equity,const double riskPct,
                    const double portfolioPct,const double existingRisk,
                    const double dayStart,const double dayPct,
                    const double peak,const double drawdownPct)
{
   if(equity<=0 || dayStart<=0 || peak<=0 || existingRisk<0) return 0;
   double amount=equity*riskPct/100.0;
   amount=RTMin(amount,equity*portfolioPct/100.0-existingRisk);
   amount=RTMin(amount,equity-dayStart*(1.0-dayPct/100.0)-existingRisk);
   amount=RTMin(amount,equity-peak*(1.0-drawdownPct/100.0)-existingRisk);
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

int RTTrendSignal(const double fast1,const double fast2,
                  const double slow1,const double slow2,
                  const double close1,const double trend1,const double rsi1)
{
   if(fast2<=slow2 && fast1>slow1 && close1>trend1 && rsi1>=52 && rsi1<=70) return 1;
   if(fast2>=slow2 && fast1<slow1 && close1<trend1 && rsi1<=48 && rsi1>=30) return -1;
   return 0;
}
#endif
