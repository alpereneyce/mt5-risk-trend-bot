#pragma once
#include "replay_data.hpp"
#include "../MQL5/Experts/RiskTrend/CandleMath.mqh"

// Prespecified research alternatives. No account positions, no broker orders.
struct Candidate {
 const char* name;
 int score=1;
 bool shapes=false,cup=false,requireDiv=false;
 RTCandleMode candles=RT_CANDLE_OFF;
 double stopATR=2,rr=2;
 bool ema=false;
};
inline const std::vector<Candidate>& candidates(){
 static const std::vector<Candidate> list={
  {"baseline"}, {"score2",2}, {"new_shapes",1,true}, {"cup",1,false,true},
  {"divergence",1,false,false,true}, {"no_doji",1,false,false,false,RT_CANDLE_NO_DOJI},
  {"directional",1,false,false,false,RT_CANDLE_DIRECTIONAL},
  {"three_methods",1,false,false,false,RT_CANDLE_THREE_METHODS},
  {"stop_1_5",1,false,false,false,RT_CANDLE_OFF,1.5,2},
  {"stop_2_5",1,false,false,false,RT_CANDLE_OFF,2.5,2},
  {"reward_1_5",1,false,false,false,RT_CANDLE_OFF,2,1.5},
  {"ema_reference",1,false,false,false,RT_CANDLE_OFF,2,2,true}
 };
 return list;
}
struct ResearchSignal {int side=0;double atr=0,anchor=0;};
inline int closedRegime(const Series& daily,long long closedAt){
 auto it=std::upper_bound(daily.begin(),daily.end(),closedAt-86400,
       [](long long t,const Candle& b){return t<b.time;});
 if(it-daily.begin()<200)return 0;
 size_t d=size_t(it-daily.begin()-1);
 if(closedAt-(daily[d].time+86400)>2*86400)return 0;
 return RTRegime(daily[d].close,sma(daily,d,50),sma(daily,d,200));
}
inline ResearchSignal researchSignal(const Series& bars,const Series& daily,const Indicators& indicators,
                                      size_t i,long long step,const Candidate& c){
 ResearchSignal result;
 if(i<202)return result;
 result.atr=indicators.atr[i];
 if(!(result.atr>0))return result;
 if(c.ema){
  result.side=RTTrendSignal(indicators.ema20[i],indicators.ema20[i-1],
      indicators.ema50[i],indicators.ema50[i-1],bars[i].close,bars[i-1].close,
      indicators.ema200[i],indicators.rsi[i],RT_ENTRY_BOTH,52,70,30,48);
  return result;
 }
 const int regime=closedRegime(daily,bars[i].time+step);
 if(!regime)return result;
 RTWindow w{};w.count=80;
 for(int k=0;k<w.count;k++){
  size_t j=i-size_t(k);w.bars[k]={bars[j].high,bars[j].low,bars[j].close,indicators.rsi[j]};
 }
 auto p=cfg(c.score,c.cup);
 p.headShoulders=c.shapes;p.triangles=c.shapes;p.requireDivergence=c.requireDiv;
 RTTechnicalResult out{};
 RTTechnicalSignal(w,p,sma(bars,i,50),sma(bars,i-1,50),sma(bars,i,200),sma(bars,i-1,200),
                   result.atr,regime,52,70,30,48,out);
 if(!out.signal)return result;
 RTFiveCandles candles{};
 for(int k=0;k<5;k++){
  auto b=bars[i-size_t(k)];candles.b[k]={b.open,b.high,b.low,b.close};
 }
 if(!RTCandlePass(candles,c.candles,out.signal))return result;
 result.side=out.signal;
 double pivot=out.signal>0?out.support:out.resistance;
 if(pivot>0)result.anchor=pivot-out.signal*.25*result.atr;
 return result;
}
struct ResearchPosition{int side=0;double entry=0,sl=0,tp=0,risk=0;};
struct Exit{double price=0;int reason=0;}; // 1 stop, 2 target, 3 end
inline Exit priceExit(const ResearchPosition& p,const Candle& b){
 if(p.side>0){
  if(b.open<=p.sl)return {b.open,1};
  if(b.low<=p.sl)return {p.sl,1};
  if(b.high>=p.tp)return {p.tp,2};
 }else if(p.side<0){
  if(b.open>=p.sl)return {b.open,1};
  if(b.high>=p.sl)return {p.sl,1};
  if(b.low<=p.tp)return {p.tp,2};
 }
 return {};
}
struct ResearchMetrics{
 int buys=0,sells=0,eligible=0,blocked=0,stopRejected=0,closed=0,wins=0,losses=0,
     stops=0,targets=0,endExits=0;
 double sumR=0,positiveR=0,negativeR=0,peakR=0,drawdownR=0;
 void settle(const ResearchPosition& p,Exit e,double cost){
  double r=(p.side*(e.price-p.entry)-cost*(e.price+p.entry))/p.risk;
  if(!std::isfinite(r))throw std::runtime_error("nonfinite result");
  sumR+=r;closed++;
  if(r>0){wins++;positiveR+=r;}else{losses++;negativeR-=r;}
  if(e.reason==1)stops++;else if(e.reason==2)targets++;else endExits++;
  peakR=std::max(peakR,sumR);drawdownR=std::max(drawdownR,peakR-sumR);
 }
};
inline ResearchPosition makePosition(const ResearchSignal& signal,double entry,const Candidate& c){
 double dist=c.stopATR*signal.atr;
 if(!signal.side||!(dist>0&&entry>0))return {};
 if(!c.ema){
  if(!(signal.anchor>0)||(signal.side>0?signal.anchor>=entry:signal.anchor<=entry))return {};
  dist=std::max(dist,std::abs(entry-signal.anchor));
  if(dist>4*signal.atr)return {};
 }
 if(!(entry-signal.side*dist>0&&entry+signal.side*c.rr*dist>0))return {};
 return {signal.side,entry,entry-signal.side*dist,entry+signal.side*c.rr*dist,dist};
}
inline ResearchMetrics replayResearch(const Series& bars,const Series& daily,const Indicators& indicators,
                                       size_t first,size_t end,long long step,const Candidate& c,double cost){
 if(first<202||end>bars.size()||end<=first+1||!std::isfinite(cost)||cost<0||cost>=.05)
  throw std::runtime_error("invalid replay window/cost");
 ResearchMetrics m;ResearchPosition p;
 for(size_t i=first;i<end;i++){
  if(p.side){
   Exit e=priceExit(p,bars[i]);
   if(e.reason){m.settle(p,e,cost);p={};}
  }
  // Explicit boundary liquidation avoids discarding open losses/wins.
  if(i+1==end){
   if(p.side)m.settle(p,{bars[i].close,3},cost);
   break;
  }
  auto signal=researchSignal(bars,daily,indicators,i,step,c);
  if(!signal.side)continue;
  if(signal.side>0)m.buys++;else m.sells++;
  auto next=makePosition(signal,bars[i+1].open,c);
  if(!next.side){m.stopRejected++;continue;}
  m.eligible++;
  if(p.side){m.blocked++;continue;}
  p=next;
 }
 return m;
}
