#include "../tools/h4_replay.hpp"
#include <cassert>
int main(){
 Series raw;
 for(int i=0;i<7;i++)raw.push_back({10000+3600*i,100.+i,102.+i,99.+i,101.+i});
 for(int i=0;i<5;i++)raw.push_back({50000+3600*i,200.+i,202.+i,199.+i,201.+i});
 auto groups=buildH4(raw);
 assert(groups.size()==2&&groups[0].last==3&&groups[1].last==10);
 assert(groups[0].bar.time==10000&&groups[0].bar.open==100&&groups[0].bar.high==105&&groups[0].bar.low==99&&groups[0].bar.close==104);
 assert(groups[1].bar.time==50000&&groups[1].bar.close==204);
 // Future bars cannot retroactively change completed group.
 raw[11].high=999;assert(buildH4(raw)[1].bar.high==205);
 Series trending,flat;
 for(int i=0;i<21;i++){trending.push_back({i,100.+i,101.+i,99.+i,100.+i});flat.push_back({i,100.,101.,99.,100.});}
 assert(efficiency20(trending,20)==1&&efficiency20(flat,20)==0);
 ResearchPosition p{1,100,98,104,2};
 assert(costFits(p,.001,.20)&&!costFits(p,.003,.20));
 assert(priceExit(p,{1,96,105,95,100}).price==96);
 assert(h4Candidates().size()==8);
 std::cout<<"PASS: H4 gap grouping, no future inputs, cost gate, efficiency and gap exits.\n";
}
