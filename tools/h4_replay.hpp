#pragma once
#include "session_replay.hpp"

// H4 formed only from four consecutive, observed H1 candles; reset after a gap.
// Record the last H1 index so signal availability and execution are distinct.
struct H4Group {Candle bar;size_t last;};
inline std::vector<H4Group> buildH4(const Series& hourly){
 std::vector<H4Group> groups;
 for(size_t i=0;i<hourly.size();){
  size_t n=1;
  while(n<4&&i+n<hourly.size()&&hourly[i+n].time-hourly[i+n-1].time==3600)n++;
  if(n==4){
   Candle b=hourly[i];
   for(size_t j=i+1;j<i+4;j++){
    b.high=std::max(b.high,hourly[j].high);b.low=std::min(b.low,hourly[j].low);
    b.close=hourly[j].close;
   }
   groups.push_back({b,i+3});
  }
  i+=n;
 }
 return groups;
}
struct H4Candidate {
 const char* name;
 SessionCandidate signal;
 bool context=false;
 double efficiency=0,costCap=0;
};
inline const std::vector<H4Candidate>& h4Candidates(){
 static const std::vector<H4Candidate> list={
  {"technical",sessionCandidates()[0]},
  {"technical_costgate",sessionCandidates()[0],false,0,.20},
  {"ema_d1",sessionCandidates()[4],true},
  {"donchian20",sessionCandidates()[5]},
  {"donchian55",sessionCandidates()[6]},
  {"donchian55_eff",sessionCandidates()[6],false,.30,.20},
  {"donchian55_wide",sessionCandidates()[7]},
  {"donchian55_wide_eff",sessionCandidates()[7],false,.30,.20}
 }; return list;
}
inline double efficiency20(const Series& bars,size_t i){
 if(i<20)return 0;
 double total=0;
 for(size_t j=i-19;j<=i;j++)total+=std::abs(bars[j].close-bars[j-1].close);
 return total>0?std::abs(bars[i].close-bars[i-20].close)/total:0;
}
inline bool costFits(const ResearchPosition& p,double sideCost,double cap){
 return cap<=0 || (p.risk>0&&2*sideCost*p.entry/p.risk<=cap);
}
struct H4Result {
 ResearchMetrics m;
 int gapBlocked=0,contextBlocked=0,efficiencyBlocked=0,costBlocked=0,evaluated=0;
};
inline H4Result replayH4(const Series& raw,const std::vector<H4Group>& groups,const Series& daily,
                         long long start,long long end,const H4Candidate& c,double cost){
 if(start>=end||groups.size()<203||!std::isfinite(cost)||cost<0||cost>=.05)
  throw std::runtime_error("invalid H4 replay");
 Series bars;
 for(const auto& g:groups)bars.push_back(g.bar);
 Indicators ind(bars);
 auto index=[&](long long t){return size_t(std::lower_bound(raw.begin(),raw.end(),t,
    [](const Candle& b,long long x){return b.time<x;})-raw.begin());};
 size_t begin=index(start),finish=index(end-3599);
 if(finish<=begin+1||raw.back().time<end-7*86400)throw std::runtime_error("missing period data");
 H4Result r;ResearchPosition p;size_t gi=0;
 for(size_t i=begin;i<finish;i++){
  if(p.side){auto e=priceExit(p,raw[i]);if(e.reason){r.m.settle(p,e,cost);p={};}}
  if(i+1==finish){if(p.side)r.m.settle(p,{raw[i].close,3},cost);break;}
  while(gi<groups.size()&&groups[gi].last<i)gi++;
  if(gi>=groups.size()||groups[gi].last!=i||gi<202)continue;
  // Never trade a signal whose aggregate started before the chosen trading window.
  if(bars[gi].time<start)continue;
  r.evaluated++;
  auto signal=sessionSignal(bars,daily,ind,gi,c.signal,14400);
  if(!signal.side)continue;
  if(signal.side>0)r.m.buys++;else r.m.sells++;
  if(c.context&&signal.side!=sessionRegime(daily,raw[i].time+3600)){r.contextBlocked++;continue;}
  if(c.efficiency>0&&efficiency20(bars,gi)<c.efficiency){r.efficiencyBlocked++;continue;}
  if(raw[i+1].time-raw[i].time!=3600){r.gapBlocked++;continue;}
  auto next=makePosition(signal,raw[i+1].open,c.signal.base);
  if(!next.side){r.m.stopRejected++;continue;}
  if(!costFits(next,cost,c.costCap)){r.costBlocked++;continue;}
  r.m.eligible++;
  if(p.side){r.m.blocked++;continue;}
  p=next;
 }
 return r;
}
