enum Hypothesis { Flat,ClockLong,Momentum,Breakout,Fade,Pullback,SwitchModel,Managed,Partial };
enum RiskMode { Conservative,Balanced,Aggressive };
input Hypothesis Model=Flat;
input RiskMode Mode=Conservative;
input ulong Magic=7510517;
input int ServerMinusUTCMinutes=0;
input bool KillSwitch=false;
input bool BlockFOMC=true;
input bool TickProtection=false;
input bool TraceDecisions=false;
input double ConservativePct=0.25;
input double BalancedPct=0.35;
input double AggressivePct=0.50;
input double DayLossPct=1.5;
input double WeekLossPct=3.0;
input double DrawdownPct=10;
input double MarginCapPct=25;
input double MinMarginLevel=350;
input double MaxLots=5;
input double MaxSpread=0.60;
input double SlipUSD=0.05;
input double RoundTripFeePerLot=7;
input int MaxTradesDay=3;
input int MaxDelaySeconds=15;

bool Laboratory() { return (bool)MQLInfoInteger(MQL_TESTER); }
datetime UTC(datetime stamp) { return stamp-60*ServerMinusUTCMinutes; }
bool Development(datetime stamp)
{
   return UTC(stamp)>=D'2015.01.01' && UTC(stamp)<D'2025.01.01';
}
bool Window(datetime bar)
{
   long t=(long)UTC(bar);
   int hour=(int)((t/3600)%24);
   return Development(bar) && (t/86400+3)%7<5 && hour>=8 && hour<18;
}
bool Positive(double x) { return MathIsValidNumber(x) && x>0; }
bool ValidInputs()
{
   string name=_Symbol;
   StringToUpper(name);
   string base=SymbolInfoString(_Symbol,SYMBOL_CURRENCY_BASE);
   bool alias=(StringFind(name,"XAUUSD")>=0 || name=="GOLD" || name=="GOLDM" ||
               StringFind(name,"GOLD.")==0 || StringFind(name,"GOLD_")==0);
   bool gold=(base=="XAU" || ((base=="USD" || base=="GOLD" || base=="") && alias));
   long allowed=SymbolInfoInteger(_Symbol,SYMBOL_ORDER_MODE);
   double minLot=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   double step=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   return Laboratory() && gold && _Period==PERIOD_M5 && Magic>0 && _Point>0 &&
      Model>=Flat && Model<=Partial && Mode>=Conservative && Mode<=Aggressive &&
      SymbolInfoString(_Symbol,SYMBOL_CURRENCY_PROFIT)=="USD" &&
      AccountInfoString(ACCOUNT_CURRENCY)=="USD" &&
      SymbolInfoInteger(_Symbol,SYMBOL_CHART_MODE)==SYMBOL_CHART_MODE_BID &&
      Positive(SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE)) &&
      Positive(minLot) && Positive(step) && step>=1e-8 &&
      SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX)>=minLot &&
      SymbolInfoInteger(_Symbol,SYMBOL_TRADE_MODE)==SYMBOL_TRADE_MODE_FULL &&
      (allowed&SYMBOL_ORDER_MARKET)!=0 && (allowed&SYMBOL_ORDER_SL)!=0 &&
      (allowed&SYMBOL_ORDER_TP)!=0 &&
      ConservativePct>0 && ConservativePct<=0.25 && BalancedPct>=ConservativePct &&
      BalancedPct<=0.35 && AggressivePct>=BalancedPct && AggressivePct<=0.50 &&
      DayLossPct>0 && DayLossPct<=2 && WeekLossPct>=DayLossPct && WeekLossPct<=4 &&
      DrawdownPct>=WeekLossPct && DrawdownPct<=10 && MarginCapPct>0 && MarginCapPct<=25 &&
      Positive(MinMarginLevel) && MinMarginLevel>=350 && MaxLots>=minLot && MaxLots<=5 &&
      MaxSpread>0 && MaxSpread<=0.60 && SlipUSD>=0 && SlipUSD<=MaxSpread &&
      MathIsValidNumber(RoundTripFeePerLot) && RoundTripFeePerLot>=0 &&
      MaxTradesDay>0 && MaxTradesDay<=3 && MaxDelaySeconds>0 && MaxDelaySeconds<=15 &&
      ServerMinusUTCMinutes>=-840 && ServerMinusUTCMinutes<=840 && ServerMinusUTCMinutes%60==0;
}
double Grid(double x,int direction)
{
   double step=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
   if(!Positive(step) || !Positive(x)) return 0;
   double n=x/step;
   return NormalizeDouble((direction>0?MathCeil(n-1e-9):MathFloor(n+1e-9))*step,_Digits);
}
double FloorVolume(double lots)
{
   double step=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   if(!Positive(step) || !Positive(lots)) return 0;
   return NormalizeDouble(MathFloor(lots/step+1e-10)*step,8);
}
