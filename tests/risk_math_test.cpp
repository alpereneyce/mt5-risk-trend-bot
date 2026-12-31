// Compile the exact pure functions used by the MQL5 EA, not a reimplementation.
#include <cmath>
#include <iostream>
#include <stdexcept>
double MathFloor(double x) { return std::floor(x); }
#include "../MQL5/Experts/RiskTrend/RiskMath.mqh"

int checks=0;
void check(bool ok, const char* message) {
    ++checks;
    if(!ok) throw std::runtime_error(message);
}
void approx(double got,double want,const char* message) { check(std::abs(got-want)<1e-7,message); }
int main() {
    approx(RTLossBudget(1000,0.5,1.5,0,1000,2,1000,8),5,"per entry cap");
    approx(RTLossBudget(1000,0.5,1.5,13,1000,2,1000,8),2,"portfolio remaining");
    approx(RTLossBudget(981,0.5,1.5,0,1000,2,1000,8),1,"daily remaining");
    approx(RTLossBudget(980,0.5,1.5,0,1000,2,1000,8),0,"daily exhausted");
    approx(RTLossBudget(925,0.5,1.5,3,925,2,1000,8),2,"peak cap with exposure");
    approx(RTLossBudget(920,0.5,1.5,0,920,2,1000,8),0,"drawdown exhausted");
    approx(RTLossBudget(1000,0.5,1.5,20,1000,2,1000,8),0,"portfolio exhausted");
    approx(RTLossBudget(1000,0.5,1.5,-1,1000,2,1000,8),0,"invalid existing risk");
    approx(RTLossBudget(0,0.5,1.5,0,1000,2,1000,8),0,"no equity");
    approx(RTVolumeFloor(0.009,0.01,10,0.01),0,"reject undersized trade");
    approx(RTVolumeFloor(0.027,0.01,10,0.01),0.02,"forex volume floor");
    approx(RTVolumeFloor(3.3,1,50,1),3,"integer contracts");
    approx(RTVolumeFloor(9.0,0.5,2,0.5),2,"max lot");
    approx(RTVolumeFloor(0.22,0.10,1.0,0.05),0.20,"fractional step");
    approx(RTVolumeFloor(0.10,0.10,0.10,0.01),0.10,"exact min max");
    approx(RTVolumeFloor(0.10,0.01,1,0),0,"invalid zero step");
    approx(RTVolumeFloor(1,2,1,1),0,"invalid min max");
    check(!RTLimitReached(980.1,1000,2),"daily not locked");
    check(RTLimitReached(980,1000,2),"daily equality locks");
    check(RTLimitReached(919,1000,8),"peak lock");
    auto signal=[](double f1,double f2,double s1,double s2,double c1,double c2,double t,double r,
                   RTEntryMode mode=RT_ENTRY_BOTH) {
        return RTTrendSignal(f1,f2,s1,s2,c1,c2,t,r,mode,52,70,30,48);
    };
    check(signal(102,99,101,100,103,98,98,60)==1,"bullish crossover");
    check(signal(99,102,100,101,97,103,103,40)==-1,"bearish crossover");
    check(signal(102,103,101,100,104,104,98,60)==0,"no fresh entry");
    check(signal(102,99,101,100,97,98,98,60)==0,"global trend veto");
    check(signal(102,99,101,100,103,98,98,75)==0,"overbought veto");
    check(signal(99,102,100,101,97,103,103,25)==0,"oversold veto");
    check(signal(102,103,101,100,104,102,98,60)==1,"bullish reclaim");
    check(signal(98,97,99,100,96,98,103,40)==-1,"bearish reclaim");
    check(signal(102,103,101,100,104,103,98,52)==1,"reclaim equality and inclusive RSI");
    check(signal(98,97,99,100,96,97,103,48)==-1,"short equality and inclusive RSI");
    check(signal(102,103,101,100,102,102,98,60)==0,"no reclaim at equality");
    check(signal(98,97,99,100,98,98,103,40)==0,"no short reclaim at equality");
    check(signal(102,103,101,100,104,102,105,60)==0,"reclaim trend veto");
    check(signal(98,97,99,100,96,98,103,20)==0,"reclaim RSI veto");
    check(signal(102,103,101,100,104,102,98,60,RT_ENTRY_CROSSOVER)==0,"crossover only ignores reclaim");
    check(signal(102,99,101,100,103,98,98,60,RT_ENTRY_PULLBACK)==0,"pullback only ignores cross");
    check(signal(102,103,101,100,104,102,98,60,RT_ENTRY_PULLBACK)==1,"pullback only");
    check(signal(102,99,101,100,103,98,98,60,RT_ENTRY_CROSSOVER)==1,"crossover only");
    check(RTTrendSignal(102,99,101,100,103,98,98,60,RT_ENTRY_BOTH,62,70,30,48)==0,"custom RSI rejects");
    check(RTTrendSignal(102,99,101,100,103,98,98,75,RT_ENTRY_BOTH,52,80,30,48)==1,"custom RSI accepts");
    check(!RTValidSignalSettings(RT_ENTRY_BOTH,52,51,30,48),"inverted RSI buy range");
    check(!RTValidSignalSettings(RT_ENTRY_BOTH,52,70,48,30),"inverted RSI sell range");
    check(!RTValidSignalSettings(RT_ENTRY_BOTH,52,70,30,52),"overlapping RSI bands");
    check(!RTValidSignalSettings(RT_ENTRY_BOTH,52,101,30,48),"RSI above 100");
    check(!RTValidSignalSettings(RT_ENTRY_BOTH,52,70,-1,48),"RSI below zero");
    check(RTValidSignalSettings(RT_ENTRY_BOTH,51,100,0,50),"RSI extremes allowed");
    check(!RTValidSignalSettings(RT_ENTRY_BOTH,std::nan(""),70,30,48),"invalid RSI NaN");
    check(!RTValidSignalSettings(static_cast<RTEntryMode>(3),52,70,30,48),"unknown entry mode");
    check(signal(102,99,101,100,103,98,98,60,static_cast<RTEntryMode>(3))==0,"unknown mode never signals");
    for(int i=1;i<=1000;++i) {
        double raw=i/997.0;
        double v=RTVolumeFloor(raw,0.01,0.8,0.01);
        check(v>=0 && v<=raw+1e-9 && v<=0.8+1e-9,"floor stays within budget");
        if(v>0) check(std::abs(v*100-std::round(v*100))<1e-7,"valid lot step");
    }
    std::cout << "PASS: " << checks << " assertions on the shared MQL5 risk math.\n";
}
