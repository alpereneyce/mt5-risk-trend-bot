#include "session_replay.hpp"
int main(int argc,char** argv){
 try{
  if(argc!=5)throw std::runtime_error("usage: session-replay H1.csv D1.csv start end");
  auto bars=readSession(argv[1]),daily=readSession(argv[2]);
  long long start=std::stoll(argv[3]),end=std::stoll(argv[4]);
  if(start>=end||bars.size()<204||daily.size()<200||bars.back().time<end-7*86400)
   throw std::runtime_error("insufficient data or period");
  auto idx=[&](long long t){return size_t(std::lower_bound(bars.begin(),bars.end(),t,
   [](const Candle& b,long long x){return b.time<x;})-bars.begin());};
  size_t first=std::max(size_t(202),idx(start)),finish=idx(end-3599);
  Indicators ind(bars);
  std::cout<<"candidate,cost_per_side,signals_long,signals_short,gap_blocked,stop_rejected,position_blocked,trades,wins,losses,net_R,gross_win_R,gross_loss_R,max_realized_dd_R\n";
  for(const auto& c:sessionCandidates())for(double cost:{.0005,.0015}){
   auto r=sessionReplay(bars,daily,ind,first,finish,c,cost);auto& m=r.m;
   std::cout<<c.base.name<<','<<std::setprecision(9)<<cost<<','<<m.buys<<','<<m.sells<<','<<r.gapBlocked<<','<<m.stopRejected<<','<<m.blocked<<','<<m.closed<<','<<m.wins<<','<<m.losses<<','<<m.sumR<<','<<m.positiveR<<','<<m.negativeR<<','<<m.drawdownR<<'\n';
  }
 }catch(const std::exception& e){std::cerr<<e.what()<<'\n';return 1;}
}
