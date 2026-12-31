#include "mock_mt5.hpp"
#include "translated_ea.hpp"
#include <stdexcept>

// These are execution-logic tests with deterministic synthetic inputs.
int cases=0, asserts=0;
void check(bool x,const char* msg){++asserts;if(!x)throw std::runtime_error(msg);}
void scenario(const char* name, void(*fn)()){
 try{fn();++cases;std::cout<<"PASS  "<<name<<"\n";}
 catch(const std::exception& e){std::cerr<<"FAIL  "<<name<<": "<<e.what()<<"\n";throw;}
}
void release(){if(ready||ownsLock||!markets.empty())OnDeinit(0);}
void reset(bool preserveTerminal=false){
 release();
 if(!preserveTerminal)mock=MockState{};
 else {mock.positions.clear();mock.pending=0;mock.entries=0;mock.modifies=0;mock.closes=0;}
 markets.clear();trade=CTrade{};
 tester=ownsLock=ready=fatal=false;login=0;server=prefix=lockName="";
 dayId=dailyLocked=0;dayStart=peak=0;peakLocked=false;entryLocked=false;guard="Initializing";lastTrade="None";
 InpSymbols="";InpTF=PERIOD_H1;InpStrategy=RT_STRATEGY_EMA;InpFastEMA=20;InpSlowEMA=50;InpTrendEMA=200;InpRSIPeriod=14;InpATRPeriod=14;InpEntryMode=RT_ENTRY_BOTH;InpRSIBuyMin=52;InpRSIBuyMax=70;InpRSISellMin=30;InpRSISellMax=48;InpAllowLong=true;InpAllowShort=true;
 InpContextTF=PERIOD_D1;InpTechFastMA=50;InpTechSlowMA=200;InpLookback=80;InpPivotWing=2;
 InpLevelToleranceATR=.25;InpPatternDepthATR=1;InpGoldenCross=true;InpMAPullback=true;InpLevelBreakRetest=true;
 InpTrendlineBreak=true;InpDoublePattern=true;InpCupHandle=false;InpHeadShoulders=false;InpTriangles=false;InpCandleMode=RT_CANDLE_OFF;InpRSIDivergence=true;InpRequireDivergence=false;
 InpMinRSIDifference=3;InpDivergenceMaxAge=16;InpMinConfirmations=1;InpUseWeeklyRSI=false;InpWeeklyBuyFloor=37;
 InpWeeklySellCeiling=63;InpReferenceSymbol="";InpMacroSymbol1="";InpMacroSymbol2="";InpMacroSymbol3="";
 InpMacroMode1=RT_MACRO_OFF;InpMacroMode2=RT_MACRO_OFF;InpMacroMode3=RT_MACRO_OFF;InpStructureStop=true;InpStructureBufferATR=.25;InpMaximumStopATR=4;
 InpEnableEntries=true;InpRiskPct=.5;InpPortfolioPct=1.5;InpDailyLossPct=2;InpDrawdownPct=8;
 InpMaxPositions=2;InpMaxLot=1;InpMaxFreeMarginPct=20;InpCostBufferPct=10;InpStopATR=2;InpRewardRisk=2;InpMaxSpreadATR=.15;
 InpDeviationPoints=10;InpMaxTickAgeSec=120;InpMaxSignalDelaySec=300;InpTrailing=true;InpTrailStartATR=1.5;InpTrailATR=2;InpMagic=26012001;
 if(!preserveTerminal){mock.symbols["SYN_A"]=MockSymbol{};mock.symbols["SYN_B"]=MockSymbol{};}
 for(auto& [s,v]:mock.symbols){v.tick.time=mock.time;v.bar=mock.time;}
}
void start(){check(OnInit()==INIT_SUCCEEDED,"initialization failed");OnTimer();check(mock.entries==0,"initial bar traded");}
void newbar(int seconds=3600){
 mock.time+=seconds;
 for(auto& [s,v]:mock.symbols){v.bar=mock.time;v.tick.time=mock.time;}
}
void expectNoEntry(const string& why){
 OnTimer();check(mock.entries==0,"unexpected order");check(markets[0].status==why,"unexpected status");
}
MockSymbol& A(){return mock.symbols.at("SYN_A");}
void shortSignal(){A().fast1=99.8;A().fast2=100.2;A().close=98;A().trend=101;A().rsi=40;}
void realAccount(){reset();mock.accountMode=ACCOUNT_TRADE_MODE_REAL;check(OnInit()==INIT_FAILED,"real account accepted");OnTimer();check(mock.entries==0,"real order");}
void contestAccount(){reset();mock.accountMode=ACCOUNT_TRADE_MODE_CONTEST;check(OnInit()==INIT_FAILED,"contest accepted");}
void testerMode(){reset();mock.isTester=true;mock.accountMode=ACCOUNT_TRADE_MODE_REAL;check(OnInit()==INIT_SUCCEEDED,"tester rejected");OnTick();newbar();OnTick();check(mock.entries==1,"tester no simulated order");}
void monitor(){reset();InpEnableEntries=false;start();newbar();expectNoEntry("Signal; guard blocked");check(guard=="MONITOR ONLY","monitor label");}
void permissions(){reset();start();newbar();mock.terminalAllowed=false;expectNoEntry("Signal; guard blocked");}
void changedAccount(){reset();start();newbar();mock.login++;OnTimer();check(mock.entries==0,"wrong account");}
void invalidInputs(){reset();InpRiskPct=2;check(OnInit()==INIT_PARAMETERS_INCORRECT,"risk validation");}
void invalidSymbol(){reset();InpSymbols="NO_SUCH_SYMBOL";check(OnInit()==INIT_FAILED,"invalid symbol accepted");}
void warmup(){reset();start();newbar();A().bars=150;expectNoEntry("Indicators not ready");A().bars=300;OnTimer();check(mock.entries==1,"ready history not retried");}
void buy(){
 reset();start();newbar();OnTimer();check(mock.entries==1&&mock.positions.size()==1,"buy expected");
 auto p=mock.positions.front();check(p.type==POSITION_TYPE_BUY&&p.sl<p.entry&&p.tp>p.entry,"buy protection");
 double estimate=0;OrderCalcProfit(ORDER_TYPE_BUY,p.symbol,p.volume,p.entry+InpDeviationPoints*A().point,p.sl,estimate);
 check(-estimate*1.1<=5.000001,"risk budget exceeded");
 OnTimer();check(mock.entries==1,"duplicate order within bar");
}
void sell(){reset();shortSignal();start();newbar();OnTimer();check(mock.positions.size()==1,"sell expected");
 auto p=mock.positions.front();check(p.type==POSITION_TYPE_SELL&&p.sl>p.entry&&p.tp<p.entry,"sell protection");}
void noShort(){reset();InpAllowShort=false;shortSignal();start();newbar();expectNoEntry("No trend entry");}
void noCross(){reset();A().fast2=100.3;start();newbar();expectNoEntry("No trend entry");}
void noLong(){reset();InpAllowLong=false;start();newbar();expectNoEntry("No trend entry");}
void pullbackSignal(){A().fast2=100.3;A().close2=100.2;}
void pullbackBuy(){reset();pullbackSignal();start();newbar();OnTimer();
 check(mock.positions.size()==1&&mock.positions[0].type==POSITION_TYPE_BUY,"pullback buy");
 mock.positions.clear();OnTimer();check(mock.entries==1,"duplicate same-bar entry");
 A().close2=101;newbar();OnTimer();check(mock.entries==1,"no repeated trend entry");}
void pullbackSell(){reset();InpEntryMode=RT_ENTRY_PULLBACK;shortSignal();A().fast2=99.7;A().close2=100;
 start();newbar();OnTimer();check(mock.positions.size()==1&&mock.positions[0].type==POSITION_TYPE_SELL,"pullback sell");}
void crossoverOnly(){reset();InpEntryMode=RT_ENTRY_CROSSOVER;pullbackSignal();start();newbar();expectNoEntry("No trend entry");}
void pullbackOnly(){reset();InpEntryMode=RT_ENTRY_PULLBACK;start();newbar();expectNoEntry("No trend entry");}
void customRSI(){reset();InpRSIBuyMin=61;start();newbar();expectNoEntry("No trend entry");}
void widerRSI(){reset();InpRSIBuyMax=80;A().rsi=75;start();newbar();OnTimer();check(mock.entries==1,"configured RSI range ignored");}
void invalidRSI(){reset();InpRSISellMax=52;check(OnInit()==INIT_PARAMETERS_INCORRECT,"overlapping RSI accepted");}
void noSides(){reset();InpAllowLong=false;InpAllowShort=false;check(OnInit()==INIT_PARAMETERS_INCORRECT,"no directions accepted");}
void infiniteParameter(){reset();InpStopATR=std::numeric_limits<double>::infinity();check(OnInit()==INIT_PARAMETERS_INCORRECT,"infinite stop accepted");}
void badPreviousClose(){reset();A().close2=std::numeric_limits<double>::quiet_NaN();start();newbar();expectNoEntry("Indicators not ready");
 A().close2=101;OnTimer();check(mock.entries==1,"retry same bar after data recovered");}
void longerLookback(){reset();InpRSIPeriod=400;start();newbar();expectNoEntry("Indicators not ready");
 A().bars=403;OnTimer();check(mock.entries==1,"longer RSI warmup did not recover");}
void late(){reset();start();newbar();mock.time+=InpMaxSignalDelaySec+1;expectNoEntry("Late bar skipped");}
void stale(){reset();start();newbar();A().tick.time-=InpMaxTickAgeSec+1;expectNoEntry("No fresh quote");}
void spread(){reset();start();newbar();A().tick.ask=100.10;expectNoEntry("High spread");}
void minLot(){reset();start();newbar();A().minlot=1;A().step=1;expectNoEntry("Min lot too risky");}
void margin(){reset();start();newbar();mock.freeMargin=.01;expectNoEntry("Risk/margin check failed");}
void invalidMargin(){reset();start();newbar();mock.freeMargin=std::numeric_limits<double>::quiet_NaN();expectNoEntry("Risk/margin check failed");}
void portfolioBudget(){
 reset();InpSymbols="SYN_A,SYN_B";start();newbar();
 mock.positions.push_back({42,InpMagic,"SYN_A",POSITION_TYPE_BUY,.5,100,99.5,102});
 OnTimer();check(mock.entries==0,"portfolio risk exceeded");
 check(markets[1].status=="No safe risk budget","portfolio block reason");
}
void fillOverRisk(){
 reset();InpSymbols="SYN_A,SYN_B";start();newbar();mock.fillOffset=.3;OnTimer();
 check(mock.entries==1&&entryLocked,"adverse fill over budget did not lock");
 check(mock.positions.size()==1&&mock.positions[0].sl>0,"protected position unexpectedly removed");
}
void disconnected(){
 reset();start();newbar();mock.connected=false;expectNoEntry("Signal; guard blocked");
 check(guard=="FAULT / STATE UNAVAILABLE","disconnection label");
}
void noProfitCalc(){reset();start();newbar();A().profitOk=false;expectNoEntry("No safe risk budget");}
void noStopOrder(){reset();start();newbar();A().orders=SYMBOL_ORDER_MARKET;expectNoEntry("Order mode blocked");}
void pending(){reset();start();newbar();mock.pending=1;expectNoEntry("Pending order exists");}
void foreign(){reset();start();newbar();mock.positions.push_back({1,999,"SYN_A",POSITION_TYPE_BUY,.1,100,99,101});expectNoEntry("Foreign/unmanaged position");check(mock.modifies==0&&mock.closes==0,"foreign position altered");}
void multi(){
 reset();InpSymbols=" SYN_A, SYN_B,SYN_A ";start();check(markets.size()==2,"dedupe");
 newbar();OnTimer();check(mock.entries==2&&mock.positions.size()==2,"two symbols");
 check(mock.positions[0].symbol!=mock.positions[1].symbol,"symbols repeated");
}
void maxPositions(){reset();InpSymbols="SYN_A,SYN_B";InpMaxPositions=1;start();newbar();OnTimer();check(mock.entries==1,"position max exceeded");check(markets[1].status=="Max positions","max status");}
void rejected(){reset();start();newbar();mock.entryRetcode=TRADE_RETCODE_REJECT;OnTimer();check(mock.entries==1&&mock.positions.empty(),"reject handling");check(markets[0].status=="Order refused","reject label");}
void ambiguousFill(){
 reset();InpSymbols="SYN_A,SYN_B";start();newbar();mock.hideEntry=true;OnTimer();
 check(mock.entries==1&&fatal,"unconfirmed request allowed another order");
 newbar();OnTimer();check(mock.entries==1,"unconfirmed request retried");
 reset(true);start();check(entryLocked&&guard=="ENTRY LOCK","restart lost unresolved entry lock");
 newbar();OnTimer();check(mock.entries==0,"restart retried unresolved entry");
}
void timeout(){
 reset();InpSymbols="SYN_A,SYN_B";start();newbar();mock.entryRetcode=TRADE_RETCODE_TIMEOUT;OnTimer();
 check(mock.entries==1&&fatal,"timeout did not freeze entries");
 newbar();OnTimer();check(mock.entries==1,"timeout retried");
}
void placed(){
 reset();InpSymbols="SYN_A,SYN_B";start();newbar();mock.entryRetcode=TRADE_RETCODE_PLACED;OnTimer();
 check(mock.entries==1&&fatal&&entryLocked,"placed but unconfirmed allowed second request");
}
void lockDay(){
 reset();start();mock.equity=980;newbar();expectNoEntry("Signal; guard blocked");check(guard=="DAILY LOCK","daily lock");
 mock.equity=1000;OnTimer();check(guard=="DAILY LOCK","same-day recovery cleared lock");
 reset(true);start();check(guard=="DAILY LOCK","restart lost lock");
 newbar(86400);OnTimer();check(guard=="SCAN","next day not unlocked");
}
void lockPeak(){
 reset();start();mock.equity=1100;OnTimer();check(peak==1100,"peak not tracked");
 mock.equity=1012;newbar();OnTimer();check(guard=="PEAK LOCK"&&mock.entries==0,"peak lock missing");
 reset(true);newbar(86400);start();check(guard=="PEAK LOCK","restart/day lost peak lock");
}
void partialState(){
 reset();start();string missing=prefix+"peak";release();mock.globals.erase(missing);
 reset(true);check(OnInit()==INIT_FAILED,"partial state accepted");
}
void singleton(){
 reset();start(); // Simulate registry lock being held by another EA.
 string key=lockName;release();mock.globals[key]=1;ownsLock=false;markets.clear();ready=false;
 check(OnInit()==INIT_FAILED,"second EA accepted");check(mock.globals[key]==1,"second EA released owner's lock");
}
void stateWriteFailure(){reset();mock.globalsWritable=false;start();newbar();expectNoEntry("Signal; guard blocked");check(fatal,"write failure not fatal");}
void trailing(){
 reset();start();newbar();OnTimer();check(mock.positions.size()==1,"entry absent");
 auto old=mock.positions[0].sl,tp=mock.positions[0].tp;
 A().tick.bid=100.5;A().tick.ask=100.51;OnTimer();check(mock.modifies==1,"stop not tightened");
 double newSl=mock.positions[0].sl;check(newSl>old&&mock.positions[0].tp==tp,"bad trailing");
 A().tick.bid=100.4;A().tick.ask=100.41;OnTimer();check(mock.modifies==1&&mock.positions[0].sl==newSl,"stop loosened");
}
void trailingShort(){
 reset();shortSignal();start();newbar();OnTimer();check(mock.positions.size()==1,"short entry absent");
 auto old=mock.positions[0].sl,tp=mock.positions[0].tp;
 A().tick.bid=99.49;A().tick.ask=99.5;OnTimer();check(mock.modifies==1,"short stop not tightened");
 double newSl=mock.positions[0].sl;check(newSl<old&&mock.positions[0].tp==tp,"bad short trailing");
 A().tick.bid=99.59;A().tick.ask=99.6;OnTimer();check(mock.modifies==1,"short stop loosened");
}
void unprotected(){
 reset();start();newbar();mock.omitStop=true;OnTimer();check(mock.positions.size()==1,"mock unprotected position missing");
 OnTimer();check(fatal&&mock.closes==1&&mock.positions.empty(),"unprotected safety exit failed");
 newbar();OnTimer();check(mock.entries==1,"entered after fatal fault");
}
void techFixture(){
 reset();InpStrategy=RT_STRATEGY_TECHNICAL;InpTF=PERIOD_H4;
 A().candles.assign(80,{100.25,99.85,100.10,60});
 A().candles[4].low=99.65;
}
void techBuy(){
 techFixture();start();newbar(14400);OnTimer();
 check(mock.entries==1&&mock.positions.size()==1,"technical golden cross entry");
 auto p=mock.positions[0];
 check(p.sl<=99.60+1e-8&&p.sl<p.entry&&p.tp>p.entry,"structural SL");
 double estimate=0;OrderCalcProfit(ORDER_TYPE_BUY,p.symbol,p.volume,p.entry+InpDeviationPoints*A().point,p.sl,estimate);
 check(-estimate*1.1<=5.000001,"technical trade bypassed risk");
 OnTimer();check(mock.entries==1,"technical repeated order");
}
void techSell(){
 techFixture();
 for(auto &b:A().candles){double h=b.high;b.high=200-b.low;b.low=200-h;b.close=200-b.close;b.rsi=100-b.rsi;}
 A().techFast1=99.9;A().techFast2=100.2;A().techSlow1=100.1;A().techSlow2=100.1;
 A().contextFast=99.5;A().contextSlow=100.2;A().contextClose=99;
 start();newbar(14400);OnTimer();
 check(mock.entries==1&&mock.positions.size()==1,"technical death cross entry");
 auto p=mock.positions[0];check(p.type==POSITION_TYPE_SELL&&p.sl>=100.4-1e-8&&p.tp<p.entry,"short structural protection");
 double estimate=0;OrderCalcProfit(ORDER_TYPE_SELL,p.symbol,p.volume,p.entry-InpDeviationPoints*A().point,p.sl,estimate);
 check(-estimate*1.1<=5.000001,"technical short bypassed risk");
}
void techContextVeto(){
 techFixture();A().contextFast=99;A().contextSlow=100;A().contextClose=98;
 start();newbar(14400);OnTimer();check(mock.entries==0&&markets[0].status.find("No technical entry")==0,"opposite context allowed");
}
void techContextWait(){
 techFixture();A().contextReady=false;start();newbar(14400);expectNoEntry("Technical data not ready");
 A().contextReady=true;OnTimer();check(mock.entries==1,"context retry failed");
}
void techContextFuture(){
 techFixture();start();newbar(14400);A().contextOverride=mock.time+3600;expectNoEntry("Technical data not ready");
}
void techNoStructure(){
 techFixture();A().candles[4].low=99.85;
 start();newbar(14400);expectNoEntry("No valid structure stop");
}
void techStopCap(){
 techFixture();A().candles[4].low=98;start();newbar(14400);expectNoEntry("Stop distance above ATR cap");
}
void techWeeklyVeto(){
 techFixture();InpUseWeeklyRSI=true;A().weeklyRSI=35;start();newbar(14400);expectNoEntry("Weekly RSI veto");
}
void techReferenceVeto(){
 techFixture();InpReferenceSymbol="SYN_B";auto& b=mock.symbols["SYN_B"];b.contextFast=99;b.contextSlow=100;b.contextClose=98;
 start();newbar(14400);expectNoEntry("Reference trend veto");
}
void techReferenceUnavailable(){techFixture();InpReferenceSymbol="INVALID";check(OnInit()==INIT_FAILED,"bad reference accepted");}
void techMonitor(){techFixture();InpEnableEntries=false;start();newbar(14400);expectNoEntry("Signal; guard blocked");}
void techMissingCandle(){techFixture();A().candles[40].low=0;start();newbar(14400);expectNoEntry("Technical candles not ready");
 A().candles[40].low=99.85;OnTimer();check(mock.entries==1,"missing history not retried");}
void techInvalid(){techFixture();InpContextTF=PERIOD_H4;check(OnInit()==INIT_PARAMETERS_INCORRECT,"equal timeframes accepted");}
void techConfluenceVeto(){
 techFixture();InpMinConfirmations=2;start();newbar(14400);OnTimer();check(mock.entries==0,"single trigger met confluence 2");
}
void techSpread(){techFixture();start();newbar(14400);A().tick.ask=100.1;expectNoEntry("High spread");}
void macroSame(){
 techFixture();InpMacroSymbol1="SYN_B";InpMacroMode1=RT_MACRO_SAME;
 start();newbar(14400);OnTimer();check(mock.entries==1,"matching macro blocked");
}
void macroInverse(){
 techFixture();InpMacroSymbol1="SYN_B";InpMacroMode1=RT_MACRO_INVERSE;
 auto& b=mock.symbols["SYN_B"];b.contextFast=99;b.contextSlow=100;b.contextClose=98;
 start();newbar(14400);OnTimer();check(mock.entries==1,"inverse bearish macro did not permit buy");
}
void macroOpposite(){
 techFixture();InpMacroSymbol1="SYN_B";InpMacroMode1=RT_MACRO_INVERSE;
 start();newbar(14400);expectNoEntry("Macro trend veto: SYN_B");
}
void macroUnavailable(){
 techFixture();InpMacroSymbol1="SYN_B";InpMacroMode1=RT_MACRO_SAME;mock.symbols["SYN_B"].contextReady=false;
 start();newbar(14400);expectNoEntry("Macro data not ready: SYN_B");
 mock.symbols["SYN_B"].contextReady=true;OnTimer();check(mock.entries==1,"macro data recovery");
}
void macroDuplicate(){
 techFixture();InpMacroSymbol1=InpMacroSymbol2="SYN_B";InpMacroMode1=InpMacroMode2=RT_MACRO_SAME;
 check(OnInit()==INIT_FAILED,"duplicate context allowed");
}
void macroMissing(){techFixture();InpMacroMode1=RT_MACRO_SAME;check(OnInit()==INIT_FAILED,"blank active macro allowed");}
void candleDoji(){
 techFixture();InpCandleMode=RT_CANDLE_NO_DOJI;A().openOffset=0;
 start();newbar(14400);expectNoEntry("Candle confirmation veto");
}
void candlePass(){
 techFixture();InpCandleMode=RT_CANDLE_DIRECTIONAL;A().openOffset=-.22;
 start();newbar(14400);OnTimer();check(mock.entries==1,"strong candle blocked");
}
void candleBadOpen(){
 techFixture();InpCandleMode=RT_CANDLE_NO_DOJI;A().openOffset=-99;
 start();newbar(14400);expectNoEntry("Candle open data not ready");
 A().openOffset=-.1;OnTimer();check(mock.entries==1,"valid open recovery failed");
}
void heartbeatMonitor(){
 reset();InpEnableEntries=false;start();
 check(mock.heartbeatOpens==1&&mock.heartbeatRows.size()==2,"heartbeat missing");
 check(mock.heartbeatRows.back().find(",1,0,1,MONITOR ONLY")!=string::npos,"incorrect monitor heartbeat");
 OnTimer();check(mock.heartbeatOpens==1,"heartbeat not throttled");
 mock.time+=31;mock.connected=false;OnTimer();
 check(mock.heartbeatRows.back().find(",0,0,0,FAULT / STATE UNAVAILABLE")!=string::npos,"disconnected heartbeat falsely healthy");
 OnDeinit(0);check(mock.heartbeatRows.empty(),"heartbeat not removed");
}
void heartbeatFailure(){
 reset();mock.fileWritable=false;start();newbar();OnTimer();
 check(mock.entries==1,"telemetry failure altered trade engine");
}
void noTesterHeartbeat(){
 reset();mock.isTester=true;check(OnInit()==INIT_SUCCEEDED,"tester failed");
 OnTick();newbar();OnTick();check(mock.heartbeatOpens==0,"tester wrote heartbeat");
}
int main(){
 scenario("real account refusal",realAccount);scenario("contest account refusal",contestAccount);scenario("tester allowed",testerMode);
 scenario("monitor-only default",monitor);scenario("trading permission disabled",permissions);scenario("changed account",changedAccount);
 scenario("invalid settings",invalidInputs);scenario("unknown symbol",invalidSymbol);scenario("indicator warmup retry",warmup);
 scenario("buy and exact risk bound",buy);scenario("sell with SL/TP",sell);scenario("short disabled",noShort);scenario("no fresh entry",noCross);
 scenario("long disabled",noLong);scenario("fresh pullback and no duplicate",pullbackBuy);scenario("short pullback",pullbackSell);
 scenario("crossover-only mode",crossoverOnly);scenario("pullback-only mode",pullbackOnly);scenario("custom RSI rejects",customRSI);
 scenario("custom RSI accepts",widerRSI);scenario("invalid RSI ranges",invalidRSI);scenario("both directions disabled",noSides);
 scenario("non-finite risk parameter",infiniteParameter);scenario("invalid previous close retry",badPreviousClose);scenario("longer indicator warmup",longerLookback);
 scenario("late candle",late);scenario("stale quote",stale);scenario("wide spread",spread);scenario("minimum lot too large",minLot);
 scenario("not enough margin",margin);scenario("invalid free margin",invalidMargin);scenario("portfolio budget exhausted",portfolioBudget);scenario("post-fill risk violation",fillOverRisk);scenario("disconnected terminal",disconnected);scenario("profit calculator unavailable",noProfitCalc);scenario("unsupported protection order",noStopOrder);
 scenario("pending order",pending);scenario("foreign position isolation",foreign);scenario("simultaneous symbols and dedupe",multi);
 scenario("maximum open positions",maxPositions);scenario("broker rejects order",rejected);scenario("unconfirmed fill blocks second order",ambiguousFill);scenario("timeout blocks another request",timeout);scenario("placed order uncertainty",placed);scenario("daily lock and restart",lockDay);
 scenario("persistent peak lock",lockPeak);scenario("partial persisted state",partialState);scenario("single instance protection",singleton);
 scenario("persistent write error",stateWriteFailure);scenario("long trailing monotonicity",trailing);scenario("short trailing monotonicity",trailingShort);
 scenario("unprotected position emergency exit",unprotected);
 scenario("technical golden cross and structural risk",techBuy);scenario("technical death cross and structural risk",techSell);scenario("technical higher-timeframe veto",techContextVeto);
 scenario("technical context unavailable retry",techContextWait);scenario("technical future context refused",techContextFuture);
 scenario("technical missing anchor",techNoStructure);scenario("technical excessive structural stop",techStopCap);
 scenario("weekly RSI veto",techWeeklyVeto);scenario("cross-market reference veto",techReferenceVeto);
 scenario("invalid reference rejected",techReferenceUnavailable);scenario("technical monitor",techMonitor);
 scenario("technical history retry",techMissingCandle);scenario("technical invalid timeframe",techInvalid);
 scenario("technical confluence veto",techConfluenceVeto);scenario("technical spread guard",techSpread);
 scenario("same macro context",macroSame);scenario("inverse macro context",macroInverse);scenario("opposing macro veto",macroOpposite);
 scenario("macro unavailable retry",macroUnavailable);scenario("duplicate macro rejected",macroDuplicate);scenario("active macro missing",macroMissing);
 scenario("doji veto",candleDoji);scenario("strong closed candle",candlePass);scenario("open data retry",candleBadOpen);
 scenario("local demo heartbeat and disconnect",heartbeatMonitor);scenario("heartbeat I/O failure isolated",heartbeatFailure);scenario("tester has no heartbeat",noTesterHeartbeat);
 release();std::cout<<"PASS: "<<cases<<" synthetic EA scenarios, "<<asserts<<" assertions. Not a real MT5 run.\n";
}
