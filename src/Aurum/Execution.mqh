#include <Trade\Trade.mqh>
CTrade broker;
double initialDistance=0,balanceAtEntry=0;
datetime opened=0;
int originalRegime=0;
bool scaled=false,tracking=false;
ulong ticket=0;
bool Own()
{
   return ticket>0 && PositionSelectByTicket(ticket) &&
      PositionGetString(POSITION_SYMBOL)==_Symbol && (ulong)PositionGetInteger(POSITION_MAGIC)==Magic;
}
bool Filled(bool sent,string label)
{
   uint code=broker.ResultRetcode();
   Log(label,StringFormat("sent=%d ret=%u %s",(int)sent,code,broker.ResultRetcodeDescription()));
   if(!sent || code!=TRADE_RETCODE_DONE) { Halt("unconfirmed execution"); return false; }
   return true;
}
void Flatten(string why)
{
   if(!Laboratory() || !Own()) return;
   Filled(broker.PositionClose(ticket),why);
}
bool StopsValid(double exitQuote,int side,double stop,double target)
{
   double gap=_Point*MathMax(SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL),
                              SymbolInfoInteger(_Symbol,SYMBOL_TRADE_FREEZE_LEVEL));
   return stop>0 && target>0 && side*(exitQuote-stop)>gap && side*(target-exitQuote)>gap;
}
void Enter(MqlTick &q,Context &c,datetime bar)
{
   if(!Laboratory() || halted || !c.normal || c.signal==0 || Blocked(bar) || !Window(bar)) return;
   double spread=q.ask-q.bid;
   if(spread>MathMin(MaxSpread,0.30*c.atr) || q.time-bar>MaxDelaySeconds || q.time<bar) return;
   int side=c.signal;
   double px=(side>0?q.ask:q.bid),other=(side>0?q.bid:q.ask);
   double d=2*c.atr;
   double mult=((Model==Managed || Model==Partial) && c.regime==2?1.25:2.0);
   double sl=Grid(px-side*d,-side),tp=Grid(px+side*mult*d,side);
   if(!StopsValid(other,side,sl,tp)) return;
   double lots=Size(c,px,sl,spread);
   if(lots<=0) return;
   balanceAtEntry=AccountInfoDouble(ACCOUNT_BALANCE);
   bool sent=(side>0?broker.Buy(lots,_Symbol,px,sl,tp,"Aurum lab"):
                      broker.Sell(lots,_Symbol,px,sl,tp,"Aurum lab"));
   bool ok=Filled(sent,"enter");
   // A partial fill may leave exposure even on a rejected confirmation.
   if(!PositionSelect(_Symbol)) { Halt("no synchronized position"); return; }
   ticket=(ulong)PositionGetInteger(POSITION_TICKET);
   if(!Own()) { Halt("unexpected ticket"); return; }
   initialDistance=side*(PositionGetDouble(POSITION_PRICE_OPEN)-sl);
   originalRegime=c.regime;
   tracking=true; scaled=false; today++; opened=bar;
   if(!ok || initialDistance<=0 || initialDistance>MathAbs(px-sl)+SlipUSD+_Point/2 ||
      MathAbs(PositionGetDouble(POSITION_VOLUME)-lots)>1e-8 ||
      MathAbs(PositionGetDouble(POSITION_SL)-sl)>_Point/2 ||
      MathAbs(PositionGetDouble(POSITION_TP)-tp)>_Point/2)
   {
      Halt("fill or protection mismatch");
      Flatten("emergency");
   }
}
void Reconcile()
{
   if(tracking && !Own() && PositionsTotal()==0)
   {
      closedNet[outcomes%40]=AccountInfoDouble(ACCOUNT_BALANCE)-balanceAtEntry;
      outcomes++;
      tracking=false;
      ticket=0;
      Log("closed",DoubleToString(closedNet[(outcomes-1)%40],2));
   }
}
