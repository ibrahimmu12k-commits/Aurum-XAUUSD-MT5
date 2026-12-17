#property strict
#property version "1.00"
#property description "XAUUSD research laboratory. Tester only. No approved edge."
#include "Aurum/Config.mqh"
#include "Aurum/Market.mqh"
#include "Aurum/News.mqh"
#include "Aurum/Risk.mqh"
#include "Aurum/Execution.mqh"
#include "Aurum/Exit.mqh"

datetime seen=0;
long lastQuote=0;

int OnInit()
{
   if(!Laboratory() || !ValidInputs()) return INIT_PARAMETERS_INCORRECT;
   if(Model==Partial && AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
      return INIT_PARAMETERS_INCORRECT;
   if(PositionsTotal()!=0 || OrdersTotal()!=0) return INIT_FAILED;
   broker.SetExpertMagicNumber(Magic);
   broker.SetAsyncMode(false);
   broker.SetDeviationInPoints((ulong)MathFloor(SlipUSD/_Point));
   if(!broker.SetTypeFillingBySymbol(_Symbol)) return INIT_FAILED;
   peak=AccountInfoDouble(ACCOUNT_EQUITY);
   Log("TESTER ONLY",EnumToString(Model));
   return INIT_SUCCEEDED;
}

void OnTick()
{
   if(!Laboratory()) return;
   MqlTick q;
   if(!SymbolInfoTick(_Symbol,q) || q.bid<=0 || q.ask<=q.bid ||
      !MathIsValidNumber(q.ask) || !MathIsValidNumber(q.bid) ||
      q.time_msc<lastQuote || MathAbs(TimeCurrent()-q.time)>MaxDelaySeconds)
   { Halt("invalid or stale quote"); return; }
   lastQuote=q.time_msc;
   datetime bar=iTime(_Symbol,PERIOD_M5,0);
   bool fresh=bar>seen;
   if(fresh) seen=bar;
   bool wasOpen=tracking;
   Reconcile();
   if(OrdersTotal()!=0 || PositionsTotal()>(Own()?1:0)) Halt("external or unresolved exposure");
   if(!Safe(q.time)) { Flatten("safety"); return; }
   if(bar<=0 || bar>q.time || bar<seen || q.time-bar>=300)
   { Halt("bar clock mismatch"); Flatten("bad time"); return; }
   if(Own()) { Manage(q,bar,fresh); return; }
   if(wasOpen || !fresh || Model==Flat || today>=MaxTradesDay || !Window(bar)) return;
   Context c;
   if(Analyze(bar,c)) Enter(q,c,bar);
}
