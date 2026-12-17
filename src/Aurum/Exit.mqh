// Actual opening price already embeds the opening side of the spread.
// Stop triggers on the executable opposite quote. Reserve the adverse exit slip.
double BreakEvenDistance(int side,double entry)
{
   double lots=PositionGetDouble(POSITION_VOLUME);
   double tick=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE),money;
   ENUM_ORDER_TYPE type=(side>0?ORDER_TYPE_BUY:ORDER_TYPE_SELL);
   if(!OrderCalcProfit(type,_Symbol,lots,entry,entry+side*tick,money) || money<=0) return -1;
   double fees=lots*RoundTripFeePerLot+MathMax(0,-PositionGetDouble(POSITION_SWAP));
   return SlipUSD+fees*tick/money;
}
void Manage(MqlTick &q,datetime bar,bool fresh)
{
   if(!Laboratory() || !Own()) return;
   int side=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY?1:-1);
   double px=(side>0?q.bid:q.ask),entry=PositionGetDouble(POSITION_PRICE_OPEN);
   double move=side*(px-entry),d=initialDistance;
   double sl=PositionGetDouble(POSITION_SL),tp=PositionGetDouble(POSITION_TP);
   if(sl<=0 || tp<=0 || d<=0) { Halt("no protective order"); Flatten("unprotected"); return; }
   if(q.time-opened>=3600) { Flatten("time"); return; }
   if(Model!=Managed && Model!=Partial) return;
   if(fresh)
   {
      Context c;
      if(!Analyze(bar,c) || !c.normal || c.regime!=originalRegime)
      { Flatten("regime or history"); return; }
      if(side*c.delta < -c.atr && move<0.5*d) { Flatten("weakness"); return; }
   }
   if((!fresh && !TickProtection) || move<d) return;
   double be=BreakEvenDistance(side,entry);
   if(be<0) { Halt("invalid costs"); Flatten("cost error"); return; }
   double lock=(move>=1.5*d?MathMax(be,move-0.75*d):be);
   double proposed=Grid(entry+side*lock,side);
   if(side*(proposed-sl)>_Point/2 && StopsValid(px,side,proposed,tp))
   {
      if(!Filled(broker.PositionModify(ticket,proposed,tp),"tighten") ||
         !Own() || side*(PositionGetDouble(POSITION_SL)-proposed)<-_Point/2)
      { Halt("stop change failed"); Flatten("emergency"); return; }
   }
   if(Model==Partial && !scaled)
   {
      double lots=PositionGetDouble(POSITION_VOLUME),cut=FloorVolume(lots/2);
      double minimum=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
      if(cut>=minimum && lots-cut>=minimum)
      {
         scaled=true;
         if(!Filled(broker.PositionClosePartial(ticket,cut),"scale out") || !Own() ||
            MathAbs(PositionGetDouble(POSITION_VOLUME)-(lots-cut))>1e-8)
         { Halt("scale mismatch"); Flatten("emergency"); }
      }
   }
}
