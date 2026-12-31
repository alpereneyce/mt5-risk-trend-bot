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
    check(RTTrendSignal(102,99,101,100,103,98,60)==1,"bullish crossover");
    check(RTTrendSignal(99,102,100,101,97,103,40)==-1,"bearish crossover");
    check(RTTrendSignal(102,103,101,100,103,98,60)==0,"no fresh crossover");
    check(RTTrendSignal(102,99,101,100,97,98,60)==0,"global trend veto");
    check(RTTrendSignal(102,99,101,100,103,98,75)==0,"overbought veto");
    check(RTTrendSignal(99,102,100,101,97,103,25)==0,"oversold veto");
    for(int i=1;i<=1000;++i) {
        double raw=i/997.0;
        double v=RTVolumeFloor(raw,0.01,0.8,0.01);
        check(v>=0 && v<=raw+1e-9 && v<=0.8+1e-9,"floor stays within budget");
        if(v>0) check(std::abs(v*100-std::round(v*100))<1e-7,"valid lot step");
    }
    std::cout << "PASS: " << checks << " assertions on the shared MQL5 risk math.\n";
}
