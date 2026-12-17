// Deterministic, offline substitutes for the MT5 calls used by Aurum.
// No data connection, no threading, one dedicated account. Linux LP64 only.
#pragma once
#include <algorithm>
#include <cassert>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <fstream>
#include <iostream>
#include <iomanip>
#include <string>
#include <vector>
using string=std::string;
using datetime=long;
static_assert(sizeof(datetime)==8 && sizeof(ulong)==8);
enum ENUM_ORDER_TYPE {ORDER_TYPE_BUY,ORDER_TYPE_SELL};
enum Field {
   MQL_TESTER,MQL_OPTIMIZATION,ACCOUNT_CURRENCY,ACCOUNT_MARGIN_MODE,ACCOUNT_EQUITY,
   ACCOUNT_BALANCE,ACCOUNT_MARGIN_FREE,ACCOUNT_MARGIN,ACCOUNT_MARGIN_MODE_RETAIL_HEDGING,
   SYMBOL_CURRENCY_BASE,SYMBOL_CURRENCY_PROFIT,SYMBOL_ORDER_MODE,SYMBOL_TRADE_MODE,
   SYMBOL_TRADE_MODE_FULL,SYMBOL_TRADE_TICK_SIZE,SYMBOL_VOLUME_MIN,SYMBOL_VOLUME_MAX,
   SYMBOL_VOLUME_LIMIT,SYMBOL_VOLUME_STEP,SYMBOL_TRADE_STOPS_LEVEL,SYMBOL_TRADE_FREEZE_LEVEL,
   SYMBOL_CHART_MODE,SYMBOL_CHART_MODE_BID,POSITION_SYMBOL,POSITION_TYPE,POSITION_PRICE_OPEN,
   POSITION_MAGIC,POSITION_IDENTIFIER,POSITION_VOLUME,POSITION_SL,POSITION_TP,POSITION_SWAP,
   POSITION_TYPE_BUY,POSITION_TYPE_SELL,ORDER_MAGIC,ORDER_SYMBOL,TRADE_TRANSACTION_REQUEST,
   TRADE_TRANSACTION_DEAL_ADD
};
constexpr int INIT_SUCCEEDED=0,INIT_FAILED=1,INIT_PARAMETERS_INCORRECT=2;
constexpr int PERIOD_M5=5,PERIOD_H1=60,SYMBOL_ORDER_MARKET=1,SYMBOL_ORDER_SL=16,SYMBOL_ORDER_TP=32;
constexpr int TRADE_RETCODE_DONE=10009,INVALID_HANDLE=-1,TIME_DATE=1,TIME_SECONDS=4;
constexpr int FILE_WRITE=2,FILE_CSV=8,FILE_ANSI=32;
struct MqlTradeTransaction {int type; string symbol; ulong deal; double volume,price;};
struct MqlTradeRequest {ulong magic;string symbol;};
struct MqlTradeResult {uint retcode;};
struct MqlRates {datetime time; double open,high,low,close;};
struct MqlTick {datetime time; double bid,ask; long time_msc;};

string baseAsset="XAU";
string _Symbol="XAUUSD.test";
int _Period=5,_Digits=3;
double _Point=.001;
bool tester=true,hedge=true,tradeable=true,calcError=false,foreign=false,breakH1=false;
bool failed=false,lost=false,shortFill=false,badStop=false,deleteError=false,closeError=false;
int sends=0,closed=0,mods=0,partials=0,stops=0,targets=0,pending=0;
ulong magicNumber=0,position=0;
int dir=0;
double balance=100000,fill=0,sizeLots=0,slPrice=0,tpPrice=0,swapFee=0,fee=7,slip=.05;
double minLot=.01,stepLot=.01,tickSize=.001,maxLot=100,limitLot=0;
long freeze=0,stoplevel=0;
MqlTick quote={};
std::vector<MqlRates> bars;
long cursor=0;
string lastReason;
double worstDD=0,accountHigh=100000,largestLot=0;
std::ofstream traceFile;
template<class A,class B> double MathMin(A a,B b){return std::min(double(a),double(b));}
template<class A,class B> double MathMax(A a,B b){return std::max(double(a),double(b));}
double MathAbs(double a){return std::abs(a);}
double MathCeil(double a){return std::ceil(a);}
double MathFloor(double a){return std::floor(a);}
double MathSqrt(double a){return std::sqrt(a);}
bool MathIsValidNumber(double a){return std::isfinite(a);}
double NormalizeDouble(double a,int digits){double k=std::pow(10,digits);return std::round(a*k)/k;}
int StringFind(string s,string x){auto i=s.find(x);return i==string::npos?-1:int(i);}
void StringToUpper(string &s){for(char &c:s)c=std::toupper(c);}
string TimeToString(long t,int){return std::to_string(t);}
string EnumToString(int code){return std::to_string(code);}
template<class... Args> string StringFormat(string format,Args...){return format;}
void PrintFormat(string,string,string,string action,string detail){lastReason=action+" "+detail;}
void ResetLastError(){}
int GetLastError(){return 0;}
int FileOpen(string,int,char){return traceFile.is_open()?1:INVALID_HANDLE;}
void FileClose(int){traceFile.close();}
template<class T,class... Args> int FileWrite(int,T x,Args... args){
   traceFile<<std::setprecision(17)<<x; ((traceFile<<','<<args),...); traceFile<<'\n';
   return traceFile.good()?1:0;
}
template<class T,size_t N> int ArraySize(const T(&)[N]){return int(N);}
long MQLInfoInteger(int field){return field==MQL_TESTER && tester;}
datetime TimeCurrent(){return quote.time;}
long iTime(string,int,int){return quote.time/300*300;}
bool SymbolInfoTick(string,MqlTick &q){q=quote;return true;}
int CopyRates(string,int period,int shift,int n,MqlRates *out)
{
   assert(shift==1);
   if(period==PERIOD_M5){
      assert(n<=107);
      if(cursor<n)return -1;
      std::copy_n(bars.data()+cursor-n,n,out);return n;
   }
   assert(period==PERIOD_H1 && n==8);
   long end=cursor-(quote.time%3600)/300;
   if(end<96)return -1;
   for(int j=0;j<8;j++){
      long first=end-96+12*j;
      out[j]=bars[first];
      for(long i=first+1;i<first+12;i++){
         out[j].low=std::min(out[j].low,bars[i].low);
         out[j].high=std::max(out[j].high,bars[i].high);
         out[j].close=bars[i].close;
      }
   }
   if(breakH1)out[7].time+=3600;
   return n;
}
long SymbolInfoInteger(string,int f){
   switch(f){
      case SYMBOL_ORDER_MODE:return 49;
      case SYMBOL_TRADE_MODE:return tradeable?SYMBOL_TRADE_MODE_FULL:0;
      case SYMBOL_CHART_MODE:return SYMBOL_CHART_MODE_BID;
      case SYMBOL_TRADE_STOPS_LEVEL:return stoplevel;
      case SYMBOL_TRADE_FREEZE_LEVEL:return freeze;
      default:std::abort();
   }
}
string SymbolInfoString(string,int f){return f==SYMBOL_CURRENCY_BASE?baseAsset:"USD";}
double SymbolInfoDouble(string,int f){
   switch(f){
      case SYMBOL_TRADE_TICK_SIZE:return tickSize;
      case SYMBOL_VOLUME_MIN:return minLot;
      case SYMBOL_VOLUME_STEP:return stepLot;
      case SYMBOL_VOLUME_MAX:return maxLot;
      case SYMBOL_VOLUME_LIMIT:return limitLot;
      default:std::abort();
   }
}
bool OrderCalcProfit(ENUM_ORDER_TYPE type,string,double lots,double start,double end,double &value){
   value=(type==ORDER_TYPE_BUY?1:-1)*(end-start)*100*lots;
   return !calcError;
}
bool OrderCalcMargin(ENUM_ORDER_TYPE,string,double lots,double price,double &value){
   value=lots*price*100/30;return !calcError;
}
double closePrice(){return dir>0?quote.bid:quote.ask;}
double equity(){return balance+(position?dir*(closePrice()-fill)*sizeLots*100+swapFee:0);}
string AccountInfoString(int){return "USD";}
long AccountInfoInteger(int){return hedge?ACCOUNT_MARGIN_MODE_RETAIL_HEDGING:0;}
double AccountInfoDouble(int field){
   double margin=fill*sizeLots*100/30;
   switch(field){
      case ACCOUNT_BALANCE:return balance;
      case ACCOUNT_EQUITY:return equity();
      case ACCOUNT_MARGIN:return margin;
      case ACCOUNT_MARGIN_FREE:return equity()-margin;
      default:std::abort();
   }
}
int PositionsTotal(){return position?1:0;}
int OrdersTotal(){return pending;}
ulong OrderGetTicket(int){return pending?99:0;}
string OrderGetString(int){return _Symbol;}
long OrderGetInteger(int){return foreign?111:magicNumber;}
ulong PositionGetTicket(int){return position;}
bool PositionSelectByTicket(ulong t){return t!=0 && t==position;}
string PositionGetString(int){return _Symbol;}
long PositionGetInteger(int f){
   if(f==POSITION_TYPE)return dir==1?POSITION_TYPE_BUY:POSITION_TYPE_SELL;
   if(f==POSITION_MAGIC)return foreign?111:magicNumber;
   if(f==POSITION_IDENTIFIER)return position+500;
   std::abort();
}
double PositionGetDouble(int f){
   switch(f){
      case POSITION_PRICE_OPEN:return fill;
      case POSITION_VOLUME:return sizeLots;
      case POSITION_SL:return slPrice;
      case POSITION_TP:return tpPrice;
      case POSITION_SWAP:return swapFee;
      default:std::abort();
   }
}
void settle(double lots,double price){
   balance+=lots*(dir*(price-fill)*100-fee/2);
   sizeLots-=lots;
   if(sizeLots<1e-9){sizeLots=0;position=0;closed++;}
}
void mark(){
   accountHigh=std::max(accountHigh,equity());
   worstDD=std::max(worstDD,1-equity()/accountHigh);
}
void server(){
   if(position){
      double px=closePrice();
      if(dir*(px-slPrice)<=0){stops++;settle(sizeLots,px-dir*slip);}
      else if(dir*(px-tpPrice)>=0){targets++;settle(sizeLots,tpPrice-dir*slip);}
   }
   mark();
}
class CTrade {
   uint code=0;
   bool open(int side,double lots,double px,double sl,double tp){
      assert(tester && !position && !pending && lots>=minLot && lots<=maxLot);
      sends++;
      if(failed){code=10006;return false;}
      code=shortFill?10010:TRADE_RETCODE_DONE;
      position=100+sends; dir=side; sizeLots=shortFill?lots/2:lots;
      largestLot=std::max(largestLot,sizeLots);
      fill=px+side*slip;
      balance-=sizeLots*fee/2;
      slPrice=badStop?0:sl;tpPrice=tp;
      return true;
   }
public:
   void SetExpertMagicNumber(ulong m){magicNumber=m;}
   void SetAsyncMode(bool value){assert(!value);}
   void SetDeviationInPoints(ulong){}
   bool SetTypeFillingBySymbol(string){return true;}
   bool Buy(double v,string,double x,double sl,double tp,string){return open(1,v,x,sl,tp);}
   bool Sell(double v,string,double x,double sl,double tp,string){return open(-1,v,x,sl,tp);}
   bool PositionClose(ulong t){
      assert(tester && t==position && !foreign);
      if(closeError){code=10006;return false;}
      settle(sizeLots,closePrice()-dir*slip);code=TRADE_RETCODE_DONE;return true;
   }
   bool PositionClosePartial(ulong t,double v){
      assert(tester && t==position && !foreign && v<sizeLots);
      settle(v,closePrice()-dir*slip);partials++;code=TRADE_RETCODE_DONE;return true;
   }
   bool PositionModify(ulong t,double sl,double tp){
      assert(tester && t==position && !foreign && dir*(sl-slPrice)>0 && tp==tpPrice);
      slPrice=sl;mods++;code=TRADE_RETCODE_DONE;return true;
   }
   bool OrderDelete(ulong){
      assert(tester && !foreign);
      if(deleteError){code=10006;return false;}
      pending=0;code=TRADE_RETCODE_DONE;return true;
   }
   uint ResultRetcode(){return code;}
   ulong ResultDeal(){return lost?0:900;}
   string ResultRetcodeDescription(){return std::to_string(code);}
};
void PrintFormat(string,int){}
void PrintFormat(string,int,int){}
