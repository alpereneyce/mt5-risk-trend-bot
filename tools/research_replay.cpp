#include "research_replay.hpp"
int main(int argc,char** argv){
 try{
  if(argc!=6)throw std::runtime_error("usage: research-replay H4.csv D1.csv seconds start_unix end_exclusive_unix");
  const long long step=std::stoll(argv[3]),start=std::stoll(argv[4]),end=std::stoll(argv[5]);
  if(step!=14400||start>=end||start%86400||end%86400)throw std::runtime_error("use H4 and UTC day boundaries");
  const auto bars=read(argv[1],step),daily=read(argv[2],86400);
  if(bars.empty()||daily.empty()||bars.front().time%86400||daily.front().time%86400||
     bars.back().time+step<end||daily.back().time+86400<end)
   throw std::runtime_error("missing requested range");
  auto index=[&](long long t){return size_t(std::lower_bound(bars.begin(),bars.end(),t,
      [](const Candle& b,long long x){return b.time<x;})-bars.begin());};
  const size_t first=index(start),finish=index(end);
  auto it=std::upper_bound(daily.begin(),daily.end(),start-86400,
      [](long long t,const Candle& b){return t<b.time;});
  if(first<202||finish<=first||bars[first].time!=start||it-daily.begin()<200)
   throw std::runtime_error("insufficient pre-window warmup or missing start");
  Indicators ind(bars);
  std::cout<<"candidate,cost_per_side,signals_long,signals_short,eligible,position_blocked,stop_rejected,trades,wins,losses,stop_exits,target_exits,end_exits,net_R,gross_win_R,gross_loss_R,max_realized_dd_R\n";
  for(const auto& c:candidates())for(double cost:{.0005,.0015}){
   auto m=replayResearch(bars,daily,ind,first,finish,step,c,cost);
   std::cout<<c.name<<','<<std::setprecision(8)<<cost<<','<<m.buys<<','<<m.sells<<','<<m.eligible<<','<<m.blocked<<','<<m.stopRejected<<','<<m.closed<<','<<m.wins<<','<<m.losses<<','<<m.stops<<','<<m.targets<<','<<m.endExits<<','<<m.sumR<<','<<m.positiveR<<','<<m.negativeR<<','<<m.drawdownR<<'\n';
  }
 }catch(const std::exception& e){std::cerr<<e.what()<<'\n';return 1;}
}
