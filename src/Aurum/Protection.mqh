// Entry is the actual execution price. SL triggers on the opposite quote.
// Account for estimated round-trip fee, remaining adverse swap and closing slip.
double BreakEvenDistance()
{
   double tick=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE),money;
   ENUM_ORDER_TYPE kind=(active.side>0?ORDER_TYPE_BUY:ORDER_TYPE_SELL);
   if(!Positive(tick) || !OrderCalcProfit(kind,_Symbol,active.lots,active.entry,
       active.entry+active.side*tick,money) || !Positive(money)) return -1;
   double fees=active.lots*RoundTripFeePerLot+MathMax(0.0,-PositionGetDouble(POSITION_SWAP));
   return SlipUSD+fees*tick/money;
}
double LockDistance(double move,double distance,double be)
{
   return (move>=1.5*distance?MathMax(be,move-0.75*distance):be);
}
void Protect(double px,double move)
{
   if(!Laboratory() || !Selected() || move<active.distance) return;
   double be=BreakEvenDistance();
   if(!MathIsValidNumber(be) || be<0) { Halt("invalid exit cost"); return; }
   double lock=LockDistance(move,active.distance,be);
   double proposed=Grid(active.entry+active.side*lock,active.side);
   if(active.side*(proposed-active.stop)>_Point/2)
   {
      if(!StopsValid(px,active.side,proposed,active.target)) return;
      ResetLastError();
      bool sent=broker.PositionModify(active.ticket,proposed,active.target);
      if(!Confirm(sent,"tighten",false)) return;
      active.stop=proposed;
      if(!Intact()) { Halt("stop confirmation failed"); return; }
   }
   if(Model!=Partial || active.scaled) return;
   double cut=FloorVolume(active.lots/2);
   double minimum=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   if(!Positive(minimum) || cut<minimum || active.lots-cut<minimum-1e-10) return;
   active.scaled=true;
   ResetLastError();
   bool reduced=broker.PositionClosePartial(active.ticket,cut);
   if(!Confirm(reduced,"scale_out",true)) return;
   active.lots=NormalizeDouble(active.lots-cut,8);
   if(!Intact()) Halt("partial mismatch");
}
