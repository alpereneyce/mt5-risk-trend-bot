#ifndef RISK_TREND_TECHNICAL_MQH
#define RISK_TREND_TECHNICAL_MQH
#include "RiskMath.mqh"

// Original, deterministic approximations of common technical-analysis concepts.
// Index 0 = most recently CLOSED candle; no forming candle in the window.
#define RT_WINDOW_MAX 128
enum RTStrategy { RT_STRATEGY_EMA=0, RT_STRATEGY_TECHNICAL=1 };
enum RTSetupFlag
{
   RT_GOLDEN=1, RT_MA_RECLAIM=2, RT_LEVEL=4, RT_TRENDLINE=8,
   RT_DOUBLE=16, RT_CUP=32
};
struct RTBar { double high,low,close,rsi; };
struct RTWindow { RTBar bars[RT_WINDOW_MAX]; int count; };
struct RTTechnicalSettings
{
   int lookback,wing,divAge,minConfirmations;
   double toleranceATR,minDepthATR,minRSIDifference;
   bool golden,reclaim,levels,trendlines,doublePattern,cup,divergence,requireDivergence;
};
struct RTTechnicalResult
{
   int buyFlags,sellFlags,signal;
   bool bullDiv,bearDiv;
   double support,resistance;
};

bool RTValidTechnical(const RTTechnicalSettings &p)
{
   return p.lookback>=24 && p.lookback<=RT_WINDOW_MAX && p.wing>=1 && p.wing<=5 &&
          p.lookback>=6*p.wing+8 && p.divAge>=p.wing+1 && p.divAge<p.lookback-p.wing &&
          p.minConfirmations>=1 && p.minConfirmations<=3 &&
          p.toleranceATR>0 && p.toleranceATR<=2 && p.minDepthATR>0 && p.minDepthATR<=10 &&
          p.minRSIDifference>0 && p.minRSIDifference<=30 &&
          (p.golden||p.reclaim||p.levels||p.trendlines||p.doublePattern||p.cup) &&
          (!p.requireDivergence||p.divergence) &&
          p.minConfirmations<=(int)(p.golden||p.reclaim)+
            (int)(p.levels||p.trendlines||p.doublePattern||p.cup)+(int)p.divergence;
}
bool RTPivot(const RTWindow &w,const int index,const int wing,const bool high)
{
   // Exclude candle 0 even from confirmation neighbors: anchors already existed
   // at the preceding close. Strict extrema avoid plateau/tie ambiguities.
   if(index<wing+1 || index+wing>=w.count) return false;
   double value=high?w.bars[index].high:w.bars[index].low;
   for(int k=1;k<=wing;k++)
   {
      if(high && (value<=w.bars[index-k].high || value<=w.bars[index+k].high)) return false;
      if(!high && (value>=w.bars[index-k].low || value>=w.bars[index+k].low)) return false;
   }
   return true;
}
void RTPivots(const RTWindow &w,const int wing,const bool high,int &near,int &far)
{
   near=-1; far=-1;
   for(int i=wing+1;i<w.count-wing;i++)
   {
      if(!RTPivot(w,i,wing,high)) continue;
      if(near<0) near=i;
      else if(i-near>=2*wing+1) { far=i; return; }
   }
}
double RTExtreme(const RTWindow &w,const int from,const int to,const bool high)
{
   double v=high?w.bars[from].high:w.bars[from].low;
   for(int i=from+1;i<=to;i++)
      v=high?RTMax(v,w.bars[i].high):RTMin(v,w.bars[i].low);
   return v;
}
bool RTBreakRetest(const RTWindow &w,const double level,const double tol,const bool buy)
{
   double c=w.bars[0].close, prev=w.bars[1].close;
   if(buy)
      return (prev<=level+tol && c>level+tol) ||
             (prev>level+tol && w.bars[1].low>level+tol && w.bars[0].low>=level-tol &&
              w.bars[0].low<=level+tol && c>level+tol);
   return (prev>=level-tol && c<level-tol) ||
          (prev<level-tol && w.bars[1].high<level-tol && w.bars[0].high<=level+tol &&
           w.bars[0].high>=level-tol && c<level-tol);
}
int RTFlagCount(const int flags)
{
   int count=0;
   for(int k=0;k<6;k++) if((flags & (1<<k))!=0) count++;
   return count;
}
int RTRegime(const double close,const double fast,const double slow)
{
   if(fast>slow && close>slow) return 1;
   if(fast<slow && close<slow) return -1;
   return 0;
}
void RTTechnicalSignal(const RTWindow &w,const RTTechnicalSettings &p,
                       const double ma1,const double ma2,const double slow1,const double slow2,
                       const double atr,const int context,
                       const double buyMin,const double buyMax,const double sellMin,const double sellMax,
                       RTTechnicalResult &out)
{
   out.buyFlags=0; out.sellFlags=0; out.signal=0;
   out.bullDiv=false; out.bearDiv=false; out.support=0; out.resistance=0;
   if(!RTValidTechnical(p) || w.count!=p.lookback || !(atr>0) || !(ma1>0) ||
      !(ma2>0) || !(slow1>0) || !(slow2>0) ||
      !RTValidSignalSettings(RT_ENTRY_BOTH,buyMin,buyMax,sellMin,sellMax)) return;
   for(int i=0;i<w.count;i++)
      if(!(w.bars[i].low>0 && w.bars[i].high>=w.bars[i].low &&
           w.bars[i].close>=w.bars[i].low && w.bars[i].close<=w.bars[i].high &&
           w.bars[i].rsi>=0 && w.bars[i].rsi<=100)) return;
   double tol=p.toleranceATR*atr, depth=p.minDepthATR*atr, c=w.bars[0].close, prev=w.bars[1].close;
   int h1,h2,l1,l2;
   RTPivots(w,p.wing,true,h1,h2);
   RTPivots(w,p.wing,false,l1,l2);
   if(h1>=0) out.resistance=w.bars[h1].high;
   if(l1>=0) out.support=w.bars[l1].low;
   if(p.golden)
   {
      if(ma2<=slow2 && ma1>slow1) out.buyFlags|=RT_GOLDEN;
      if(ma2>=slow2 && ma1<slow1) out.sellFlags|=RT_GOLDEN;
   }
   if(p.reclaim)
   {
      if(ma1>slow1 && ma2>slow2 && prev>ma2-tol && w.bars[0].low<=ma1+tol &&
         w.bars[0].low>=ma1-tol && c>ma1+tol && w.bars[1].low>ma2+tol) out.buyFlags|=RT_MA_RECLAIM;
      if(ma1<slow1 && ma2<slow2 && prev<ma2+tol && w.bars[0].high>=ma1-tol &&
         w.bars[0].high<=ma1+tol && c<ma1-tol && w.bars[1].high<ma2-tol) out.sellFlags|=RT_MA_RECLAIM;
      // Fresh close across fast MA after retracement (instead of a wick retest).
      if(ma1>slow1 && ma2>slow2 && prev<=ma2 && c>ma1+tol) out.buyFlags|=RT_MA_RECLAIM;
      if(ma1<slow1 && ma2<slow2 && prev>=ma2 && c<ma1-tol) out.sellFlags|=RT_MA_RECLAIM;
   }
   if(p.levels)
   {
      if(h1>=0 && RTBreakRetest(w,out.resistance,tol,true)) out.buyFlags|=RT_LEVEL;
      if(l1>=0 && RTBreakRetest(w,out.support,tol,false)) out.sellFlags|=RT_LEVEL;
   }
   if(p.trendlines && h2>=0 && w.bars[h1].high<w.bars[h2].high)
   {
      double slope=(w.bars[h1].high-w.bars[h2].high)/(h2-h1);
      if(prev<=w.bars[h1].high+slope*(h1-1)+tol && c>w.bars[h1].high+slope*h1+tol)
         out.buyFlags|=RT_TRENDLINE;
   }
   if(p.trendlines && l2>=0 && w.bars[l1].low>w.bars[l2].low)
   {
      double slope=(w.bars[l1].low-w.bars[l2].low)/(l2-l1);
      if(prev>=w.bars[l1].low+slope*(l1-1)-tol && c<w.bars[l1].low+slope*l1-tol)
         out.sellFlags|=RT_TRENDLINE;
   }
   if(l2>=0)
   {
      double newer=w.bars[l1].low, older=w.bars[l2].low;
      if(p.divergence && l1<=p.divAge && newer<older &&
         w.bars[l1].rsi>=w.bars[l2].rsi+p.minRSIDifference) out.bullDiv=true;
      if(p.doublePattern && newer>=older-tol && newer<=older+tol)
      {
         double neck=RTExtreme(w,l1+1,l2-1,true);
         if(neck-RTMax(newer,older)>=depth && RTBreakRetest(w,neck,tol,true)) out.buyFlags|=RT_DOUBLE;
      }
   }
   if(h2>=0)
   {
      double newer=w.bars[h1].high, older=w.bars[h2].high;
      if(p.divergence && h1<=p.divAge && newer>older &&
         w.bars[h1].rsi<=w.bars[h2].rsi-p.minRSIDifference) out.bearDiv=true;
      if(p.doublePattern && newer>=older-tol && newer<=older+tol)
      {
         double neck=RTExtreme(w,h1+1,h2-1,false);
         if(RTMin(newer,older)-neck>=depth && RTBreakRetest(w,neck,tol,false)) out.sellFlags|=RT_DOUBLE;
      }
      // Cup-and-handle proxy: comparable rims, deep middle, confirmed shallow
      // handle above the middle of cup, then a fresh neckline break/retest.
      if(p.cup && l1>=0 && l1<h1 && h2-h1>=6 && newer>=older-tol && newer<=older+tol)
      {
         double bottom=RTExtreme(w,h1+1,h2-1,false), rim=RTMax(newer,older);
         double handle=w.bars[l1].low;
         if(RTMin(newer,older)-bottom>=depth && handle>bottom+(rim-bottom)*0.5 &&
            handle<RTMin(newer,older)-tol && RTBreakRetest(w,rim,tol,true)) out.buyFlags|=RT_CUP;
      }
   }
   // Inverted cup is our symmetric experimental adaptation, not a source claim.
   if(p.cup && l2>=0 && h1>=0 && h1<l1 && l2-l1>=6)
   {
      double newer=w.bars[l1].low, older=w.bars[l2].low;
      if(newer>=older-tol && newer<=older+tol)
      {
         double top=RTExtreme(w,l1+1,l2-1,true), rim=RTMin(newer,older);
         double handle=w.bars[h1].high;
         if(top-RTMax(newer,older)>=depth && handle<rim+(top-rim)*0.5 &&
            handle>RTMax(newer,older)+tol && RTBreakRetest(w,rim,tol,false)) out.sellFlags|=RT_CUP;
      }
   }
   double r=w.bars[0].rsi;
   // Nested patterns and the same level break are correlated, not independent evidence.
   // Score at most one structural family point, one crossover, one reclaim, one divergence.
   int buyScore=((out.buyFlags&RT_GOLDEN)!=0)+((out.buyFlags&RT_MA_RECLAIM)!=0)+
     ((out.buyFlags&(RT_LEVEL|RT_TRENDLINE|RT_DOUBLE|RT_CUP))!=0)+(out.bullDiv?1:0);
   int sellScore=((out.sellFlags&RT_GOLDEN)!=0)+((out.sellFlags&RT_MA_RECLAIM)!=0)+
     ((out.sellFlags&(RT_LEVEL|RT_TRENDLINE|RT_DOUBLE|RT_CUP))!=0)+(out.bearDiv?1:0);
   if(context>0 && out.buyFlags!=0 && c>slow1 && r>=buyMin && r<=buyMax &&
      buyScore>=p.minConfirmations && (!p.requireDivergence||out.bullDiv)) out.signal=1;
   else if(context<0 && out.sellFlags!=0 && c<slow1 && r>=sellMin && r<=sellMax &&
      sellScore>=p.minConfirmations && (!p.requireDivergence||out.bearDiv)) out.signal=-1;
}
#endif
