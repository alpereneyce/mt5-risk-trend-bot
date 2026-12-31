#include "../tools/research_replay.hpp"
int checks=0;
void check(bool ok,const char* name){++checks;if(!ok)throw std::runtime_error(name);}
bool near(double a,double b){return std::abs(a-b)<1e-8;}
int main(){
 auto p=makePosition({1,2,97},100,candidates().front());
 check(p.side==1&&p.sl==96&&p.tp==108&&p.risk==4,"ATR floor");
 check(makePosition({1,2,91},100,candidates().front()).side==0,"structure cap");
 check(makePosition({1,2,101},100,candidates().front()).side==0,"invalid anchor");
 check(makePosition({-1,2,105},100,candidates().front()).sl==105,"short structure");
 check(priceExit(p,{0,100,109,95,101}).reason==1,"same-bar stop priority");
 check(priceExit(p,{0,94,101,92,100}).price==94,"gap stop at open");
 check(priceExit(p,{0,110,111,109,110}).price==108,"gap target at target");
 auto q=makePosition({-1,2,103},100,candidates().front());
 check(priceExit(q,{0,100,105,91,100}).reason==1,"short same bar stop");
 check(priceExit(q,{0,106,107,98,100}).price==106,"short gap");
 ResearchMetrics m;
 m.settle(p,{108,2},.0005);
 check(near(m.sumR,2-(208*.0005)/4)&&m.wins==1&&m.targets==1,"cost at both ends");
 m.settle(p,{94,1},.0005);
 check(m.losses==1&&m.stops==1&&m.drawdownR>1.5,"gap loss and realized drawdown");
 m.settle(p,{100,3},.0005);
 check(m.endExits==1&&m.closed==3&&m.losses==2,"boundary liquidation charged cost");
 Series daily;
 for(int i=0;i<201;i++){double x=100+i;daily.push_back({86400LL*(i+1),x,x+1,x-1,x});}
 const long long close=daily[199].time+86400;
 check(closedRegime(daily,close-1)==0,"insufficient prior daily close");
 check(closedRegime(daily,close)==1,"exact daily close allowed");
 daily[200].close=1;
 check(closedRegime(daily,close)==1,"future day cannot alter regime");
 check(closedRegime(daily,close+4*86400)==0,"stale context veto");
 // Verify deterministic calculation when future bars change, even though
 // indicators are calculated over the complete dataset.
 Series bars;
 for(int i=0;i<250;i++){double x=100+i*.2;bars.push_back({14400LL*(i+1),x,x+1,x-1,x});}
 Indicators before(bars);
 auto sig=researchSignal(bars,daily,before,220,14400,candidates().back());
 for(size_t i=221;i<bars.size();i++){bars[i].close=bars[i].open=10;bars[i].low=9;bars[i].high=11;}
 Indicators after(bars);
 auto other=researchSignal(bars,daily,after,220,14400,candidates().back());
 check(sig.side==other.side&&near(sig.atr,other.atr),"future price invariance");
 check(candidates().size()==12,"predeclared candidate count");
 for(const auto& c:candidates()){auto x=cfg(c.score,c.cup);x.headShoulders=c.shapes;x.triangles=c.shapes;x.requireDivergence=c.requireDiv;check(RTValidTechnical(x),"candidate validates");}
 std::cout<<"PASS: "<<checks<<" historical replay model assertions. Not a broker test.\n";
}
