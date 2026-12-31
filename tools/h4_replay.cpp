#include "h4_replay.hpp"
int main(int argc,char** argv){
 try{
  if(argc!=5)throw std::runtime_error("usage: h4-replay H1.csv D1.csv start end");
  const auto raw=readSession(argv[1]),daily=readSession(argv[2]);
  auto groups=buildH4(raw);long long start=std::stoll(argv[3]),end=std::stoll(argv[4]);
  std::cout<<"candidate,cost_per_side,h4_groups_available,evaluated_h4,signals_long,signals_short,gap_blocked,context_blocked,efficiency_blocked,cost_blocked,stop_rejected,position_blocked,trades,wins,losses,net_R,gross_win_R,gross_loss_R,max_realized_dd_R\n";
  for(const auto& c:h4Candidates())for(double cost:{.0001,.0005,.0015}){
   auto r=replayH4(raw,groups,daily,start,end,c,cost);auto& m=r.m;
   std::cout<<c.name<<','<<std::setprecision(9)<<cost<<','<<groups.size()<<','<<r.evaluated<<','<<m.buys<<','<<m.sells<<','<<r.gapBlocked<<','<<r.contextBlocked<<','<<r.efficiencyBlocked<<','<<r.costBlocked<<','<<m.stopRejected<<','<<m.blocked<<','<<m.closed<<','<<m.wins<<','<<m.losses<<','<<m.sumR<<','<<m.positiveR<<','<<m.negativeR<<','<<m.drawdownR<<'\n';
  }
 }catch(const std::exception& e){std::cerr<<e.what()<<'\n';return 1;}
}
