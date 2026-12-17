struct Snapshot
{
   MqlRates m[107];
   MqlRates h[8];
   int count;
};
struct Context
{
   double atr,delta,eff,ratio;
   int regime,signal;
   bool normal;
};

// Slots [0,96) cover exactly eight completed hours. The tail ends at bar.
bool Synchronized(datetime bar,const Snapshot &s)
{
   datetime anchor=bar-(bar%3600);
   if(bar%300!=0 || s.count!=96+(int)((bar-anchor)/300)) return false;
   for(int i=0;i<s.count;i++)
   {
      MqlRates b=s.m[i];
      if(b.time!=bar-300*(s.count-i) || !Positive(b.low) || !Positive(b.high) ||
         !Positive(b.open) || !Positive(b.close) || b.high<=b.low ||
         b.close<b.low || b.close>b.high || b.open<b.low || b.open>b.high) return false;
   }
   for(int i=0;i<8;i++)
   {
      int j=i*12;
      double hi=s.m[j].high,lo=s.m[j].low;
      for(int k=j+1;k<j+12;k++) { hi=MathMax(hi,s.m[k].high); lo=MathMin(lo,s.m[k].low); }
      if(s.h[i].time!=anchor-3600*(8-i) || s.h[i].open!=s.m[j].open ||
         s.h[i].close!=s.m[j+11].close || s.h[i].high!=hi || s.h[i].low!=lo) return false;
   }
   return true;
}
bool ReadHistory(datetime bar,Snapshot &s)
{
   if(!Development(bar) || !Development(bar-bar%3600-28800)) return false;
   s.count=96+(int)((bar%3600)/300);
   return CopyRates(_Symbol,PERIOD_M5,1,s.count,s.m)==s.count &&
          CopyRates(_Symbol,PERIOD_H1,1,8,s.h)==8 && Synchronized(bar,s);
}
