// Deterministic test double for a SUBSET of MT5. Not an MQL5 runtime,
// execution model, historical market data source, or performance simulator.
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <ctime>
#include <iostream>
#include <limits>
#include <map>
#include <sstream>
#include <string>
#include <vector>
using std::string;
using datetime = long long;
using uint = unsigned int;
using ulong = unsigned long;
using ENUM_TIMEFRAMES = int;
using ENUM_ORDER_TYPE = int;
constexpr int FILE_WRITE=1,FILE_CSV=2,FILE_ANSI=4,FILE_SHARE_READ=8;
constexpr int PERIOD_H1=60, PERIOD_H4=240, PERIOD_D1=1440, PERIOD_W1=10080, INVALID_HANDLE=-1, MODE_SMA=0, MODE_EMA=1, PRICE_CLOSE=1;
constexpr int INIT_SUCCEEDED=0, INIT_FAILED=1, INIT_PARAMETERS_INCORRECT=2;
constexpr double EMPTY_VALUE=std::numeric_limits<double>::max();
enum {MQL_TESTER,MQL_TRADE_ALLOWED,MQL_VISUAL_MODE,ACCOUNT_TRADE_MODE,ACCOUNT_LOGIN,
 ACCOUNT_TRADE_ALLOWED,ACCOUNT_TRADE_EXPERT,ACCOUNT_SERVER,ACCOUNT_EQUITY,ACCOUNT_MARGIN_FREE,
 TERMINAL_CONNECTED,TERMINAL_TRADE_ALLOWED,SYMBOL_TRADE_TICK_SIZE,SYMBOL_POINT,SYMBOL_DIGITS,
 SYMBOL_TRADE_STOPS_LEVEL,SYMBOL_TRADE_FREEZE_LEVEL,SYMBOL_TRADE_MODE,SYMBOL_ORDER_MODE,
 SYMBOL_VOLUME_MIN,SYMBOL_VOLUME_MAX,SYMBOL_VOLUME_LIMIT,SYMBOL_VOLUME_STEP,
 POSITION_SYMBOL,POSITION_MAGIC,POSITION_TYPE,POSITION_SL,POSITION_TP,POSITION_VOLUME,POSITION_PRICE_OPEN};
constexpr int ACCOUNT_TRADE_MODE_DEMO=0, ACCOUNT_TRADE_MODE_CONTEST=1, ACCOUNT_TRADE_MODE_REAL=2;
constexpr int SYMBOL_TRADE_MODE_FULL=0, SYMBOL_TRADE_MODE_LONGONLY=1,
 SYMBOL_TRADE_MODE_SHORTONLY=2, SYMBOL_TRADE_MODE_DISABLED=3;
constexpr int SYMBOL_ORDER_MARKET=1, SYMBOL_ORDER_SL=2, SYMBOL_ORDER_TP=4;
constexpr int ORDER_TYPE_BUY=0,ORDER_TYPE_SELL=1,POSITION_TYPE_BUY=0,POSITION_TYPE_SELL=1;
constexpr uint TRADE_RETCODE_DONE=10009,TRADE_RETCODE_DONE_PARTIAL=10010,
 TRADE_RETCODE_PLACED=10008,TRADE_RETCODE_REJECT=10006,
 TRADE_RETCODE_TIMEOUT=10012,TRADE_RETCODE_CONNECTION=10031,TRADE_RETCODE_ERROR=10011;
struct MqlDateTime { int year,mon,day; };
struct MqlTick { double bid=0,ask=0; datetime time=0; };
struct MockBar { double high,low,close,rsi; };
struct MockSymbol {
 MqlTick tick{100.00,100.01,0};
 datetime bar=0;
 double fast1=100.2,fast2=99.8,slow1=100,slow2=100,trend=99,close=101,close2=101,rsi=60,atr=0.2;
 double techFast1=100.1,techFast2=99.8,techSlow1=99.9,techSlow2=99.9;
 double contextFast=100.5,contextSlow=99.8,contextClose=101,weeklyRSI=50;
 datetime contextOverride=0; bool contextReady=true;
 std::vector<MockBar> candles;
 double openOffset=-.05;
 double point=.01,ticksize=.01,minlot=.01,maxlot=100,limit=100,step=.01,contract=100,margin=10;
 int stop=0,freeze=0,digits=2,mode=SYMBOL_TRADE_MODE_FULL,orders=7,bars=300;
 bool buffer=true,profitOk=true,marginOk=true,fillOk=true;
};
struct MockPosition { ulong ticket,magic; string symbol; int type; double volume,entry,sl,tp; };
struct MockHandle { string symbol; int kind,period,tf,method; };
struct MockState {
 bool isTester=false,tradeAllowed=true,accountAllowed=true,expertAllowed=true,connected=true,terminalAllowed=true,timerOk=true,globalsWritable=true;
 int accountMode=ACCOUNT_TRADE_MODE_DEMO,pending=0,entries=0,modifies=0,closes=0;
 long login=123; string server="Synthetic-Demo"; double equity=1000,freeMargin=1000;
 datetime time=1798675200; // deterministic; no historical-price meaning
 uint entryRetcode=TRADE_RETCODE_DONE,modifyRetcode=TRADE_RETCODE_DONE,closeRetcode=TRADE_RETCODE_DONE;
 bool hideEntry=false,omitStop=false;
 double fillOffset=0;
 std::map<string,MockSymbol> symbols;
 std::map<string,double> globals;
 std::vector<MockHandle> handles;
 std::vector<MockPosition> positions;
 ulong selected=0,nextTicket=1;
 string panel="";
 bool fileWritable=true;
 int heartbeatOpens=0;
 std::vector<string> heartbeatRows;
};
inline MockState mock;
inline string _Symbol="SYN_A";
inline long MQLInfoInteger(int k){return k==MQL_TESTER?mock.isTester:k==MQL_TRADE_ALLOWED?mock.tradeAllowed:0;}
inline long AccountInfoInteger(int k){
 if(k==ACCOUNT_TRADE_MODE)return mock.accountMode;
 if(k==ACCOUNT_LOGIN)return mock.login;
 if(k==ACCOUNT_TRADE_ALLOWED)return mock.accountAllowed;
 if(k==ACCOUNT_TRADE_EXPERT)return mock.expertAllowed;
 return 0;
}
inline string AccountInfoString(int){return mock.server;}
inline double AccountInfoDouble(int k){return k==ACCOUNT_EQUITY?mock.equity:mock.freeMargin;}
inline long TerminalInfoInteger(int k){return k==TERMINAL_CONNECTED?mock.connected:mock.terminalAllowed;}
inline bool MathIsValidNumber(double x){return std::isfinite(x);}
inline double MathFloor(double x){return std::floor(x);}
inline double MathCeil(double x){return std::ceil(x);}
inline double MathAbs(double x){return std::abs(x);}
inline int StringLen(const string& s){return int(s.size());}
inline int StringGetCharacter(const string& s,int i){return (unsigned char)s.at(i);}
inline void StringTrimLeft(string& s){s.erase(0,s.find_first_not_of(" \t\r\n"));}
inline void StringTrimRight(string& s){auto p=s.find_last_not_of(" \t\r\n");if(p==string::npos)s.clear();else s.erase(p+1);}
inline int StringSplit(const string& s,char sep,std::vector<string>& out){
 size_t start=0;for(;;){auto p=s.find(sep,start);out.push_back(s.substr(start,p==string::npos?string::npos:p-start));if(p==string::npos)break;start=p+1;}return int(out.size());
}
inline datetime TimeCurrent(){return mock.time;}
inline datetime TimeGMT(){return mock.time;}
inline int FileOpen(const string&,int,char){
 if(!mock.fileWritable)return INVALID_HANDLE;
 mock.heartbeatOpens++;mock.heartbeatRows.clear();return 1;
}
template<class... A> uint FileWrite(int,A&&... a){
 std::ostringstream s;size_t n=0;((s<<(n++?",":"")<<a),...);
 mock.heartbeatRows.push_back(s.str());return uint(s.str().size());
}
inline void FileClose(int){}
inline bool FileDelete(const string&){mock.heartbeatRows.clear();return true;}
inline datetime TimeTradeServer(){return mock.time;}
inline bool TimeToStruct(datetime now,MqlDateTime& out){
 std::time_t t=now; auto p=std::gmtime(&t); if(!p)return false;out={p->tm_year+1900,p->tm_mon+1,p->tm_mday};return true;
}
inline void Print(){ }
template<class... A> void Print(A&&...){ }
inline void Comment(const string& s){mock.panel=s;}
inline int GetLastError(){return 0;}
inline bool GlobalVariableCheck(const string& k){return mock.globals.count(k)>0;}
inline bool GlobalVariableTemp(const string& k){return mock.globals.emplace(k,0).second;}
inline datetime GlobalVariableSet(const string& k,double v){if(!mock.globalsWritable)return 0;mock.globals[k]=v;return mock.time;}
inline bool GlobalVariableGet(const string& k,double& v){if(!GlobalVariableCheck(k))return false;v=mock.globals.at(k);return true;}
inline bool GlobalVariableSetOnCondition(const string& k,double newValue,double oldValue){
 if(!GlobalVariableCheck(k)||mock.globals[k]!=oldValue)return false;
 mock.globals[k]=newValue;return true;
}
inline void GlobalVariablesFlush(){}
inline int PeriodSeconds(int tf){return tf*60;}
template<class T> int ArraySize(const std::vector<T>& v){return int(v.size());}
template<class T> int ArrayResize(std::vector<T>& v,int n){v.resize(n);return n;}
inline bool SymbolSelect(const string& s,bool){return mock.symbols.count(s)>0;}
inline int Handle(const string& s,int kind,int period,int tf,int method=0){mock.handles.push_back({s,kind,period,tf,method});return int(mock.handles.size())-1;}
inline int iMA(const string& s,int tf,int period,int,int method,int){return Handle(s,0,period,tf,method);}
inline int iRSI(const string& s,int tf,int period,int){return Handle(s,1,period,tf);}
inline int iATR(const string& s,int tf,int period){return Handle(s,2,period,tf);}
inline int BarsCalculated(int h){return mock.symbols.at(mock.handles.at(h).symbol).buffer?300:0;}
inline int CopyBuffer(int h,int,int shift,int count,double* out){
 if(count!=1||shift<1)return 0;
 auto a=mock.handles.at(h);auto& s=mock.symbols.at(a.symbol);if(!s.buffer)return 0;
 if(a.kind==1) {
  if(a.tf==PERIOD_W1)*out=s.weeklyRSI;
  else if(!s.candles.empty()&&shift<=int(s.candles.size()))*out=s.candles.at(shift-1).rsi;
  else if(shift<=2)*out=s.rsi;else return 0;
 } else if(a.kind==2)*out=s.atr;
 else if(a.method==MODE_SMA){
  if(a.tf==PERIOD_D1){if(!s.contextReady)return 0;*out=a.period==50?s.contextFast:s.contextSlow;}
  else if(shift>2)return 0;
  else *out=a.period==50?(shift==1?s.techFast1:s.techFast2):(shift==1?s.techSlow1:s.techSlow2);
 }
 else if(shift>2)return 0;
 else if(a.period==20)*out=shift==1?s.fast1:s.fast2;
 else if(a.period==50)*out=shift==1?s.slow1:s.slow2;
 else *out=s.trend;
 return 1;
}
inline bool IndicatorRelease(int){return true;}
inline bool EventSetTimer(int){return mock.timerOk;}
inline void EventKillTimer(){}
inline double NormalizeDouble(double x,int places){double m=std::pow(10.,places);return std::round(x*m)/m;}
inline bool SymbolInfoTick(const string& s,MqlTick& out){if(!SymbolSelect(s,true))return false;out=mock.symbols.at(s).tick;return true;}
inline double SymbolInfoDouble(const string& symbol,int k){
 auto& s=mock.symbols.at(symbol);
 switch(k){case SYMBOL_TRADE_TICK_SIZE:return s.ticksize;case SYMBOL_POINT:return s.point;
 case SYMBOL_VOLUME_MIN:return s.minlot;case SYMBOL_VOLUME_MAX:return s.maxlot;case SYMBOL_VOLUME_LIMIT:return s.limit;case SYMBOL_VOLUME_STEP:return s.step;default:return 0;}
}
inline long SymbolInfoInteger(const string& symbol,int k){
 auto& s=mock.symbols.at(symbol);
 switch(k){case SYMBOL_DIGITS:return s.digits;case SYMBOL_TRADE_STOPS_LEVEL:return s.stop;
 case SYMBOL_TRADE_FREEZE_LEVEL:return s.freeze;case SYMBOL_TRADE_MODE:return s.mode;
 case SYMBOL_ORDER_MODE:return s.orders;default:return 0;}
}
inline datetime iTime(const string& s,int tf,int shift){
 auto& v=mock.symbols.at(s);if(shift!=0)return 0;
 if(tf==PERIOD_D1||tf==PERIOD_W1)return v.contextOverride?v.contextOverride:v.bar/(tf*60)*(tf*60);
 return v.bar;
}
inline double iClose(const string& s,int tf,int shift){
 auto& v=mock.symbols.at(s);
 if(tf==PERIOD_D1&&shift==1)return v.contextClose;
 if(shift>=1&&shift<=int(v.candles.size()))return v.candles.at(shift-1).close;
 return shift==1?v.close:(shift==2?v.close2:0);
}
inline double iOpen(const string& s,int tf,int shift){return iClose(s,tf,shift)+mock.symbols.at(s).openOffset;}
inline double iHigh(const string& s,int,int shift){auto& v=mock.symbols.at(s);return shift>=1&&shift<=int(v.candles.size())?v.candles.at(shift-1).high:0;}
inline double iLow(const string& s,int,int shift){auto& v=mock.symbols.at(s);return shift>=1&&shift<=int(v.candles.size())?v.candles.at(shift-1).low:0;}
inline int Bars(const string& s,int){return mock.symbols.at(s).bars;}
inline int OrdersTotal(){return mock.pending;}
inline int PositionsTotal(){return int(mock.positions.size());}
inline MockPosition* Position(ulong ticket){for(auto& p:mock.positions)if(p.ticket==ticket)return &p;return nullptr;}
inline ulong PositionGetTicket(int i){if(i<0||i>=PositionsTotal())return 0;return mock.selected=mock.positions[i].ticket;}
inline bool PositionSelectByTicket(ulong t){if(!Position(t))return false;mock.selected=t;return true;}
inline string PositionGetString(int){return Position(mock.selected)->symbol;}
inline long PositionGetInteger(int k){auto p=Position(mock.selected);return k==POSITION_MAGIC?long(p->magic):p->type;}
inline double PositionGetDouble(int k){
 auto p=Position(mock.selected);
 switch(k){case POSITION_SL:return p->sl;case POSITION_TP:return p->tp;case POSITION_VOLUME:return p->volume;case POSITION_PRICE_OPEN:return p->entry;default:return 0;}
}
inline bool OrderCalcProfit(int type,const string& symbol,double vol,double open,double close,double& out){
 auto& s=mock.symbols.at(symbol);if(!s.profitOk)return false;
 out=(type==ORDER_TYPE_BUY?close-open:open-close)*s.contract*vol;return true;
}
inline bool OrderCalcMargin(int,const string& symbol,double vol,double,double& out){
 auto& s=mock.symbols.at(symbol);if(!s.marginOk)return false;out=s.margin*vol;return true;
}
inline const char* formatArg(const string& s){return s.c_str();}
template<class T> T formatArg(T arg){return arg;}
template<class... Args> string StringFormat(string fmt,Args... args){
 // MQL uses %I64d; Linux long is the same width in this harness.
 auto p=fmt.find("%I64d");if(p!=string::npos)fmt.replace(p,5,"%ld");
 char b[2048];std::snprintf(b,sizeof(b),fmt.c_str(),formatArg(args)...);return b;
}
class CTrade {
 ulong magic_=0;uint ret_=0;
 bool entry(int side,double volume,const string& symbol,double entry,double sl,double tp){
  mock.entries++;ret_=mock.entryRetcode;
  if(ret_==TRADE_RETCODE_DONE||ret_==TRADE_RETCODE_DONE_PARTIAL){
    if(!mock.hideEntry)mock.positions.push_back({mock.nextTicket++,magic_,symbol,side,volume,entry+mock.fillOffset,mock.omitStop?0:sl,tp});
  }
  return true;
 }
public:
 void SetExpertMagicNumber(ulong m){magic_=m;} void SetDeviationInPoints(uint){} void SetAsyncMode(bool){}
 bool SetTypeFillingBySymbol(const string& s){return mock.symbols.at(s).fillOk;}
 uint ResultRetcode(){return ret_;}
 string ResultRetcodeDescription(){return "Synthetic response";}
 bool Buy(double v,const string& s,double e,double sl,double tp,const string&){return entry(ORDER_TYPE_BUY,v,s,e,sl,tp);}
 bool Sell(double v,const string& s,double e,double sl,double tp,const string&){return entry(ORDER_TYPE_SELL,v,s,e,sl,tp);}
 bool PositionClose(ulong t,uint){mock.closes++;ret_=mock.closeRetcode;
   if(ret_==TRADE_RETCODE_DONE)mock.positions.erase(std::remove_if(mock.positions.begin(),mock.positions.end(),[&](auto& p){return p.ticket==t;}),mock.positions.end());
   return true;
 }
 bool PositionModify(ulong t,double sl,double tp){mock.modifies++;ret_=mock.modifyRetcode;
   if(ret_==TRADE_RETCODE_DONE){auto p=Position(t);if(p){p->sl=sl;p->tp=tp;}}return true;
 }
};
