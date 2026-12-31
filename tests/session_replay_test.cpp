#include "../tools/session_replay.hpp"
#include <cassert>
int main(){
 assert(sessionEntryGap(10000,13600));
 assert(sessionEntryGap(10000,24400));
 assert(!sessionEntryGap(10000,24401));
 assert(!sessionEntryGap(10000,13599));
 Series daily;
 long long t=1640995200;
 for(int i=0;i<210;i++)daily.push_back({t+i*86400,100.+i,101.+i,99.+i,100.+i});
 assert(sessionRegime(daily,daily[199].time+2*86400-1)==0);
 assert(sessionRegime(daily,daily[199].time+2*86400)==1);
 assert(sessionRegime(daily,daily.back().time+7*86400)==1);
 assert(sessionRegime(daily,daily.back().time+7*86400+1)==0);
 ResearchPosition longpos{1,100,98,104,2};
 auto gap=priceExit(longpos,{1,96,105,95,103});
 assert(gap.reason==1&&gap.price==96);
 auto amb=priceExit(longpos,{1,100,105,97,102});
 assert(amb.reason==1&&amb.price==98);
 Series bars;
 for(int i=0;i<205;i++)bars.push_back({t+210*86400+i*3600,100.,101.,99.,100.});
 Indicators ind(bars);
 auto s=sessionSignal(bars,daily,ind,202,sessionCandidates()[5]);
 assert(s.side==0);
 assert(sessionCandidates().size()==8);
 std::cout<<"PASS: 12 session gap, D1 availability, stop, and Donchian checks.\n";
}
