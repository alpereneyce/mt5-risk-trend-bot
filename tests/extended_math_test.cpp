#include <cmath>
#include <iostream>
#include <stdexcept>
double MathFloor(double x){return std::floor(x);}
#include "../MQL5/Experts/RiskTrend/TechnicalMath.mqh"
#include "../MQL5/Experts/RiskTrend/CandleMath.mqh"
int checks=0;
void check(bool ok,const char* label){++checks;if(!ok)throw std::runtime_error(label);}
RTTechnicalSettings cfg(){
 RTTechnicalSettings p{};p.lookback=40;p.wing=2;p.divAge=16;p.minConfirmations=1;
 p.toleranceATR=.25;p.minDepthATR=1;p.minRSIDifference=3;p.headShoulders=true;p.triangles=true;return p;
}
RTWindow flat(){
 RTWindow w{};w.count=40;
 for(int i=0;i<w.count;i++)w.bars[i]={101,99,100,60};
 return w;
}
RTWindow mirror(const RTWindow& w){
 auto m=w;for(int i=0;i<m.count;i++)m.bars[i]={200-w.bars[i].low,200-w.bars[i].high,200-w.bars[i].close,100-w.bars[i].rsi};return m;
}
RTTechnicalResult eval(const RTWindow& w,const RTTechnicalSettings& p,int side){
 RTTechnicalResult r{};
 RTTechnicalSignal(w,p,100,100,side>0?99:101,side>0?99:101,1,side,52,70,30,48,r);return r;
}
int main(){
 auto p=cfg();check(RTValidTechnical(p),"new structural triggers enabled");
 auto w=flat();w.bars[4].high=103;w.bars[12].high=107;w.bars[20].high=103.1;
 w.bars[8].low=97;w.bars[16].low=97.2;w.bars[0]={101,95,96,40};
 auto r=eval(w,p,-1);check((r.sellFlags&RT_HEAD_SHOULDERS)&&r.signal==-1,"confirmed OBO neckline");
 r=eval(mirror(w),p,1);check((r.buyFlags&RT_HEAD_SHOULDERS)&&r.signal==1,"confirmed TOBO neckline");
 check(eval(w,p,1).signal==0,"higher timeframe veto OBO");
 w.bars[0]={101,97.5,98,40};check(!(eval(w,p,-1).sellFlags&RT_HEAD_SHOULDERS),"neckline not broken");
 w.bars[0]={101,95,96,40};w.bars[12].high=103.2;check(!(eval(w,p,-1).sellFlags&RT_HEAD_SHOULDERS),"no distinct head");
 w=flat();w.bars[4].high=103;w.bars[14].high=105;w.bars[7].low=98;w.bars[17].low=96;
 w.bars[0]={105,99,104,60};r=eval(w,p,1);
 check((r.buyFlags&RT_TRIANGLE)&&r.signal==1,"converging triangle breakout");
 r=eval(mirror(w),p,-1);check((r.sellFlags&RT_TRIANGLE)&&r.signal==-1,"triangle bearish breakout");
 w.bars[0]={101,99,100,60};check(!(eval(w,p,1).buyFlags&RT_TRIANGLE),"triangle still inside");
 w.bars[0]={105,99,104,60};w.bars[14].high=102;check(!(eval(w,p,1).buyFlags&RT_TRIANGLE),"nonconverging upper line rejected");
 RTFiveCandles c{};
 for(int i=0;i<5;i++)c.b[i]={100,102,98,100};
 check(RTDoji(c.b[0]),"doji");check(!RTCandlePass(c,RT_CANDLE_NO_DOJI,1),"doji veto");
 check(RTCandlePass(c,RT_CANDLE_OFF,1),"disabled filter");
 c.b[0]={100,103,99,102.5};check(RTCandlePass(c,RT_CANDLE_DIRECTIONAL,1),"strong bullish close");
 check(!RTCandlePass(c,RT_CANDLE_DIRECTIONAL,-1),"directional rejection");
 c.b[0]={100,101.1,97,101};check(RTWickCandle(c.b[0],1),"lower wick confirmation");
 c.b[0]={100,104,99.9,101};check(RTWickCandle(c.b[0],1),"upper wick confirmation");
 c.b[4]={100,106,99,105};c.b[3]={104,105,102,103};c.b[2]={103,104,101,102};c.b[1]={102,103,100,101};c.b[0]={102,109,101,108};
 check(RTThreeMethods(c,1)&&RTCandlePass(c,RT_CANDLE_THREE_METHODS,1),"rising three methods");
 RTFiveCandles mc{};for(int i=0;i<5;i++)mc.b[i]={200-c.b[i].open,200-c.b[i].low,200-c.b[i].high,200-c.b[i].close};
 check(RTThreeMethods(mc,-1)&&RTCandlePass(mc,RT_CANDLE_THREE_METHODS,-1),"falling three methods");
 c.b[2].low=98;check(!RTCandlePass(c,RT_CANDLE_THREE_METHODS,1),"middle exits first range");
 c.b[2].open=0;check(!RTCandlePass(c,RT_CANDLE_DIRECTIONAL,1),"invalid candle veto");
 check(RTMacroPass(RT_MACRO_OFF,1,0),"disabled market context");
 check(RTMacroPass(RT_MACRO_SAME,1,1),"same regime");
 check(RTMacroPass(RT_MACRO_INVERSE,1,-1),"inverse regime");
 check(RTMacroPass(RT_MACRO_INVERSE,-1,1),"inverse short");
 check(!RTMacroPass(RT_MACRO_INVERSE,1,1),"wrong inverse");
 check(!RTMacroPass(RT_MACRO_SAME,1,0),"neutral macro");
 check(!RTMacroPass(static_cast<RTMacroMode>(5),1,1),"invalid mode");
 std::cout<<"PASS: "<<checks<<" extended pattern/candle/macro assertions.\n";
}
