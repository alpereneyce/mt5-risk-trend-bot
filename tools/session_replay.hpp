#pragma once
#include "research_replay.hpp"

// Unlike continuous crypto data, session markets have legitimate gaps.
// Preserve real timestamps and never fill missing bars with fabricated OHLC.
inline Series readSession(const std::string& path){
 std::ifstream in(path);
 std::string line;
 if(!std::getline(in,line)||line!="time,open,high,low,close")throw std::runtime_error("invalid session header");
 Series data;
 while(std::getline(in,line)){
  std::replace(line.begin(),line.end(),',',' ');
  std::istringstream row(line);Candle b{};std::string extra;
  if(!(row>>b.time>>b.open>>b.high>>b.low>>b.close)||(row>>extra)||b.time<=0||
     !std::isfinite(b.high)||!std::isfinite(b.low)||!std::isfinite(b.open)||!std::isfinite(b.close)||
     !(b.low>0&&b.low<=b.open&&b.low<=b.close&&b.high>=b.open&&b.high>=b.close)||
     (!data.empty()&&b.time<=data.back().time))throw std::runtime_error("invalid session candle");
  data.push_back(b);
 }
 return data;
}
inline int sessionRegime(const Series& daily,long long closeTime){
 // Conservative publication delay: provider daily label + 48 hours, including futures.
 auto it=std::upper_bound(daily.begin(),daily.end(),closeTime-2*86400,
    [](long long t,const Candle& b){return t<b.time;});
 if(it-daily.begin()<200)return 0;
 size_t j=size_t(it-daily.begin()-1);
 if(closeTime-(daily[j].time+2*86400)>5*86400)return 0;
 return RTRegime(daily[j].close,sma(daily,j,50),sma(daily,j,200));
}
struct SessionCandidate {Candidate base;int channel=0;};
inline const std::vector<SessionCandidate>& sessionCandidates(){
 static const std::vector<SessionCandidate> cs={
  {candidates()[0]}, {candidates()[1]}, {candidates()[2]}, {candidates()[5]}, {candidates()[11]},
  {{"donchian20",1,false,false,false,RT_CANDLE_OFF,2,2,true},20},
  {{"donchian55",1,false,false,false,RT_CANDLE_OFF,2,2,true},55},
  {{"donchian55_wide",1,false,false,false,RT_CANDLE_OFF,3,2,true},55}
 };return cs;
}
inline ResearchSignal sessionSignal(const Series& bars,const Series& daily,const Indicators& ind,
                                    size_t i,const SessionCandidate& c,long long candleSeconds=3600){
 ResearchSignal s{};
 if(i<202)return s;
 s.atr=ind.atr[i];
 if(!(s.atr>0))return s;
 if(c.base.ema&&!c.channel)return researchSignal(bars,daily,ind,i,candleSeconds,c.base);
 const int regime=sessionRegime(daily,bars[i].time+candleSeconds);
 if(!regime)return s;
 if(c.channel){
  double high=bars[i-1].high,low=bars[i-1].low;
  for(size_t j=i-size_t(c.channel);j<i;j++){high=std::max(high,bars[j].high);low=std::min(low,bars[j].low);}
  if(regime>0&&bars[i].close>high)s.side=1;
  if(regime<0&&bars[i].close<low)s.side=-1;
  return s;
 }
 RTWindow w{};w.count=80;
 for(int k=0;k<w.count;k++){size_t j=i-size_t(k);w.bars[k]={bars[j].high,bars[j].low,bars[j].close,ind.rsi[j]};}
 auto p=cfg(c.base.score,c.base.cup);
 p.headShoulders=c.base.shapes;p.triangles=c.base.shapes;p.requireDivergence=c.base.requireDiv;
 RTTechnicalResult out{};
 RTTechnicalSignal(w,p,sma(bars,i,50),sma(bars,i-1,50),sma(bars,i,200),sma(bars,i-1,200),
                   s.atr,regime,52,70,30,48,out);
 if(!out.signal)return s;
 RTFiveCandles candles{};
 for(int k=0;k<5;k++){auto b=bars[i-size_t(k)];candles.b[k]={b.open,b.high,b.low,b.close};}
 if(!RTCandlePass(candles,c.base.candles,out.signal))return s;
 s.side=out.signal;double pivot=s.side>0?out.support:out.resistance;
 if(pivot>0)s.anchor=pivot-s.side*.25*s.atr;
 return s;
}
inline bool sessionEntryGap(long long previous,long long next){return next-previous>=3600&&next-previous<=4*3600;}
struct SessionResult {ResearchMetrics m;int gapBlocked=0;};
inline SessionResult sessionReplay(const Series& bars,const Series& daily,const Indicators& ind,size_t first,
                                  size_t end,const SessionCandidate& c,double cost){
 if(first<202||end>bars.size()||end<=first+1||!std::isfinite(cost)||cost<0||cost>=.05)
  throw std::runtime_error("invalid session period/cost");
 SessionResult r;auto& m=r.m;ResearchPosition pos{};
 for(size_t i=first;i<end;i++){
  if(pos.side){auto e=priceExit(pos,bars[i]);if(e.reason){m.settle(pos,e,cost);pos={};}}
  if(i+1==end){if(pos.side)m.settle(pos,{bars[i].close,3},cost);break;}
  auto s=sessionSignal(bars,daily,ind,i,c);if(!s.side)continue;
  if(s.side>0)m.buys++;else m.sells++;
  if(!sessionEntryGap(bars[i].time,bars[i+1].time)){r.gapBlocked++;continue;}
  auto next=makePosition(s,bars[i+1].open,c.base);
  if(!next.side){m.stopRejected++;continue;}
  m.eligible++;if(pos.side){m.blocked++;continue;}
  pos=next;
 }
 return r;
}
