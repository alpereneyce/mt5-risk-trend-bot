// Offline candle replay using the exact shared signal functions.
// Not MT5: no broker, contract lots, dynamic spread, trailing, portfolio locks or margin.
#include <algorithm>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>
double MathFloor(double x){return std::floor(x);}
#include "../MQL5/Experts/RiskTrend/TechnicalMath.mqh"
struct Candle { long long time; double open,high,low,close; };
using Series=std::vector<Candle>;
Series read(const std::string& path,long long step){
 std::ifstream file(path);if(!file)throw std::runtime_error("cannot open "+path);
 std::string line;std::getline(file,line);
 if(line!="time,open,high,low,close")throw std::runtime_error("CSV header must be time,open,high,low,close");
 Series rows;
 while(std::getline(file,line)){
  if(line.empty())continue;
  std::replace(line.begin(),line.end(),',',' ');
  std::istringstream in(line);Candle c{};
  if(!(in>>c.time>>c.open>>c.high>>c.low>>c.close)||c.time<=0||
     !(c.low>0&&c.high>=c.low&&c.open>=c.low&&c.open<=c.high&&c.close>=c.low&&c.close<=c.high)||
     !std::isfinite(c.open)||!std::isfinite(c.high)||!std::isfinite(c.low)||!std::isfinite(c.close))
   throw std::runtime_error("invalid candle");
  if(!rows.empty()&&c.time-rows.back().time!=step)throw std::runtime_error("missing, duplicate, or irregular candle");
  rows.push_back(c);
 }
 return rows;
}
double sma(const Series& s,size_t i,size_t n){
 if(i+1<n)throw std::runtime_error("SMA warmup");
 double sum=0;for(size_t j=i+1-n;j<=i;j++)sum+=s[j].close;return sum/n;
}
struct Indicators{
 std::vector<double> ema20,ema50,ema200,rsi,atr;
 explicit Indicators(const Series& s){
  double a=s[0].close,b=a,c=a,avgGain=0,avgLoss=0,atrValue=0;
  for(size_t i=0;i<s.size();i++){
   if(i){a+=(s[i].close-a)*2./21;b+=(s[i].close-b)*2./51;c+=(s[i].close-c)*2./201;}
   ema20.push_back(a);ema50.push_back(b);ema200.push_back(c);
   double ch=i?s[i].close-s[i-1].close:0;
   double tr=i?std::max({s[i].high-s[i].low,std::abs(s[i].high-s[i-1].close),std::abs(s[i].low-s[i-1].close)}):0;
   if(i<=14){avgGain+=std::max(0.,ch)/14;avgLoss+=std::max(0.,-ch)/14;atrValue+=tr/14;}
   else {avgGain=(avgGain*13+std::max(0.,ch))/14;avgLoss=(avgLoss*13+std::max(0.,-ch))/14;atrValue=(atrValue*13+tr)/14;}
   rsi.push_back(avgLoss==0?(avgGain==0?50:100):100-100/(1+avgGain/avgLoss));atr.push_back(atrValue);
  }
 }
};
RTTechnicalSettings cfg(int score,bool cup){
 RTTechnicalSettings p{};p.lookback=80;p.wing=2;p.divAge=16;p.minConfirmations=score;
 p.toleranceATR=.25;p.minDepthATR=1;p.minRSIDifference=3;
 p.golden=p.reclaim=p.levels=p.trendlines=p.doublePattern=p.divergence=true;p.cup=cup;
 return p;
}
struct Setup {int side=0;double anchor=0,atr=0;};
Setup signal(const Series& s,const Series& higher,const Indicators& ind,size_t i,long long interval,int mode){
 Setup setup;setup.atr=ind.atr[i];
 if(mode==0){
  setup.side=RTTrendSignal(ind.ema20[i],ind.ema20[i-1],ind.ema50[i],ind.ema50[i-1],
   s[i].close,s[i-1].close,ind.ema200[i],ind.rsi[i],RT_ENTRY_BOTH,52,70,30,48);
  return setup;
 }
 const long long closedAt=s[i].time+interval;
 auto it=std::upper_bound(higher.begin(),higher.end(),closedAt-86400,
  [](long long t,const Candle& b){return t<b.time;});
 // The daily bar must have CLOSED before this signal can use it.
 if(it-higher.begin()<200)return setup;
 size_t d=size_t(it-higher.begin()-1);
 if(closedAt-(higher[d].time+86400)>2*86400)return setup;
 int regime=RTRegime(higher[d].close,sma(higher,d,50),sma(higher,d,200));
 RTWindow w{};w.count=80;
 for(int k=0;k<w.count;k++){size_t j=i-k;w.bars[k]={s[j].high,s[j].low,s[j].close,ind.rsi[j]};}
 RTTechnicalResult out{};auto p=cfg(mode==2?2:1,mode==3);
 RTTechnicalSignal(w,p,sma(s,i,50),sma(s,i-1,50),sma(s,i,200),sma(s,i-1,200),
   setup.atr,regime,52,70,30,48,out);
 setup.side=out.signal;
 if(setup.side)setup.anchor=setup.side>0?out.support-.25*setup.atr:out.resistance+.25*setup.atr;
 if(setup.side>0&&out.support<=0)setup.anchor=0;
 if(setup.side<0&&out.resistance<=0)setup.anchor=0;
 return setup;
}
struct Position {int side=0;double entry=0,sl=0,tp=0,risk=0;};
struct Metrics {int buy=0,sell=0,eligible=0,skipped=0,trades=0,wins=0,losses=0,open=0;double netR=0;};
Metrics replay(const Series& s,const Series& higher,const Indicators& ind,size_t first,size_t end,long long interval,int mode){
 Metrics m;Position pos;
 // Signal candle i closes, hypothetical entry at i+1 open. No lookahead for signals.
 // If SL and TP both touched in a candle, SL first. Gap-through stop uses open.
 constexpr double feePerSide=.0005; // Hypothetical, not a verified venue spread or fee.
 for(size_t i=first;i<end;i++){
  if(pos.side){
   auto b=s[i];double exit=0;
   if(pos.side>0){
    if(b.open<=pos.sl)exit=b.open;else if(b.low<=pos.sl)exit=pos.sl;else if(b.high>=pos.tp)exit=pos.tp;
   }else{
    if(b.open>=pos.sl)exit=b.open;else if(b.high>=pos.sl)exit=pos.sl;else if(b.low<=pos.tp)exit=pos.tp;
   }
   if(exit>0){
    double net=(pos.side*(exit-pos.entry)-feePerSide*(exit+pos.entry))/pos.risk;
    m.netR+=net;m.trades++;if(net>0)m.wins++;else m.losses++;pos={};
   }
  }
  if(i+1>=end)continue;
  auto x=signal(s,higher,ind,i,interval,mode);
  if(!x.side)continue;
  if(x.side>0)m.buy++;else m.sell++;
  double entry=s[i+1].open,dist=2*x.atr;
  if(mode){
   if(x.anchor<=0||(x.side>0?x.anchor>=entry:x.anchor<=entry)){m.skipped++;continue;}
   dist=std::max(dist,std::abs(entry-x.anchor));
   if(dist>4*x.atr){m.skipped++;continue;}
  }
  if(!(dist>0&&entry-x.side*dist>0&&entry+x.side*2*dist>0)){m.skipped++;continue;}
  m.eligible++;
  if(!pos.side)pos={x.side,entry,entry-x.side*dist,entry+x.side*2*dist,dist};
 }
 m.open=pos.side!=0;return m;
}
int main(int argc,char** argv){
 try{
  if(argc!=4)throw std::runtime_error("usage: market-replay ENTRY.csv DAILY.csv seconds");
  long long interval=std::stoll(argv[3]);if(interval<=0||interval>=86400)throw std::runtime_error("entry timeframe must be below daily");
  const auto s=read(argv[1],interval),d=read(argv[2],86400);
  if(s.size()<300||d.size()<200)throw std::runtime_error("insufficient warmup/history");
  Indicators ind(s);size_t first=202,split=first+(s.size()-first)*6/10;
  const char* labels[]={"EMA-both","Technical-score1","Technical-score2","Technical-cup"};
  std::cout<<"mode,segment,start_unix,end_unix,signal_bars,buy,sell,eligible,stop_skipped,closed,wins,losses,open,net_R\n";
  for(int mode=0;mode<4;mode++)for(int part=0;part<2;part++){
   size_t a=part?split:first,b=part?s.size():split;
   auto m=replay(s,d,ind,a,b,interval,mode);
   std::cout<<labels[mode]<<','<<(part?"holdout":"development")<<','<<s[a].time<<','<<s[b-1].time<<','<<b-a-1
    <<','<<m.buy<<','<<m.sell<<','<<m.eligible<<','<<m.skipped<<','<<m.trades<<','<<m.wins<<','<<m.losses
    <<','<<m.open<<','<<std::fixed<<std::setprecision(3)<<m.netR<<'\n';
  }
 }catch(const std::exception& e){std::cerr<<e.what()<<'\n';return 1;}
}
