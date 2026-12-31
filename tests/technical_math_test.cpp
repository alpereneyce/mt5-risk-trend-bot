#include <cmath>
#include <iostream>
#include <stdexcept>
double MathFloor(double x){return std::floor(x);}
#include "../MQL5/Experts/RiskTrend/TechnicalMath.mqh"
int checks=0;
void check(bool ok,const char* label){++checks;if(!ok)throw std::runtime_error(label);}
RTTechnicalSettings settings(){
 RTTechnicalSettings p{};
 p.lookback=32;p.wing=2;p.divAge=16;p.minConfirmations=1;p.toleranceATR=.25;
 p.minDepthATR=1;p.minRSIDifference=3;
 p.golden=p.reclaim=p.levels=p.trendlines=p.doublePattern=p.cup=p.divergence=true;
 return p;
}
RTWindow flat(){
 RTWindow w{};w.count=32;
 for(int i=0;i<w.count;i++)w.bars[i]={101,99,100,60};
 return w;
}
RTTechnicalResult evaluate(const RTWindow& w,const RTTechnicalSettings& p,int context=1,
                   double ma1=100,double ma2=98,double slow1=99,double slow2=99){
 RTTechnicalResult r{};RTTechnicalSignal(w,p,ma1,ma2,slow1,slow2,1,context,52,70,30,48,r);return r;
}
RTWindow mirror(const RTWindow& w){
 auto m=w;for(int i=0;i<m.count;i++)m.bars[i]={200-w.bars[i].low,200-w.bars[i].high,200-w.bars[i].close,100-w.bars[i].rsi};
 return m;
}
int main(){
 auto p=settings();auto w=flat();
 check(RTValidTechnical(p),"valid technical settings");
 auto r=evaluate(w,p);check(r.signal==1&&(r.buyFlags&RT_GOLDEN),"golden cross");
 check(evaluate(w,p,-1).signal==0,"daily bearish veto");
 check(evaluate(w,p,0).signal==0,"neutral context veto");
 check(evaluate(w,p,1,100,100,99,99).signal==0,"no new signal in flat window");
 check(evaluate(mirror(w),p,-1,100,102,101,101).signal==-1,"symmetric death cross");
 w.bars[0].rsi=72;check(evaluate(w,p).signal==0,"RSI ceiling");w.bars[0].rsi=60;
 w.bars[2].high=120;check(!RTPivot(w,2,p.wing,true),"forming trigger candle excluded from pivot confirmation");
 w.bars[2].high=101;w.bars[3].high=120;check(RTPivot(w,3,p.wing,true),"pivot confirmed before trigger");
 w=flat();w.bars[0]={103,99.95,101,60};w.bars[1]={103,100.5,102,60};
 r=evaluate(w,p,1,100,100,99,99);check((r.buyFlags&RT_MA_RECLAIM)&&r.signal==1,"fresh MA wick retest");
 w.bars[1].low=99.95;r=evaluate(w,p,1,100,100,99,99);check(!(r.buyFlags&RT_MA_RECLAIM),"repeated touch is not a fresh retest");
 w.bars[1]={101,98.5,99.5,60};r=evaluate(w,p,1,100,100,99,99);check((r.buyFlags&RT_MA_RECLAIM)!=0,"fresh MA close regain");
 w=flat();w.bars[5].high=102;w.bars[12].high=104;w.bars[0]={104,99,103,60};
 r=evaluate(w,p,1,100,100,99,99);check((r.buyFlags&RT_LEVEL)&&(r.buyFlags&RT_TRENDLINE),"break confirmed level and descending trendline");
 check(r.resistance==102,"most recent confirmed resistance");
 w.bars[0]={104,101.9,103,60};w.bars[1]={104,102.5,103,60};
 check(RTBreakRetest(w,102,.25,true),"fresh horizontal retest");
 w.bars[1].low=102;check(!RTBreakRetest(w,102,.25,true),"duplicate retest blocked");
 w.bars[0].low=101;check(!RTBreakRetest(w,102,.25,true),"deep level violation veto");
 w=flat();w.bars[4].low=97;w.bars[12].low=97.1;w.bars[8].high=102;w.bars[0]={104,99,103,60};
 r=evaluate(w,p,1,100,100,99,99);check((r.buyFlags&RT_DOUBLE)!=0,"double-bottom neckline confirmation");
 auto mirrored=mirror(w);r=evaluate(mirrored,p,-1,100,100,101,101);
 check((r.sellFlags&RT_DOUBLE)!=0&&r.signal==-1,"double top");
 w.bars[0]={102,99,101.9,60};r=evaluate(w,p,1,100,100,99,99);check(!(r.buyFlags&RT_DOUBLE),"unbroken neckline is not a double-bottom entry");
 w=flat();w.bars[4].low=96;w.bars[4].rsi=45;w.bars[12].low=97;w.bars[12].rsi=35;
 p.requireDivergence=true;r=evaluate(w,p);check(r.bullDiv&&r.signal==1,"confirmed bullish RSI divergence");
 r=evaluate(mirror(w),p,-1,100,102,101,101);check(r.bearDiv&&r.signal==-1,"confirmed bearish RSI divergence");
 w.bars[4].rsi=36;r=evaluate(w,p);check(!r.bullDiv&&r.signal==0,"divergence magnitude and mandatory gate");
 p.requireDivergence=false;
 w=flat();for(int i=1;i<=7;i++)w.bars[i]={102,101,101.5,60};
 for(int i=8;i<w.count;i++)w.bars[i]={102,99,100,60};
 w.bars[7].high=103;w.bars[17].high=103.1;w.bars[12].low=95;w.bars[4].low=100;
 w.bars[0]={105,101,104,60};
 r=evaluate(w,p,1,100,100,99,99);check((r.buyFlags&RT_CUP)!=0,"cup shallow confirmed handle and rim break");
 r=evaluate(mirror(w),p,-1,100,100,101,101);check((r.sellFlags&RT_CUP)!=0,"inverted cup approximation");
 p.cup=false;check(!(evaluate(w,p).buyFlags&RT_CUP),"cup module disabled");
 p.cup=true;w.bars[4].low=98;r=evaluate(w,p);check(!(r.buyFlags&RT_CUP),"deep handle veto");
 p.minConfirmations=2;w=flat();check(evaluate(w,p).signal==0,"one family not enough for score 2");
 w.bars[4].low=96;w.bars[4].rsi=45;w.bars[12].low=97;w.bars[12].rsi=35;
 check(evaluate(w,p).signal==1,"MA plus divergence independent family score");
 w=flat();w.bars[5].high=102;w.bars[12].high=104;w.bars[0]={104,99,103,60};
 p.reclaim=false;r=evaluate(w,p,1,100,100,99,99);check(RTFlagCount(r.buyFlags)>=2&&r.signal==0,"correlated level/trendline not double-counted");
 p.minConfirmations=1;w.bars[11].low=0;check(evaluate(w,p).signal==0,"bad historical candle blocks");
 w=flat();w.bars[0].rsi=std::nan("");check(evaluate(w,p).signal==0,"invalid RSI blocks");
 p.lookback=129;check(!RTValidTechnical(p),"bounded window");p.lookback=32;
 p.wing=5;check(!RTValidTechnical(p),"insufficient pivot window");p.wing=2;
 p.divergence=false;p.requireDivergence=true;check(!RTValidTechnical(p),"impossible divergence settings");
 p=settings();p.golden=p.reclaim=p.levels=p.trendlines=p.doublePattern=p.cup=false;
 check(!RTValidTechnical(p),"no trigger enabled");
 std::cout<<"PASS: "<<checks<<" shared technical analysis assertions.\n";
}
