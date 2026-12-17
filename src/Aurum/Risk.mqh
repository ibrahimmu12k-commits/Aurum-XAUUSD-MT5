// This laboratory assumes a dedicated test account and exactly one EA.
double peak=0,dayStart=0,weekStart=0;
long dayID=-1,weekID=-1;
int today=0;
bool halted=false,dayStop=false,weekStop=false;
double closedNet[40];
int outcomes=0;
void Halt(string why)
{
   if(!halted) Log("HALT",why);
   halted=true;
}
bool Safe(datetime stamp)
{
   double eq=AccountInfoDouble(ACCOUNT_EQUITY);
   long day=(long)UTC(stamp)/86400,week=(day+3)/7;
   if(day!=dayID) { dayID=day; dayStart=eq; today=0; dayStop=false; }
   if(week!=weekID) { weekID=week; weekStart=eq; weekStop=false; }
   peak=MathMax(peak,eq);
   if(KillSwitch || eq<=0 || eq<=peak*(1-DrawdownPct/100)) Halt("kill or drawdown");
   if(eq<=dayStart*(1-DayLossPct/100)) dayStop=true;
   if(eq<=weekStart*(1-WeekLossPct/100)) weekStop=true;
   if(AccountInfoDouble(ACCOUNT_MARGIN)>0 &&
      (AccountInfoDouble(ACCOUNT_MARGIN_LEVEL)<MinMarginLevel ||
       AccountInfoDouble(ACCOUNT_MARGIN)>eq*MarginCapPct/100)) Halt("unsafe margin");
   return !halted && !dayStop && !weekStop;
}
// Locked at zero. No signal/regime pair passed the development gate.
// A new reviewed release must supply out-of-fold calibration and tail limits.
double Evidence(int regime,int side) { return 0.0; }
double Fraction(Context &c,double eq,double spread)
{
   double ceiling=(Mode==Aggressive?AggressivePct:(Mode==Balanced?BalancedPct:ConservativePct));
   double quality=Evidence(c.regime,c.signal);
   double realized=0;
   for(int i=0;i<40;i++) realized+=closedNet[i];
   if(outcomes<40 || realized<=0 || spread>0.15*c.atr || c.ratio>1.5) quality=0;
   double pct=ConservativePct+(ceiling-ConservativePct)*MathMin(1,MathMax(0,quality));
   if(eq<=peak*(1-DrawdownPct/200)) pct*=0.5;
   if(outcomes>=40 && realized<0) pct*=0.5;
   return pct/100;
}
double Size(Context &c,double entry,double sl,double spread)
{
   if(PositionsTotal()!=0 || OrdersTotal()!=0 || today>=MaxTradesDay) return 0;
   double eq=AccountInfoDouble(ACCOUNT_EQUITY),bal=AccountInfoDouble(ACCOUNT_BALANCE);
   double budget=MathMin(eq,bal)*Fraction(c,eq,spread);
   // Preserve 5% of each loss allowance against stop overshoot.
   budget=MathMin(budget,eq-dayStart*(1-0.95*DayLossPct/100));
   budget=MathMin(budget,eq-weekStart*(1-0.95*WeekLossPct/100));
   budget=MathMin(budget,eq-peak*(1-0.95*DrawdownPct/100));
   if(budget<=0) return 0;
   ENUM_ORDER_TYPE order=(c.signal>0?ORDER_TYPE_BUY:ORDER_TYPE_SELL);
   double loss,margin;
   if(!OrderCalcProfit(order,_Symbol,1,entry+c.signal*SlipUSD,sl-c.signal*SlipUSD,loss)
      || loss>=0 || !OrderCalcMargin(order,_Symbol,1,entry,margin) || margin<=0) return 0;
   double maxMargin=MathMin(eq*MarginCapPct/100,eq*100/MinMarginLevel);
   maxMargin=MathMin(maxMargin,AccountInfoDouble(ACCOUNT_MARGIN_FREE)*0.9);
   double cap=MathMin(MaxLots,SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX));
   double limit=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_LIMIT);
   if(limit>0) cap=MathMin(cap,limit);
   cap=MathMin(cap,MathMin(budget/(-loss+RoundTripFeePerLot),maxMargin/margin));
   double lots=FloorVolume(cap);
   if(lots<SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN) ||
      !OrderCalcMargin(order,_Symbol,lots,entry,margin) || margin>maxMargin ||
      !OrderCalcProfit(order,_Symbol,lots,entry+c.signal*SlipUSD,sl-c.signal*SlipUSD,loss)
      || -loss+lots*RoundTripFeePerLot>budget) return 0;
   return lots;
}
