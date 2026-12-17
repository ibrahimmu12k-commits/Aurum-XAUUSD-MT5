#include <Trade\Trade.mqh>
CTrade broker;
struct Exposure
{
   ulong ticket;
   long identifier;
   datetime bar;
   int regime,side;
   double entry,distance,balance,planned,stop,target,lots;
   bool scaled;
};
Exposure active;
long nextEmergency=0;
bool Own()
{
   return PositionGetString(POSITION_SYMBOL)==_Symbol && (ulong)PositionGetInteger(POSITION_MAGIC)==Magic;
}
bool Selected()
{
   return active.ticket>0 && PositionSelectByTicket(active.ticket) && Own() &&
          PositionGetInteger(POSITION_IDENTIFIER)==active.identifier;
}
bool Confirm(bool sent,string action,bool requireDeal)
{
   uint code=broker.ResultRetcode();
   ulong deal=broker.ResultDeal();
   Log(action,StringFormat("sent=%d code=%u deal=%I64u err=%d %s",(int)sent,code,deal,
                           GetLastError(),broker.ResultRetcodeDescription()));
   if(!sent || code!=TRADE_RETCODE_DONE || (requireDeal && deal==0))
   {
      Halt("unconfirmed execution");
      return false;
   }
   return true;
}
bool CloseTicket(ulong ticket,string why)
{
   if(!Laboratory() || !PositionSelectByTicket(ticket) || !Own()) return false;
   ResetLastError();
   bool sent=broker.PositionClose(ticket);
   if(!Confirm(sent,why,true)) return false;
   if(PositionSelectByTicket(ticket)) { Halt("residual position"); return false; }
   return true;
}
// Only used on a lock. Scan again even when entry acknowledgement was lost.
// Never depend on arrival order of the trade transaction notifications.
void Emergency(long now)
{
   if(!Laboratory() || now<nextEmergency || (PositionsTotal()==0 && OrdersTotal()==0)) return;
   nextEmergency=now+1000;
   for(int i=OrdersTotal()-1;i>=0;i--)
   {
      ulong order=OrderGetTicket(i);
      if(order==0 || OrderGetString(ORDER_SYMBOL)!=_Symbol ||
         (ulong)OrderGetInteger(ORDER_MAGIC)!=Magic) continue;
      ResetLastError();
      bool sent=broker.OrderDelete(order);
      Confirm(sent,"cancel_residual",false);
   }
   for(int j=PositionsTotal()-1;j>=0;j--)
   {
      ulong ticket=PositionGetTicket(j);
      if(ticket>0 && Own()) CloseTicket(ticket,"emergency");
   }
}
bool Intact()
{
   if(!Selected()) return false;
   int side=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY?1:-1);
   double sl=PositionGetDouble(POSITION_SL),tp=PositionGetDouble(POSITION_TP);
   return side==active.side && Positive(sl) && Positive(tp) &&
          MathAbs(PositionGetDouble(POSITION_PRICE_OPEN)-active.entry)<=_Point/2 &&
          MathAbs(PositionGetDouble(POSITION_VOLUME)-active.lots)<1e-8 &&
          MathAbs(sl-active.stop)<=_Point/2 && MathAbs(tp-active.target)<=_Point/2;
}
void Reconcile()
{
   if(OrdersTotal()>0 || PositionsTotal()>1) Halt("unresolved or external exposure");
   if(PositionsTotal()==0 && active.ticket>0)
   {
      double net=AccountInfoDouble(ACCOUNT_BALANCE)-active.balance;
      Record(active.regime,active.side,net,active.planned);
      Log("closed",StringFormat("ticket=%I64u net=%.2f risk=%.2f",active.ticket,net,active.planned));
      active.ticket=0;
   }
   if(PositionsTotal()>0 && !Intact()) Halt("untracked or altered position");
}
void Enter(const Plan &p,const Context &c,datetime bar)
{
   if(!Laboratory() || halted || dayStop || weekStop || KillSwitch || Model==Flat ||
      !Window(bar) || active.ticket!=0 || PositionsTotal()!=0 || OrdersTotal()!=0 ||
      !Positive(p.lots) || !Positive(p.risk) || today>=MaxTradesDay) return;
   double balance=AccountInfoDouble(ACCOUNT_BALANCE);
   Log("plan",StringFormat("side=%d lots=%.8f px=%.8f sl=%.8f tp=%.8f risk=%.2f",
                           p.side,p.lots,p.px,p.sl,p.tp,p.risk));
   ResetLastError();
   bool sent=(p.side>0?broker.Buy(p.lots,_Symbol,p.px,p.sl,p.tp,"Aurum lab"):
                       broker.Sell(p.lots,_Symbol,p.px,p.sl,p.tp,"Aurum lab"));
   if(!Confirm(sent,"entry",true)) return;
   if(OrdersTotal()!=0 || PositionsTotal()!=1) { Halt("entry count mismatch"); return; }
   ulong ticket=PositionGetTicket(0);
   if(ticket==0 || !Own()) { Halt("entry ownership"); return; }
   active.ticket=ticket;
   active.identifier=PositionGetInteger(POSITION_IDENTIFIER);
   active.bar=bar;
   active.side=p.side;
   active.regime=c.regime;
   active.entry=PositionGetDouble(POSITION_PRICE_OPEN);
   active.distance=p.side*(active.entry-p.sl);
   active.balance=balance;
   active.planned=p.risk;
   active.stop=p.sl;
   active.target=p.tp;
   active.lots=p.lots;
   active.scaled=false;
   today++;
   if(active.identifier<=0 || !Positive(active.distance) || !Intact() ||
      p.side*(active.entry-p.px)>SlipUSD+1e-8) Halt("fill or protection mismatch");
}
