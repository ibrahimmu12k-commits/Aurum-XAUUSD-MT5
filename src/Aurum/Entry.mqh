string Prepare(const MqlTick &q,const Context &c,datetime bar,Plan &p)
{
   if(!Laboratory() || halted || dayStop || weekStop || KillSwitch) return "locked";
   if(!c.normal || !Window(bar) || c.signal==0 || Model==Flat) return "no_signal";
   if(PositionsTotal()!=0 || OrdersTotal()!=0 || today>=MaxTradesDay) return "capacity";
   if(Blocked(bar)) return "calendar";
   if(q.time_msc-(long)bar*1000>MaxDelaySeconds*1000 || q.time<bar) return "delay";
   double spread=q.ask-q.bid;
   if(!Positive(spread) || spread>MathMin(MaxSpread,0.30*c.atr)) return "spread";
   p.side=c.signal;
   p.px=(p.side>0?q.ask:q.bid);
   double other=(p.side>0?q.bid:q.ask);
   double d=2*c.atr;
   double mult=((Model==Managed || Model==Partial) && c.regime==2?1.25:2.0);
   p.sl=Grid(p.px-p.side*d,-p.side);
   p.tp=Grid(p.px+p.side*mult*d,p.side);
   if(!StopsValid(other,p.side,p.sl,p.tp)) return "levels";
   if(!Size(c,bar,spread,p)) return "budget";
   return "ready";
}
bool Trace(datetime bar,const MqlTick &q,const Context &c,const Plan &p,string reason)
{
   if(traceHandle==INVALID_HANDLE) return true;
   return FileWrite(traceHandle,(long)UTC(bar),(int)Model,c.regime,(int)c.normal,
                    c.atr,c.delta,c.eff,c.ratio,c.signal,q.ask-q.bid,reason,p.lots,p.sl,p.tp,p.risk)>0;
}
