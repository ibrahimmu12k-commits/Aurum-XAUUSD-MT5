double peak=0,dayStart=0,weekStart=0;
long dayID=-1,weekID=-1;
int today=0;
bool halted=false,dayStop=false,weekStop=false;
void Halt(string why)
{
   if(!halted) Log("HALT",why);
   halted=true;
}
bool Safe(datetime stamp)
{
   double eq=AccountInfoDouble(ACCOUNT_EQUITY);
   double margin=AccountInfoDouble(ACCOUNT_MARGIN);
   long day=(long)UTC(stamp)/86400,week=(day+3)/7;
   if(!Positive(eq) || !MathIsValidNumber(margin) || margin<0) Halt("account values");
   if(day!=dayID) { dayID=day; dayStart=eq; today=0; dayStop=false; }
   if(week!=weekID) { weekID=week; weekStart=eq; weekStop=false; }
   peak=MathMax(peak,eq);
   if(KillSwitch || eq<=peak*(1-DrawdownPct/100)) Halt("kill or drawdown");
   if(!dayStop && eq<=dayStart*(1-DayLossPct/100)) { dayStop=true; Log("LOCK","daily"); }
   if(!weekStop && eq<=weekStart*(1-WeekLossPct/100)) { weekStop=true; Log("LOCK","weekly"); }
   if(margin>0 && (eq*100/margin<MinMarginLevel || margin>eq*MarginCapPct/100)) Halt("unsafe margin");
   return !halted && !dayStop && !weekStop;
}
bool QuoteValid(const MqlTick &q,long previous)
{
   return Positive(q.bid) && Positive(q.ask) && q.ask>q.bid &&
          q.time_msc>=previous && q.time_msc/1000==(long)q.time &&
          MathAbs((long)TimeCurrent()-(long)q.time)<=MaxDelaySeconds;
}
bool StopsValid(double px,int side,double sl,double tp)
{
   long level=SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL);
   long freeze=SymbolInfoInteger(_Symbol,SYMBOL_TRADE_FREEZE_LEVEL);
   double gap=_Point*MathMax(level,freeze);
   return Positive(sl) && Positive(tp) && side*(px-sl)>gap && side*(tp-px)>gap;
}
