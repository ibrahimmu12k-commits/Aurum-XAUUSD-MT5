string Invalidation(const Context &c,int regime,int side,double move,double d)
{
   if(!c.normal || c.regime!=regime) return "regime";
   if(side*c.delta < -c.atr && move<0.5*d) return "weakness";
   return "";
}
void Manage(const MqlTick &q,datetime bar,bool fresh,bool gap)
{
   if(!Laboratory() || !Selected()) return;
   int side=active.side;
   double px=(side>0?q.bid:q.ask),move=side*(px-active.entry);
   if(gap) { CloseTicket(active.ticket,"gap"); return; }
   if(q.time-active.bar>=3600) { CloseTicket(active.ticket,"time"); return; }
   if(Model!=Managed && Model!=Partial) return;
   if(fresh)
   {
      Context c;
      if(!Analyze(bar,c)) { CloseTicket(active.ticket,"history"); return; }
      string why=Invalidation(c,active.regime,side,move,active.distance);
      if(why!="") { CloseTicket(active.ticket,why); return; }
   }
   if(fresh || TickProtection) Protect(px,move);
}
