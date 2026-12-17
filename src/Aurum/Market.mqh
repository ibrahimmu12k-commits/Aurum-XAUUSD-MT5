struct Context
{
   double atr,delta,eff,ratio;
   int regime,signal;
   bool normal;
};

// Physical CopyRates order is oldest first. Never read OHLC of shift zero.
bool ReadHistory(datetime bar,MqlRates &m[],MqlRates &h[])
{
   datetime anchor=bar-(bar%3600);
   int n=96+(int)((bar-anchor)/300);
   if(CopyRates(_Symbol,PERIOD_M5,1,n,m)!=n || CopyRates(_Symbol,PERIOD_H1,1,8,h)!=8)
      return false;
   for(int i=0;i<n;i++)
      if(m[i].time!=bar-300*(n-i) || m[i].low<=0 || m[i].high<=m[i].low ||
         m[i].close<m[i].low || m[i].close>m[i].high ||
         m[i].open<m[i].low || m[i].open>m[i].high) return false;
   for(int i=0;i<8;i++)
   {
      int j=i*12;
      double hi=m[j].high,lo=m[j].low;
      for(int k=j+1;k<j+12;k++) { hi=MathMax(hi,m[k].high); lo=MathMin(lo,m[k].low); }
      if(h[i].time!=anchor-3600*(8-i) || h[i].open!=m[j].open ||
         h[i].close!=m[j+11].close || h[i].high!=hi || h[i].low!=lo) return false;
   }
   return true;
}
void Regime(MqlRates &h[],Context &c)
{
   double bodies=0,recent=0,early=0;
   for(int i=0;i<8;i++)
   {
      bodies+=MathAbs(h[i].close-h[i].open);
      if(i>=6) recent+=h[i].high-h[i].low;
      else early+=h[i].high-h[i].low;
   }
   c.eff=(h[7].close-h[0].open)/MathMax(bodies,1e-9);
   c.ratio=3*recent/MathMax(early,1e-9);
   c.regime=(MathAbs(c.eff)<=0.30 ? 2 : (c.eff>=0.55 ? 1 : (c.eff<=-0.55 ? -1 : 0)));
}
bool Analyze(datetime bar,Context &c)
{
   MqlRates m[],h[];
   if(!ReadHistory(bar,m,h)) return false;
   Regime(h,c);
   int j=ArraySize(m)-1;
   double hi=m[j-1].high,lo=m[j-1].low,mean=0;
   c.atr=0;
   for(int i=j-11;i<=j;i++)
   {
      hi=MathMax(hi,m[i-1].high);
      lo=MathMin(lo,m[i-1].low);
      mean+=m[i-1].close/12.0;
      c.atr+=(MathMax(m[i].high,m[i-1].close)-MathMin(m[i].low,m[i-1].close))/12.0;
   }
   double last=m[j].close,before=m[j-1].close;
   c.delta=last-m[j-3].close;
   c.normal=c.atr>0 && c.ratio>=0.5 && c.ratio<=2 && m[j].high-m[j].low<=3*c.atr;
   int trend=(c.regime==2?0:c.regime);
   int br=(last>hi?1:(last<lo?-1:0));
   int fade=0,pb=0;
   if(c.regime==2 && last>lo && last<hi)
      fade=(m[j].low<lo?1:0)-(m[j].high>hi?1:0);
   if(trend==1 && before<=mean && last>mean) pb=1;
   if(trend==-1 && before>=mean && last<mean) pb=-1;
   switch(Model)
   {
      case Flat: c.signal=0; break;
      case ClockLong: c.signal=(bar%3600==0?1:0); break;
      case Momentum: c.signal=(c.delta>c.atr?1:(c.delta<-c.atr?-1:0)); break;
      case Breakout: c.signal=br; break;
      case Fade: c.signal=fade; break;
      case Pullback: c.signal=pb; break;
      default: c.signal=(c.regime==2?fade:(br==trend?br:pb)); break;
   }
   return true;
}
bool Window(datetime bar)
{
   MqlDateTime dt;
   if(!TimeToStruct(UTC(bar),dt)) return false;
   return dt.day_of_week>=1 && dt.day_of_week<=5 && dt.hour>=8 && dt.hour<18;
}
