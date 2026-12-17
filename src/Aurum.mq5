#property strict
#property version "2.00"
#property description "Aurum XAUUSD development laboratory. MT5 Strategy Tester only."
#include "Aurum\Config.mqh"
#include "Aurum\Journal.mqh"
#include "Aurum\Market.mqh"
#include "Aurum\Regime.mqh"
#include "Aurum\Strategy.mqh"
#include "Aurum\News.mqh"
#include "Aurum\Priors.mqh"
#include "Aurum\Allocation.mqh"
#include "Aurum\Safety.mqh"
#include "Aurum\Risk.mqh"
#include "Aurum\Entry.mqh"
#include "Aurum\Execution.mqh"
#include "Aurum\Protection.mqh"
#include "Aurum\Exit.mqh"

datetime seen=0;
long lastQuote=0;
bool started=false;

int OnInit()
{
   if(!Laboratory() || !ValidInputs()) return INIT_PARAMETERS_INCORRECT;
   if(Model==Partial && AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
      return INIT_PARAMETERS_INCORRECT;
   if(PositionsTotal()!=0 || OrdersTotal()!=0 || started) return INIT_FAILED;
   broker.SetExpertMagicNumber(Magic);
   broker.SetAsyncMode(false);
   broker.SetDeviationInPoints((ulong)MathFloor(SlipUSD/_Point));
   if(!broker.SetTypeFillingBySymbol(_Symbol)) return INIT_FAILED;
   peak=AccountInfoDouble(ACCOUNT_EQUITY);
   if(!Positive(peak) || !StartTrace()) return INIT_FAILED;
   started=true;
   Log("TESTER ONLY",EnumToString(Model));
   return INIT_SUCCEEDED;
}
void OnTradeTransaction(const MqlTradeTransaction &trans,const MqlTradeRequest &request,
                        const MqlTradeResult &result)
{
   if(!started || !Laboratory()) return;
   if(trans.type==TRADE_TRANSACTION_REQUEST && request.magic==Magic && request.symbol==_Symbol)
   {
      if(result.retcode!=TRADE_RETCODE_DONE)
         Halt(StringFormat("request retcode=%u",result.retcode));
   }
   if(trans.type==TRADE_TRANSACTION_DEAL_ADD && trans.symbol==_Symbol)
      Log("deal",StringFormat("id=%I64u volume=%.8f price=%.8f",trans.deal,trans.volume,trans.price));
}
void OnTick()
{
   if(!started || !Laboratory()) return;
   MqlTick q;
   if(!SymbolInfoTick(_Symbol,q) || !QuoteValid(q,lastQuote))
   { Halt("invalid, stale or reversed quote"); return; }
   if(!Development(q.time)) { Halt("outside development period"); Emergency(q.time_msc); return; }
   bool silence=(lastQuote>0 && q.time_msc-lastQuote>300000);
   lastQuote=q.time_msc;
   bool wasOpen=active.ticket>0;
   Reconcile();
   if(!Safe(q.time)) { Emergency(q.time_msc); return; }
   datetime bar=iTime(_Symbol,PERIOD_M5,0);
   if(bar<=0 || bar%300!=0 || bar>q.time || bar<seen || q.time-bar>=300)
   { Halt("bar clock mismatch"); Emergency(q.time_msc); return; }
   bool fresh=bar>seen;
   bool gap=silence || (seen!=0 && bar-seen>300);
   if(fresh) seen=bar;
   if(active.ticket>0)
   {
      Manage(q,bar,fresh,gap);
      if(halted) Emergency(q.time_msc);
      return;
   }
   if(wasOpen || !fresh || Model==Flat || !Window(bar)) return;
   Context c;
   if(!Analyze(bar,c))
   {
      if(TraceDecisions) Log("skip","unsynchronized or incomplete history");
      return;
   }
   Plan p={};
   string decision=Prepare(q,c,bar,p);
   if(!Trace(bar,q,c,p,decision)) { Halt("trace write failure"); return; }
   if(decision!="ready") return;
   Enter(p,c,bar);
   if(!Safe(q.time)) Emergency(q.time_msc);
}
void OnDeinit(const int reason)
{
   if(started && Laboratory())
   {
      Reconcile();
      Log("end",StringFormat("reason=%d halted=%d open=%d closed=%d peak=%.2f",
          reason,(int)halted,PositionsTotal(),historyAll.used,peak));
   }
   EndTrace();
}
