struct Plan
{
   int side;
   double px,sl,tp,lots,risk;
};
double RiskBudget(double eq,double balance,double fraction)
{
   double budget=MathMin(eq,balance)*fraction;
   // Keep five percent of each loss allowance in reserve.
   budget=MathMin(budget,eq-dayStart*(1-0.95*DayLossPct/100));
   budget=MathMin(budget,eq-weekStart*(1-0.95*WeekLossPct/100));
   return MathMin(budget,eq-peak*(1-0.95*DrawdownPct/100));
}
bool Estimate(const Plan &p,double lots,double &risk,double &margin)
{
   ENUM_ORDER_TYPE kind=(p.side>0?ORDER_TYPE_BUY:ORDER_TYPE_SELL);
   double pnl=0;
   if(!OrderCalcProfit(kind,_Symbol,lots,p.px+p.side*SlipUSD,p.sl-p.side*SlipUSD,pnl)
      || !MathIsValidNumber(pnl) || pnl>=0 ||
      !OrderCalcMargin(kind,_Symbol,lots,p.px+SlipUSD,margin) || !Positive(margin)) return false;
   risk=-pnl+lots*RoundTripFeePerLot;
   return Positive(risk);
}
bool Size(const Context &c,datetime bar,double spread,Plan &p)
{
   double eq=AccountInfoDouble(ACCOUNT_EQUITY),bal=AccountInfoDouble(ACCOUNT_BALANCE);
   double freeMargin=AccountInfoDouble(ACCOUNT_MARGIN_FREE);
   if(!Positive(eq) || !Positive(bal) || !Positive(freeMargin)) return false;
   double budget=RiskBudget(eq,bal,Fraction(c,bar,eq,peak,spread));
   // Leave headroom for the immediate mark to the opposite side and costs.
   double stressed=eq-budget;
   double capacity=MathMin(MathMin(stressed*MarginCapPct/100,stressed*100/MinMarginLevel),freeMargin*0.9);
   double minLot=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   double cap=MathMin(MaxLots,SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX));
   double limit=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_LIMIT);
   if(limit>0) cap=MathMin(cap,limit);
   if(!Positive(budget) || !Positive(capacity) || !Positive(minLot) || cap<minLot) return false;
   double risk,margin;
   if(!Estimate(p,minLot,risk,margin)) return false;
   cap=MathMin(cap,minLot*MathMin(budget/risk,capacity/margin));
   double lots=FloorVolume(cap);
   // Nonlinear margin or a tier change must not invalidate either budget.
   if(lots<minLot || lots>cap+1e-10 || !Estimate(p,lots,risk,margin) ||
      risk>budget+1e-8 || margin>capacity+1e-8) return false;
   p.risk=risk;
   p.lots=lots;
   return true;
}
