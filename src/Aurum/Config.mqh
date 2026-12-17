enum Hypothesis { Flat,ClockLong,Momentum,Breakout,Fade,Pullback,SwitchModel,Managed,Partial };
enum RiskMode { Conservative,Balanced,Aggressive };
input Hypothesis Model=Flat;
input RiskMode Mode=Conservative;
input ulong Magic=7510517;
input int ServerMinusUTCMinutes=0;  // fixed offset, split tests at DST transitions
input bool KillSwitch=false;
input bool BlockFOMC=true;
input bool TickProtection=false;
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
bool ValidInputs()
{
   string s=_Symbol;
   StringToUpper(s);
   bool gold=(StringFind(s,"XAUUSD")>=0 || StringFind(s,"GOLD")>=0 ||
              SymbolInfoString(_Symbol,SYMBOL_CURRENCY_BASE)=="XAU");
   return Laboratory() && gold && _Period==PERIOD_M5 && Magic>0 &&
      SymbolInfoString(_Symbol,SYMBOL_CURRENCY_PROFIT)=="USD" &&
      AccountInfoString(ACCOUNT_CURRENCY)=="USD" &&
      SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE)>0 &&
      SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP)>0 &&
      SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN)>0 &&
      SymbolInfoInteger(_Symbol,SYMBOL_TRADE_MODE)==SYMBOL_TRADE_MODE_FULL &&
      (SymbolInfoInteger(_Symbol,SYMBOL_ORDER_MODE)&SYMBOL_ORDER_SL)!=0 &&
      (SymbolInfoInteger(_Symbol,SYMBOL_ORDER_MODE)&SYMBOL_ORDER_TP)!=0 &&
      ConservativePct>0 && ConservativePct<=0.25 && BalancedPct>=ConservativePct &&
      BalancedPct<=0.35 && AggressivePct>=BalancedPct && AggressivePct<=0.50 &&
      DayLossPct>0 && DayLossPct<=2 && WeekLossPct>=DayLossPct && WeekLossPct<=4 &&
      DrawdownPct>=WeekLossPct && DrawdownPct<=10 && MarginCapPct>0 && MarginCapPct<=25 &&
      MinMarginLevel>=350 && MaxLots>0 && MaxLots<=5 && MaxSpread>0 && MaxSpread<=0.60 &&
      SlipUSD>=0 && RoundTripFeePerLot>=0 && MaxTradesDay>0 && MaxTradesDay<=3 &&
      MaxDelaySeconds>0 && MaxDelaySeconds<=15 && MathAbs(ServerMinusUTCMinutes)<=840 &&
      ServerMinusUTCMinutes%60==0;
}
datetime UTC(datetime t) { return t-60*ServerMinusUTCMinutes; }
double Grid(double x,int direction)
{
   double step=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
   double n=x/step;
   return NormalizeDouble((direction>0?MathCeil(n):MathFloor(n))*step,_Digits);
}
double FloorVolume(double lots)
{
   double step=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   return NormalizeDouble(MathFloor(lots/step)*step,8);
}
void Log(string action,string detail)
{
   PrintFormat("Aurum | %s | %s | %s | %s",TimeToString(TimeCurrent(),TIME_DATE|TIME_SECONDS),
               _Symbol,action,detail);
}
