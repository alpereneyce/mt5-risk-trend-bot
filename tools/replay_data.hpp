#pragma once
// Shared portable offline input and indicators.
#include <algorithm>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>
inline double MathFloor(double x){return std::floor(x);}
#include "../MQL5/Experts/RiskTrend/TechnicalMath.mqh"
struct Candle { long long time; double open,high,low,close; };
using Series=std::vector<Candle>;
inline Series read(const std::string& path,long long step){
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
  std::string extra;if(in>>extra)throw std::runtime_error("unexpected CSV field");
  if(!rows.empty()&&c.time-rows.back().time!=step)throw std::runtime_error("missing, duplicate, or irregular candle");
  rows.push_back(c);
 }
 return rows;
}
inline double sma(const Series& s,size_t i,size_t n){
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
inline RTTechnicalSettings cfg(int score,bool cup){
 RTTechnicalSettings p{};p.lookback=80;p.wing=2;p.divAge=16;p.minConfirmations=score;
 p.toleranceATR=.25;p.minDepthATR=1;p.minRSIDifference=3;
 p.golden=p.reclaim=p.levels=p.trendlines=p.doublePattern=p.divergence=true;p.cup=cup;
 return p;
}
