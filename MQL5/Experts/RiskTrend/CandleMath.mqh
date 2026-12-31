#ifndef RISK_TREND_CANDLE_MQH
#define RISK_TREND_CANDLE_MQH
#include "RiskMath.mqh"
// Price-shape approximations, not copies of the channel's private indicators.
enum RTCandleMode { RT_CANDLE_OFF=0, RT_CANDLE_NO_DOJI=1, RT_CANDLE_DIRECTIONAL=2, RT_CANDLE_THREE_METHODS=3 };
enum RTMacroMode { RT_MACRO_OFF=0, RT_MACRO_SAME=1, RT_MACRO_INVERSE=2 };
struct RTOHLC { double open,high,low,close; };
struct RTFiveCandles { RTOHLC b[5]; }; // newest closed bar first.
bool RTValidCandleMode(const RTCandleMode m)
{ return m==RT_CANDLE_OFF || m==RT_CANDLE_NO_DOJI || m==RT_CANDLE_DIRECTIONAL || m==RT_CANDLE_THREE_METHODS; }
bool RTValidMacroMode(const RTMacroMode m)
{ return m==RT_MACRO_OFF || m==RT_MACRO_SAME || m==RT_MACRO_INVERSE; }
bool RTMacroPass(const RTMacroMode m,const int signal,const int regime)
{
   if(m==RT_MACRO_OFF) return true;
   if((signal!=1 && signal!=-1) || (regime!=1 && regime!=-1)) return false;
   return (m==RT_MACRO_SAME && signal==regime) || (m==RT_MACRO_INVERSE && signal==-regime);
}
bool RTValidOHLC(const RTOHLC &b)
{ return b.low>0 && b.high>=b.low && b.open>=b.low && b.open<=b.high && b.close>=b.low && b.close<=b.high; }
bool RTDoji(const RTOHLC &b)
{
   double body=RTMax(b.open,b.close)-RTMin(b.open,b.close), range=b.high-b.low;
   return range<=0 || body<=0.10*range;
}
bool RTStrongCandle(const RTOHLC &b,const int side)
{
   double signedBody=side*(b.close-b.open), range=b.high-b.low;
   return range>0 && signedBody>=0.5*range;
}
bool RTWickCandle(const RTOHLC &b,const int side)
{
   if(RTDoji(b) || side*(b.close-b.open)<=0) return false;
   double body=RTMax(b.open,b.close)-RTMin(b.open,b.close);
   double upper=b.high-RTMax(b.open,b.close), lower=RTMin(b.open,b.close)-b.low;
   return (lower>=2*body && upper<=0.5*body) || (upper>=2*body && lower<=0.5*body);
}
bool RTThreeMethods(const RTFiveCandles &w,const int side)
{
   if(!RTStrongCandle(w.b[4],side) || !RTStrongCandle(w.b[0],side)) return false;
   double firstBody=side*(w.b[4].close-w.b[4].open);
   for(int i=1;i<=3;i++)
   {
      if(w.b[i].high>w.b[4].high || w.b[i].low<w.b[4].low ||
         side*(w.b[i].close-w.b[i].open)>0 ||
         -side*(w.b[i].close-w.b[i].open)>=firstBody*0.5) return false;
   }
   return side>0?w.b[0].close>w.b[4].high:w.b[0].close<w.b[4].low;
}
bool RTCandlePass(const RTFiveCandles &w,const RTCandleMode mode,const int side)
{
   if(mode==RT_CANDLE_OFF) return true;
   if(!RTValidCandleMode(mode) || (side!=1&&side!=-1)) return false;
   for(int i=0;i<5;i++) if(!RTValidOHLC(w.b[i])) return false;
   if(RTDoji(w.b[0])) return false;
   if(mode==RT_CANDLE_NO_DOJI) return true;
   if(mode==RT_CANDLE_THREE_METHODS) return RTThreeMethods(w,side);
   return RTStrongCandle(w.b[0],side) || RTWickCandle(w.b[0],side);
}
#endif
